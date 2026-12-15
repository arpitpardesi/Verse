import Foundation
import AppKit
import SwiftUI

@MainActor
final class NowPlaying: ObservableObject {
    static let shared = NowPlaying()
    @Published var track: Track?
    @Published var isPlaying = false
    @Published var artwork: NSImage?
    @Published var artworkTrack: Track?
    @Published var colors: [Color] = [.purple, .blue, .pink]
    @Published var volume = 50.0

    private var basePosition = 0.0
    private var baseDate = Date()
    private var lastPoll = Date()
    private var timer: Timer?
    private var artTask: Task<Void, Never>?
    private var isPolling = false
    private static let scriptQueue = DispatchQueue(label: "verse.nowplaying.ipc", qos: .userInitiated)
    private static let artCache: NSCache<NSString, NSImage> = {
        let c = NSCache<NSString, NSImage>()
        c.countLimit = 200
        return c
    }()

    func position(at date: Date = Date()) -> Double {
        isPlaying ? basePosition + date.timeIntervalSince(baseDate) : basePosition
    }

    func start() {
        setupSystemObservers()
        rescheduleTimer()
        poll()
    }

    private func setupSystemObservers() {
        let dnc = DistributedNotificationCenter.default()
        // Spotify playback change notification
        dnc.addObserver(self, selector: #selector(handlePlayerNotification),
                        name: NSNotification.Name("com.spotify.client.PlaybackStateChanged"), object: nil,
                        suspensionBehavior: .deliverImmediately)
        // Apple Music playback change notification
        dnc.addObserver(self, selector: #selector(handlePlayerNotification),
                        name: NSNotification.Name("com.apple.Music.playerInfo"), object: nil,
                        suspensionBehavior: .deliverImmediately)

        // Display sleep / wake to eliminate wasted polling
        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(handleScreensDidSleep),
                        name: NSWorkspace.screensDidSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(handleScreensDidWake),
                        name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    @objc private func handlePlayerNotification() {
        Task { @MainActor in
            self.poll()
            // Secondary poll 250ms later to catch asynchronous metadata or artwork URL updates
            try? await Task.sleep(nanoseconds: 250_000_000)
            self.poll()
        }
    }

    @objc private func handleScreensDidSleep() {
        timer?.invalidate()
        timer = nil
    }

    @objc private func handleScreensDidWake() {
        rescheduleTimer()
        poll()
    }

    private func rescheduleTimer() {
        timer?.invalidate()
        let interval: TimeInterval = isPlaying ? 0.75 : 4.0
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
        timer?.tolerance = isPlaying ? 0.15 : 1.0
    }

    private let spotifyScript = """
    tell application "Spotify"
      if player state is stopped then return "stopped"
      set t to current track
      return (player state as text) & "||" & (name of t) & "||" & (artist of t) & "||" & (album of t) & "||" & (duration of t) & "||" & (player position) & "||" & (artwork url of t) & "||" & (sound volume)
    end tell
    """
    private let musicScript = """
    tell application "Music"
      if player state is stopped then return "stopped"
      set t to current track
      return (player state as text) & "||" & (name of t) & "||" & (artist of t) & "||" & (album of t) & "||" & (duration of t) & "||" & (player position) & "||" & "" & "||" & (sound volume)
    end tell
    """

    private func running(_ bundle: String) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundle).isEmpty
    }

    nonisolated private static func executeScript(_ src: String) -> (String?, Date) {
        let t0 = Date()
        var err: NSDictionary?
        let out = NSAppleScript(source: src)?.executeAndReturnError(&err)
        let t1 = Date()
        let mid = Date(timeIntervalSince1970: (t0.timeIntervalSince1970 + t1.timeIntervalSince1970) * 0.5)
        return (err == nil ? out?.stringValue : nil, mid)
    }

    private func parse(_ raw: String, source: String) -> (Track, Bool, Double, Double)? {
        let p = raw.components(separatedBy: "||")
        guard p.count >= 8 else { return nil }
        func num(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        var dur = num(p[4])
        if source == "Spotify" { dur /= 1000 }
        let artStr = p[6].trimmingCharacters(in: .whitespacesAndNewlines)
        let art = artStr.isEmpty ? nil : URL(string: artStr.replacingOccurrences(of: "http://", with: "https://"))
        let t = Track(title: p[1], artist: p[2], album: p[3], duration: dur, artworkURL: art, source: source)
        return (t, p[0].lowercased().contains("playing"), num(p[5]), num(p[7]))
    }

    func poll() {
        guard !isPolling else { return }
        let spRunning = running("com.spotify.client")
        let muRunning = running("com.apple.Music")
        guard spRunning || muRunning else {
            applyPollResults([], dt: min(Date().timeIntervalSince(lastPoll), 2.5))
            return
        }

        isPolling = true
        let spScript = spotifyScript
        let muScript = musicScript
        let now = Date()
        let dt = min(now.timeIntervalSince(lastPoll), 2.5)
        lastPoll = now

        Self.scriptQueue.async { [weak self] in
            var rawResults: [(String, String, Date)] = []
            var spotifyPlaying = false
            if spRunning {
                let (out, mid) = Self.executeScript(spScript)
                if let r = out {
                    rawResults.append(("Spotify", r, mid))
                    spotifyPlaying = r.lowercased().hasPrefix("playing||")
                }
            }
            if !spotifyPlaying && muRunning {
                let (out, mid) = Self.executeScript(muScript)
                if let r = out {
                    rawResults.append(("Music", r, mid))
                }
            }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPolling = false
                let parsed = rawResults.compactMap { src, r, mid -> (Track, Bool, Double, Double, Date)? in
                    guard let x = self.parse(r, source: src) else { return nil }
                    return (x.0, x.1, x.2, x.3, mid)
                }
                self.applyPollResults(parsed, dt: dt)
            }
        }
    }

    private func applyPollResults(_ found: [(Track, Bool, Double, Double, Date)], dt: Double) {
        guard let pick = found.first(where: { $0.1 }) ?? found.first else {
            if track != nil {
                track = nil
                artwork = nil
                artworkTrack = nil
                colors = [.purple, .blue, .pink]
            }
            if isPlaying {
                isPlaying = false
                rescheduleTimer()
            }
            return
        }

        let newTrack = pick.0
        let trackChanged = (track != newTrack)
        if trackChanged || artwork == nil || artworkTrack != newTrack {
            track = newTrack
            loadArtwork(newTrack, trackChanged: trackChanged)
        }

        let wasPlaying = isPlaying
        isPlaying = pick.1
        if wasPlaying != isPlaying {
            rescheduleTimer()
        }

        // Phase-locked clock discipline: snap on track/state change or seek (>0.35s), smoothly blend IPC jitter otherwise
        let predictedAtSample = position(at: pick.4)
        let measured = pick.2
        if trackChanged || !wasPlaying || !pick.1 || abs(measured - predictedAtSample) > 0.35 {
            basePosition = measured
            baseDate = pick.4
        } else {
            let err = measured - predictedAtSample
            basePosition = predictedAtSample + err * 0.35
            baseDate = pick.4
        }

        volume = pick.3
        Diary.shared.tick(pick.0, playing: pick.1, dt: dt)
    }

    // MARK: controls

    func command(_ cmd: String) {
        let app = track?.source ?? (running("com.spotify.client") ? "Spotify" : (running("com.apple.Music") ? "Music" : nil))
        guard let app = app else { return }
        let script = "tell application \"\(app)\" to \(cmd)"
        Self.scriptQueue.async { [weak self] in
            _ = Self.executeScript(script)
            Task { @MainActor [weak self] in
                self?.poll()
                try? await Task.sleep(nanoseconds: 200_000_000)
                self?.poll()
            }
        }
    }

    func seek(to s: Double) {
        basePosition = s
        baseDate = Date()
        command("set player position to \(String(format: "%.2f", s))")
    }

    func setVolume(_ v: Double) {
        command("set sound volume to \(Int(v))")
    }

    // MARK: artwork + colours

    private func cacheKey(for t: Track) -> String {
        if let u = t.artworkURL?.absoluteString, !u.isEmpty {
            return u
        }
        if t.source == "Music" {
            let albumKey = t.album.trimmingCharacters(in: .whitespacesAndNewlines)
            if !albumKey.isEmpty && albumKey.lowercased() != "single" && albumKey.lowercased() != "ep" {
                return "Music:\(t.artist):\(albumKey)"
            }
            return "Music:\(t.artist):\(t.title)"
        }
        return "\(t.source):\(t.artist):\(t.album):\(t.title)"
    }

    private func loadArtwork(_ t: Track, trackChanged: Bool) {
        artTask?.cancel()
        let key = cacheKey(for: t)

        // 1. Instant cache hit check
        if let cached = Self.artCache.object(forKey: key as NSString) {
            self.artwork = cached
            self.artworkTrack = t
            applyColors(from: cached)
            return
        }

        // 2. If track actually changed and is not in cache, immediately clear stale artwork!
        // This guarantees that the previous song's artwork is never shown for the current song.
        if trackChanged {
            self.artwork = nil
            self.artworkTrack = nil
            self.colors = palette(t.artist + t.title)
        }

        // 3. Asynchronously fetch artwork
        artTask = Task {
            var loadedImage: NSImage?

            // A. Direct Apple Music raw embedded artwork (instantaneous, offline, zero network)
            if t.source == "Music" {
                loadedImage = await Self.fetchMusicAppArtwork()
            }

            // B. Network URL download (Spotify or track artwork URL)
            if loadedImage == nil, let u = t.artworkURL {
                if let (data, _) = try? await URLSession.shared.data(from: u) {
                    loadedImage = NSImage(data: data)
                }
            }

            // C. Fallback via iTunes Search API with sanitized queries & `+` term separators
            if loadedImage == nil {
                if let u = await Self.itunesArt(t), let (data, _) = try? await URLSession.shared.data(from: u) {
                    loadedImage = NSImage(data: data)
                }
            }

            guard let finalImg = loadedImage, !Task.isCancelled else { return }

            // CRITICAL: Ensure track has not changed while network/script request was in-flight
            guard self.track == t else { return }

            Self.artCache.setObject(finalImg, forKey: key as NSString)
            self.artwork = finalImg
            self.artworkTrack = t
            applyColors(from: finalImg)
        }
    }

    private func applyColors(from image: NSImage) {
        var c = image.dominantColors()
        if !c.isEmpty {
            while c.count < 3 { c.append(c[c.count % max(1, c.count)]) }
            self.colors = c
        }
    }

    /// Extract raw embedded artwork directly from the macOS Music app process.
    private static func fetchMusicAppArtwork() async -> NSImage? {
        await Task.detached(priority: .userInitiated) { () -> NSImage? in
            let script = """
            tell application "Music"
                try
                    set t to current track
                    set a to artwork 1 of t
                    return raw data of a
                on error
                    return ""
                end try
            end tell
            """
            var err: NSDictionary?
            guard let appleScript = NSAppleScript(source: script) else { return nil }
            let descriptor = appleScript.executeAndReturnError(&err)
            let data = descriptor.data
            guard !data.isEmpty else { return nil }
            return NSImage(data: data)
        }.value
    }

    /// iTunes Search API artwork lookup with query sanitization and `+` word separators.
    private static func itunesArt(_ t: Track) async -> URL? {
        struct R: Decodable {
            struct Item: Decodable {
                var artworkUrl100: String?
            }
            var results: [Item]
        }

        func queryiTunes(term: String) async -> URL? {
            guard !term.isEmpty else { return nil }
            // iTunes API specifically requires search terms to be separated by `+`
            let words = term.split { $0.isWhitespace }.map(String.init)
            guard !words.isEmpty else { return nil }
            let joined = words.joined(separator: "+")
            guard let encoded = joined.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                  let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&entity=song&limit=1") else {
                return nil
            }
            guard let (data, resp) = try? await URLSession.shared.data(from: url),
                  let httpResp = resp as? HTTPURLResponse, httpResp.statusCode == 200,
                  let r = try? JSONDecoder().decode(R.self, from: data),
                  let s = r.results.first?.artworkUrl100 else {
                return nil
            }
            return URL(string: s.replacingOccurrences(of: "100x100", with: "1200x1200bb"))
                ?? URL(string: s.replacingOccurrences(of: "100x100", with: "600x600bb"))
        }

        let cleanTitle = cleanSearchTerm(t.title)

        // 1. Try "Artist CleanTitle"
        if let url = await queryiTunes(term: "\(t.artist) \(cleanTitle)") {
            return url
        }

        // 2. Try "Artist FullTitle" if cleanTitle was different
        if cleanTitle != t.title, let url = await queryiTunes(term: "\(t.artist) \(t.title)") {
            return url
        }

        // 3. Try "Artist Album" if album is available and non-generic
        let cleanAlbum = cleanSearchTerm(t.album)
        if !cleanAlbum.isEmpty && cleanAlbum.lowercased() != "single" && cleanAlbum.lowercased() != "ep" {
            if let url = await queryiTunes(term: "\(t.artist) \(cleanAlbum)") {
                return url
            }
        }

        // 4. Try just "CleanTitle"
        if let url = await queryiTunes(term: cleanTitle) {
            return url
        }

        return nil
    }

    private static func cleanSearchTerm(_ s: String) -> String {
        var str = s
        // Remove parenthesized/bracketed content: (feat. ...), [feat. ...], (Remastered...), etc.
        if let regex = try? NSRegularExpression(pattern: "\\s*[\\(\\[][^\\)\\]]*[\\)\\]]", options: .caseInsensitive) {
            str = regex.stringByReplacingMatches(in: str, range: NSRange(str.startIndex..., in: str), withTemplate: "")
        }
        // Remove " - Single", " - EP", " - Remastered..."
        if let dashIdx = str.range(of: " - ") {
            str = String(str[..<dashIdx.lowerBound])
        }
        return str.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
