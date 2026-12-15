import Foundation

struct LyricWord: Equatable {
    let time: Double
    let text: String
}

struct LyricLine: Identifiable, Equatable {
    let id: Int
    let time: Double
    let text: String
    var words: [LyricWord] = []
    var secPerChar: Double = 0.060
}

enum LyricsState: Equatable {
    case idle, loading, none
    case plain(String)
    case synced([LyricLine])
}

func lineIndex(_ lines: [LyricLine], _ t: Double) -> Int {
    var lo = 0, hi = lines.count - 1, ans = -1
    while lo <= hi {
        let m = (lo + hi) / 2
        if lines[m].time <= t { ans = m; lo = m + 1 } else { hi = m - 1 }
    }
    return ans
}

private let lrcRegex = try! NSRegularExpression(pattern: #"\[(\d+):(\d+(?:\.\d+)?)\]"#)
private let lrcOffsetRegex = try! NSRegularExpression(pattern: #"\[offset:\s*([+-]?\d+)\]"#, options: .caseInsensitive)
private let lrcWordTagRegex = try! NSRegularExpression(pattern: #"<(\d+):(\d+(?:\.\d+)?)>\s*([^\s<]+)"#)
private let lrcAnyTagRegex = try! NSRegularExpression(pattern: #"<\d+:\d+(?:\.\d+)?>"#)

func parseLRC(_ lrc: String) -> [LyricLine] {
    var rawEntries: [(Double, String, [LyricWord])] = []
    var lrcOffsetSec = 0.0
    for raw in lrc.components(separatedBy: .newlines) {
        let ns = raw as NSString
        if let om = lrcOffsetRegex.firstMatch(in: raw, range: NSRange(location: 0, length: ns.length)) {
            if let ms = Double(ns.substring(with: om.range(at: 1))) {
                lrcOffsetSec = ms / 1000.0
            }
            continue
        }
        let matches = lrcRegex.matches(in: raw, range: NSRange(location: 0, length: ns.length))
        guard let last = matches.last else { continue }
        let rawBody = ns.substring(from: last.range.upperBound).trimmingCharacters(in: .whitespaces)

        // Extract Enhanced LRC per-word timestamps (<mm:ss.xx>) if present
        let bodyNS = rawBody as NSString
        var parsedWords: [LyricWord] = []
        let wMatches = lrcWordTagRegex.matches(in: rawBody, range: NSRange(location: 0, length: bodyNS.length))
        for wm in wMatches {
            let wmMin = Double(bodyNS.substring(with: wm.range(at: 1))) ?? 0
            let wmSec = Double(bodyNS.substring(with: wm.range(at: 2))) ?? 0
            let wText = bodyNS.substring(with: wm.range(at: 3)).trimmingCharacters(in: .whitespaces)
            if !wText.isEmpty {
                parsedWords.append(LyricWord(time: max(0, wmMin * 60 + wmSec - lrcOffsetSec), text: wText))
            }
        }
        let cleanText = lrcAnyTagRegex.stringByReplacingMatches(
            in: rawBody,
            range: NSRange(location: 0, length: bodyNS.length),
            withTemplate: ""
        )
        .replacingOccurrences(of: "  ", with: " ")
        .trimmingCharacters(in: .whitespaces)

        for m in matches {
            let mins = Double(ns.substring(with: m.range(at: 1))) ?? 0
            let secs = Double(ns.substring(with: m.range(at: 2))) ?? 0
            rawEntries.append((max(0, mins * 60 + secs - lrcOffsetSec), cleanText, parsedWords))
        }
    }

    let sorted = rawEntries.sorted { $0.0 < $1.0 }
    // Estimate this track's characteristic singing pace (sec per non-space char) from active vocal bars
    var samples: [Double] = []
    for i in 0..<max(0, sorted.count - 1) {
        let dur = sorted[i + 1].0 - sorted[i].0
        let txt = sorted[i].1
        let words = txt.split(separator: " ")
        let chars = txt.filter { !$0.isWhitespace }.count
        if dur >= 0.9 && dur <= 7.2 && words.count >= 3 && chars >= 10 {
            let rate = (dur * 0.90) / Double(chars)
            if rate >= 0.030 && rate <= 0.220 {
                samples.append(rate)
            }
        }
    }
    let trackSecPerChar: Double
    if samples.isEmpty {
        trackSecPerChar = 0.085
    } else {
        samples.sort()
        let p60 = samples[min(samples.count - 1, Int(Double(samples.count) * 0.60))]
        trackSecPerChar = min(0.180, max(0.048, p60))
    }

    return sorted.enumerated().map {
        LyricLine(id: $0.offset, time: $0.element.0, text: $0.element.1, words: $0.element.2, secPerChar: trackSecPerChar)
    }
}

@MainActor
final class LyricsStore: ObservableObject {
    static let shared = LyricsStore()
    @Published var state: LyricsState = .idle
    /// Per-song sync offset in seconds (remembered).
    @Published var offset = 0.0 {
        didSet {
            guard !loadingOffset, !key.isEmpty else { return }
            var d = UserDefaults.standard.dictionary(forKey: "songOffsets") as? [String: Double] ?? [:]
            d[key] = offset
            UserDefaults.standard.set(d, forKey: "songOffsets")
        }
    }
    private var loadingOffset = false
    private var key = ""
    private var task: Task<Void, Never>?
    private static var lyricsCache: [String: (String?, String?)] = [:]

    /// Per-song offset + global latency setting (e.g. Bluetooth headphones).
    var totalOffset: Double { offset + UserDefaults.standard.double(forKey: "globalOffset") }

    /// Helper returning synced lines array if state is .synced, else empty.
    var syncedLines: [LyricLine] {
        if case .synced(let lines) = state { return lines }
        return []
    }

    func nudge(_ d: Double) { offset = ((offset + d) * 10).rounded() / 10 }

    func load(_ track: Track?) {
        task?.cancel()
        guard let track else { state = .idle; return }
        key = "\(track.artist) — \(track.title)"
        loadingOffset = true
        offset = (UserDefaults.standard.dictionary(forKey: "songOffsets") as? [String: Double])?[key] ?? 0
        loadingOffset = false

        // Check in-memory lyrics cache to eliminate redundant network queries
        if let cached = Self.lyricsCache[key] {
            if let s = cached.0, !s.isEmpty { state = .synced(parseLRC(s)) }
            else if let p = cached.1, !p.isEmpty { state = .plain(p) }
            else { state = .none }
            return
        }

        state = .loading
        task = Task {
            let result = await Self.fetch(track)
            if Task.isCancelled { return }
            Self.lyricsCache[self.key] = result
            if let s = result.0, !s.isEmpty { state = .synced(parseLRC(s)) }
            else if let p = result.1, !p.isEmpty { state = .plain(p) }
            else { state = .none }
        }
    }

    private struct Resp: Decodable { var syncedLyrics: String?; var plainLyrics: String?; var duration: Double? }

    private static func get<T: Decodable>(_ url: URL, as: T.Type) async -> T? {
        var req = URLRequest(url: url)
        req.setValue("Verse macOS lyrics app", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 10
        guard let (data, _) = try? await URLSession.shared.data(for: req) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    /// Free, key-less synced lyrics from LRCLIB (lrclib.net).
    private static func fetch(_ t: Track) async -> (String?, String?) {
        var c = URLComponents(string: "https://lrclib.net/api/get")!
        c.queryItems = [
            .init(name: "track_name", value: t.title),
            .init(name: "artist_name", value: t.artist),
            .init(name: "album_name", value: t.album),
            .init(name: "duration", value: String(Int(t.duration.rounded())))
        ]
        if let r = await get(c.url!, as: Resp.self), r.syncedLyrics != nil || r.plainLyrics != nil {
            return (r.syncedLyrics, r.plainLyrics)
        }
        // Fallback search: pick the synced version whose length is closest to this track,
        // because lyrics timed for a different edit/length drift by seconds.
        var best: (Resp, Double)?
        var plain: String?
        for query in [[URLQueryItem(name: "track_name", value: t.title), URLQueryItem(name: "artist_name", value: t.artist)],
                      [URLQueryItem(name: "q", value: "\(t.artist) \(t.title)")]] {
            var s = URLComponents(string: "https://lrclib.net/api/search")!
            s.queryItems = query
            guard let list = await get(s.url!, as: [Resp].self) else { continue }
            for r in list {
                if plain == nil, let p = r.plainLyrics, !p.isEmpty { plain = p }
                guard let syn = r.syncedLyrics, !syn.isEmpty else { continue }
                let diff = abs((r.duration ?? t.duration) - t.duration)
                if best == nil || diff < best!.1 { best = (r, diff) }
            }
            if let b = best, b.1 <= 3 { break }
        }
        if let b = best, b.1 <= 6 { return (b.0.syncedLyrics, b.0.plainLyrics) }
        return (nil, plain)
    }
}

