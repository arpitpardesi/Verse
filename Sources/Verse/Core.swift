import SwiftUI
import AppKit

enum AppInfo {
    static let version = "2.5.6"
}

enum K {
    static let mode = "mode", theme = "theme", background = "background", font = "fontStyle"
    static let align = "align", scale = "scale", upper = "upper", accent = "accent"
    static let shape = "islandShape", hover = "expandOnHover", glow = "edgeGlow"
    static let record = "recordWidget", recordStyle = "recordStyle"
    static let scatter = "scatter", lean = "lean"
    static let artLyrics = "artLyrics", artIsland = "artIsland", artEffect = "artEffect", artDim = "artDim"
    static let animateCover = "animateCover"
    static let glowStyle = "glowStyle", glowSync = "glowSync", glowColor = "glowColor"
    static let glowIntensity = "glowIntensity", glowWidth = "glowWidth", glowBPM = "glowBPM", glowSens = "glowSens"
    static let city = "city", unit = "tempUnit", expanded = "islandExpanded"
}

extension Notification.Name {
    static let verseSettings = Notification.Name("verse.settings")
}

enum LyricTheme: String, CaseIterable, Identifiable {
    case cotodama, cotodamaCanvas, cotodamaFlow, cotodamaBeat, cotodamaBox, cotodamaVisualizer, bigWord, jumble, metric, wave, pop, echo, cinema, liquid, synthwave, vinyl, glitch, orbit, bigWords, karaoke, neon, terminal, aura, minimal, lens, stars, typewriter, poster, cyberpunk, quantum, whisper, zen, prism, aurora, cassette, spotlight, magazine, ipod, matrix, horizon, disc, kineticNeon, appleMaps, imessage, audioCorona, kineticGrid, zeroGravity, hyperTunnel, newspaper, bookHighlight, acidPop, watermarkEcho, editorialFlip
    var id: String { rawValue }
    var title: String {
        switch self {
        case .newspaper: return "Daily Newspaper"
        case .bookHighlight: return "Book Page Highlighter"
        case .acidPop: return "Acid Lime & Cobalt"
        case .watermarkEcho: return "Frost Watermark Echo"
        case .editorialFlip: return "Editorial Polarity Flip"
        case .kineticNeon: return "Kinetic Neon Cascade"
        case .appleMaps: return "Apple Maps Live Activity"
        case .imessage: return "iMessage Chat Bubbles"
        case .audioCorona: return "Audio Corona Orb"
        case .kineticGrid: return "Full-Screen Kinetic Poster"
        case .zeroGravity: return "Zero-Gravity Word Float"
        case .hyperTunnel: return "Hyperdrive 3D Warp Tunnel"
        case .cotodama: return "COTODAMA (Lyric Sync Engine)"
        case .cotodamaVisualizer: return "COTODAMA Visualizer"
        case .cotodamaCanvas: return "Cotodama Canvas"
        case .cotodamaFlow: return "Cotodama Flow"
        case .cotodamaBeat: return "Cotodama Kinetic"
        case .cotodamaBox: return "Cotodama Box"
        case .bigWord: return "Big Words"
        case .jumble: return "Jumble"
        case .metric: return "Metric"
        case .wave: return "Wave"
        case .pop: return "Pop"
        case .echo: return "Echo"
        case .cinema: return "Cinema"
        case .liquid: return "Liquid"
        case .synthwave: return "Synthwave"
        case .vinyl: return "Vinyl"
        case .glitch: return "Glitch"
        case .orbit: return "Orbit"
        case .bigWords: return "Big Lines"
        case .karaoke: return "Karaoke"
        case .neon: return "Neon"
        case .terminal: return "Terminal"
        case .aura: return "Aura"
        case .minimal: return "Minimal"
        case .lens: return "Lens"
        case .stars: return "Stars"
        case .typewriter: return "Typewriter"
        case .poster: return "Poster"
        case .cyberpunk: return "Cyberpunk"
        case .quantum: return "Quantum"
        case .whisper: return "Whisper"
        case .zen: return "Zen"
        case .prism: return "Prism"
        case .aurora: return "Aurora"
        case .cassette: return "Cassette"
        case .spotlight: return "Spotlight"
        case .magazine: return "Magazine"
        case .ipod: return "Classic Pod"
        case .matrix: return "Matrix"
        case .horizon: return "Celestial Horizon"
        case .disc: return "CD Disc"
        }
    }

    enum Category: String, CaseIterable, Identifiable {
        case editorial = "Editorial & Pop"
        case reel = "Reel Signatures"
        case cotodama = "COTODAMA"
        case kinetic = "Kinetic Type"
        case cosmic = "Cosmic & Cyber"
        case retro = "Retro & Hardware"
        case calm = "Atmospheric"
        var id: String { rawValue }
    }

    var category: Category {
        switch self {
        case .newspaper, .bookHighlight, .acidPop, .watermarkEcho, .editorialFlip, .magazine:
            return .editorial
        case .kineticNeon, .appleMaps, .imessage, .audioCorona, .kineticGrid, .zeroGravity, .hyperTunnel:
            return .reel
        case .cotodama, .cotodamaVisualizer, .cotodamaCanvas, .cotodamaFlow, .cotodamaBeat, .cotodamaBox:
            return .cotodama
        case .bigWord, .bigWords, .jumble, .karaoke, .pop, .echo, .poster, .metric:
            return .kinetic
        case .stars, .cyberpunk, .quantum, .neon, .terminal, .matrix, .horizon, .synthwave, .glitch, .orbit, .spotlight, .prism:
            return .cosmic
        case .vinyl, .cassette, .ipod, .disc, .typewriter, .cinema:
            return .retro
        case .aura, .minimal, .lens, .wave, .liquid, .whisper, .zen, .aurora:
            return .calm
        }
    }

    var icon: String {
        switch self {
        case .newspaper: return "newspaper.fill"
        case .bookHighlight: return "highlighter"
        case .acidPop: return "bolt.badge.a.fill"
        case .watermarkEcho: return "text.magnifyingglass"
        case .editorialFlip: return "circle.lefthalf.filled"
        case .kineticNeon: return "bolt.horizontal.fill"
        case .appleMaps: return "map.fill"
        case .imessage: return "message.fill"
        case .audioCorona: return "circle.circle.fill"
        case .kineticGrid: return "square.grid.3x3.fill"
        case .zeroGravity: return "bubbles.and.sparkles.fill"
        case .hyperTunnel: return "speedometer"
        case .cotodama, .cotodamaVisualizer, .cotodamaCanvas, .cotodamaFlow, .cotodamaBeat, .cotodamaBox:
            return "square.stack.3d.up.fill"
        case .vinyl, .disc: return "record.circle.fill"
        case .cassette: return "recordingtape"
        case .ipod: return "ipod"
        case .stars, .horizon: return "sparkles"
        case .matrix, .terminal: return "terminal.fill"
        case .karaoke: return "mic.fill"
        default: return "textformat"
        }
    }

    var hasLightCanvas: Bool {
        switch self {
        case .newspaper, .bookHighlight, .acidPop, .watermarkEcho, .editorialFlip:
            return true
        default:
            return false
        }
    }
}

struct Track: Equatable {
    var title: String
    var artist: String
    var album: String
    var duration: Double
    var artworkURL: URL?
    var source: String   // "Spotify" or "Music"
}

func supportDir() -> URL {
    let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Verse")
    try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
    return u
}

func palette(_ seed: String) -> [Color] {
    let raw = seed.unicodeScalars.reduce(7) { ($0 &* 31) &+ Int($1.value) }
    let h = ((raw % 360) + 360) % 360
    return [0, 40, 200].map { Color(hue: Double((h + $0) % 360) / 360, saturation: 0.7, brightness: 0.85) }
}

func verseFont(_ style: String, _ size: CGFloat, _ weight: Font.Weight) -> Font {
    switch style {
    case "serif": return .system(size: size, weight: weight, design: .serif)
    case "mono": return .system(size: size, weight: weight, design: .monospaced)
    case "default": return .system(size: size, weight: weight)
    default: return .system(size: size, weight: weight, design: .rounded)
    }
}

func verseAccent(_ key: String, _ cover: [Color]) -> Color {
    switch key {
    case "pink": return Color(red: 1, green: 0.3, blue: 0.7)
    case "cyan": return .cyan
    case "green": return Color(red: 0.25, green: 1, blue: 0.5)
    case "orange": return .orange
    case "white": return .white
    default: return cover.first ?? .pink
    }
}

func fmtTime(_ s: Double) -> String {
    let n = Int(max(0, s))
    return String(format: "%d:%02d", n / 60, n % 60)
}

struct WordPacing {
    let wordIndex: Int
    let wordFraction: Double
    let spokenProgress: Double
}

/// Adaptive syllable/character-weighted word pacing supporting Enhanced LRC word timestamps,
/// track-measured vocal speed (`secPerChar`), and proportional bar-fill across normal sung lines.
func computeWordPacing(lines: [LyricLine], index: Int, pos: Double, words: [String]) -> WordPacing {
    guard index >= 0, index < lines.count, !words.isEmpty else {
        return WordPacing(wordIndex: 0, wordFraction: 0, spokenProgress: 0)
    }
    let line = lines[index]
    let curTime = line.time
    let charCount = words.reduce(0) { $0 + $1.count }
    let rate = min(0.180, max(0.048, line.secPerChar))

    // 1. Exact Enhanced LRC per-word timestamps (<mm:ss.xx>) when available and aligned with displayed words
    if line.words.count >= 2 && line.words.count == words.count {
        let endTime = (index + 1 < lines.count) ? lines[index + 1].time : (line.words.last!.time + 0.6)
        let totalDur = max(0.3, endTime - curTime)
        var wi = 0
        for (i, w) in line.words.enumerated() {
            if pos >= w.time { wi = i } else { break }
        }
        let wStart = line.words[wi].time
        let wEnd = (wi + 1 < line.words.count) ? line.words[wi + 1].time : endTime
        let wDur = max(0.08, wEnd - wStart)
        let frac = min(1.0, max(0.0, (pos - wStart) / wDur))
        let prog = min(1.0, max(0.0, (pos - curTime) / totalDur))
        return WordPacing(wordIndex: wi, wordFraction: frac, spokenProgress: prog)
    }

    // 2. Intra-line pause weights (commas/dashes between words represent beat rests)
    let pauseMarkers: Set<Character> = [",", ";", "—", "-", "?", "!", "."]
    var internalPauseCount = 0
    let weights: [Double] = words.enumerated().map { idx, word in
        let isLast = (idx == words.count - 1)
        let hasInternalPause = !isLast && (word.last.map { pauseMarkers.contains($0) } ?? false)
        if hasInternalPause { internalPauseCount += 1 }
        return max(1.8, Double(word.count) * rate * 100.0 * 0.55 + 1.2 + (hasInternalPause ? 2.4 : 0.0))
    }

    let naturalVocalDur = Double(words.count) * 0.12 + Double(charCount) * rate + Double(internalPauseCount) * 0.35 + 0.12
    let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + max(2.8, naturalVocalDur + 0.4))
    let lineDur = max(0.50, nextTime - curTime)
    let elapsed = max(0.0, pos - curTime)

    // 3. Complete the spoken progression ~22% before the next line boundary so the final word ignites
    //    as it is sung (never trailing after the phrase ends) while still honoring slow ballad tempos.
    let spokenDur: Double
    if lineDur > 7.2 {
        spokenDur = min(lineDur * 0.78, max(2.8, naturalVocalDur))
    } else if words.count <= 2 && internalPauseCount == 0 && lineDur > 3.2 {
        spokenDur = min(lineDur * 0.76, max(1.8, naturalVocalDur))
    } else if lineDur > 4.4 {
        spokenDur = min(lineDur * 0.78, max(3.4, naturalVocalDur * 1.35))
    } else {
        spokenDur = lineDur * 0.78
    }
    let progress = min(1.0, elapsed / max(0.20, spokenDur))

    let totalWeight = max(1.0, weights.reduce(0, +))
    let targetWeight = progress * totalWeight

    var accum = 0.0
    for (i, w) in weights.enumerated() {
        if targetWeight <= accum + w || i == words.count - 1 {
            let localFrac = min(1.0, max(0.0, (targetWeight - accum) / w))
            return WordPacing(wordIndex: i, wordFraction: localFrac, spokenProgress: progress)
        }
        accum += w
    }
    return WordPacing(wordIndex: words.count - 1, wordFraction: 1.0, spokenProgress: progress)
}

/// Adaptive word-by-word pacing using the track's measured singing cadence.
func computeWordPacing(lines: [LyricLine], index: Int, pos: Double, wordCount: Int, wordDur: Double = 0.36) -> WordPacing {
    guard index >= 0, index < lines.count, wordCount > 0 else {
        return WordPacing(wordIndex: 0, wordFraction: 0, spokenProgress: 0)
    }
    let line = lines[index]
    let curTime = line.time
    let adaptedWordDur = (wordDur == 0.36) ? min(0.95, max(0.28, line.secPerChar * 6.0)) : wordDur
    let naturalVocalDur = Double(wordCount) * adaptedWordDur + 0.12
    let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + max(2.8, naturalVocalDur + 0.4))
    let lineDur = max(0.50, nextTime - curTime)
    let elapsed = max(0.0, pos - curTime)
    let spokenDur: Double
    if lineDur > 7.2 {
        spokenDur = min(lineDur * 0.78, max(2.8, naturalVocalDur))
    } else if wordCount <= 2 && lineDur > 3.2 {
        spokenDur = min(lineDur * 0.76, max(1.8, naturalVocalDur))
    } else if lineDur > 4.4 {
        spokenDur = min(lineDur * 0.78, max(3.4, naturalVocalDur * 1.35))
    } else {
        spokenDur = lineDur * 0.78
    }
    let p = min(1.0, elapsed / max(0.20, spokenDur))
    let scaled = min(Double(wordCount) - 0.0001, p * Double(wordCount))
    let wi = min(wordCount - 1, max(0, Int(scaled)))
    return WordPacing(wordIndex: wi, wordFraction: scaled - Double(wi), spokenProgress: p)
}

/// Returns real-time audio energy bands when capture is active, or musical beat synthesis synced to playback.
@MainActor
func verseAudioLevels(at date: Date, animated: Bool = true) -> (level: Double, low: Double, mid: Double, high: Double, transient: Double) {
    let snap = AudioReactor.shared.snapshot()
    if snap.active {
        return (snap.level, snap.low, snap.mid, snap.high, snap.transient)
    }
    guard animated else {
        return (0.25, 0.25, 0.25, 0.25, 0.0)
    }
    let t = date.timeIntervalSinceReferenceDate
    let songPos = NowPlaying.shared.isPlaying ? NowPlaying.shared.position(at: date) : t * 0.4
    let period = 60.0 / 118.0
    let ph = abs(songPos).truncatingRemainder(dividingBy: period)
    let kick = exp(-ph * 7.5)
    let offbeat = exp(-abs(ph - period * 0.5) * 10.0) * 0.45
    let low = min(1.0, 0.18 + kick * 0.78 + offbeat * 0.25)
    let mid = min(1.0, 0.28 + 0.32 * (0.5 + 0.5 * sin(t * 2.6)) + kick * 0.28)
    let high = min(1.0, 0.25 + 0.35 * (0.5 + 0.5 * cos(t * 4.1)) + offbeat * 0.30)
    let level = min(1.0, low * 0.45 + mid * 0.35 + high * 0.20)
    return (level, low, mid, high, kick)
}

/// Text style passed to every lyric theme.
struct LStyle {
    var font = "rounded"
    var scale = 1.0
    var align: TextAlignment = .center
    var upper = false
    var accent: Color = .pink
    var colors: [Color] = [.purple, .blue, .pink]
    var scatter = 0.5
    var lean = 0.5
    var palette: AdaptiveLyricsPalette? = nil

    func f(_ size: CGFloat, _ w: Font.Weight = .bold) -> Font { verseFont(font, size * CGFloat(scale), w) }
    func c(_ i: Int) -> Color { colors.isEmpty ? .pink : colors[i % colors.count] }
    func t(_ s: String) -> String { s.isEmpty ? "♪" : (upper ? s.uppercased() : s) }
    var frameAlign: Alignment { align == .leading ? .leading : .center }
}

/// Dynamic contrast and color adaptation for lyrics and visual elements,
/// resolving high-contrast legible palettes based on the album artwork luminance,
/// dominant colors, and background effect mode.
struct AdaptiveLyricsPalette {
    let heroColor: Color
    let secondaryColor: Color
    let inactiveColor: Color
    let accentGlow: Color
    let shadowColor: Color
    let shadowRadius: CGFloat
    let isLightBackground: Bool
    let scrimOpacity: Double
    let backdropDim: Double

    static func resolve(
        artwork: NSImage?,
        colors: [Color],
        backgroundMode: String = "artwork",
        effect: String = "cinematic",
        isLockScreen: Bool = true
    ) -> AdaptiveLyricsPalette {
        let primaryAccent = colors.first ?? Color.cyan

        if backgroundMode == "dark" {
            return AdaptiveLyricsPalette(
                heroColor: Color.white,
                secondaryColor: Color.white.opacity(0.85),
                inactiveColor: Color.white.opacity(0.48),
                accentGlow: primaryAccent.opacity(0.70),
                shadowColor: Color.black.opacity(0.85),
                shadowRadius: 14,
                isLightBackground: false,
                scrimOpacity: 0.0,
                backdropDim: 0.0
            )
        }

        let avgLum = artwork?.averageLuminance() ?? 0.25
        let centerLum = artwork?.centerLuminance() ?? 0.25
        let rawLum = max(avgLum, centerLum)

        let isBright = rawLum > 0.40

        let scrimOp: Double
        let extraDim: Double
        if isBright {
            scrimOp = min(0.60, 0.25 + (rawLum - 0.40) * 0.70)
            extraDim = min(0.38, 0.12 + (rawLum - 0.40) * 0.50)
        } else if rawLum > 0.22 {
            scrimOp = 0.18
            extraDim = 0.12
        } else {
            scrimOp = 0.06
            extraDim = 0.08
        }

        return AdaptiveLyricsPalette(
            heroColor: Color.white,
            secondaryColor: Color.white.opacity(0.88),
            inactiveColor: Color.white.opacity(0.55),
            accentGlow: primaryAccent.opacity(0.75),
            shadowColor: Color.black.opacity(0.92),
            shadowRadius: 14,
            isLightBackground: isBright,
            scrimOpacity: scrimOp,
            backdropDim: extraDim
        )
    }
}

extension NSImage {
    /// Computes perceived brightness / luminance (ITU-R BT.709) of the artwork [0.0...1.0].
    func averageLuminance() -> Double {
        guard let cg = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return 0.25 }
        let w = 24, h = 24
        var px = [UInt8](repeating: 0, count: w * h * 4)
        px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        var totalLum: Double = 0
        for i in 0..<(w * h) {
            let r = Double(px[i * 4]) / 255.0
            let g = Double(px[i * 4 + 1]) / 255.0
            let b = Double(px[i * 4 + 2]) / 255.0
            totalLum += (0.2126 * r + 0.7152 * g + 0.0722 * b)
        }
        return totalLum / Double(w * h)
    }

    /// Computes perceived brightness / luminance of the center region (where lyrics sit) [0.0...1.0].
    func centerLuminance() -> Double {
        guard let cg = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return 0.25 }
        let w = 24, h = 24
        var px = [UInt8](repeating: 0, count: w * h * 4)
        px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        var totalLum: Double = 0
        var count = 0
        for y in 6..<18 {
            for x in 6..<18 {
                let i = y * w + x
                let r = Double(px[i * 4]) / 255.0
                let g = Double(px[i * 4 + 1]) / 255.0
                let b = Double(px[i * 4 + 2]) / 255.0
                totalLum += (0.2126 * r + 0.7152 * g + 0.0722 * b)
                count += 1
            }
        }
        return count > 0 ? (totalLum / Double(count)) : 0.25
    }

    /// Picks up to 3 vivid dominant colours from the artwork.
    func dominantColors() -> [Color] {
        guard let cg = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return [] }
        let w = 24, h = 24
        var px = [UInt8](repeating: 0, count: w * h * 4)
        px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8,
                                      bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        var weight = [Double](repeating: 0, count: 12)
        var sum = [(Double, Double, Double)](repeating: (0, 0, 0), count: 12)
        for i in 0..<(w * h) {
            let c = NSColor(red: CGFloat(px[i * 4]) / 255, green: CGFloat(px[i * 4 + 1]) / 255,
                            blue: CGFloat(px[i * 4 + 2]) / 255, alpha: 1)
            var hh: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0, a: CGFloat = 0
            c.getHue(&hh, saturation: &s, brightness: &v, alpha: &a)
            let wt = Double(s * v) + 0.02
            let b = min(11, Int(hh * 12))
            weight[b] += wt
            sum[b] = (sum[b].0 + Double(hh) * wt, sum[b].1 + Double(s) * wt, sum[b].2 + Double(v) * wt)
        }
        let top = weight.enumerated().sorted { $0.element > $1.element }.prefix(3).filter { $0.element > 0.05 }
        return top.map {
            let t = sum[$0.offset], wt = weight[$0.offset]
            return Color(hue: t.0 / wt, saturation: min(1, max(0.45, t.1 / wt)), brightness: min(1, max(0.65, t.2 / wt)))
        }
    }
}

struct CoverView: View {
    var art: NSImage?
    var size: CGFloat
    var radius: CGFloat? = nil
    var animated: Bool? = nil
    @AppStorage(K.animateCover) private var animateCover = true
    @ObservedObject private var np = NowPlaying.shared

    private var isLiveAnimated: Bool {
        if let a = animated { return a && np.isPlaying }
        return animateCover && size >= 70 && np.isPlaying
    }

    var body: some View {
        let r = radius ?? size * 0.22
        if isLiveAnimated, let art {
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                let snap = AudioReactor.shared.snapshot()
                let pulse = snap.active ? (snap.transient * 0.85 + snap.low * 0.45) : (0.5 + 0.5 * sin(t * 2.8))
                let bump = CGFloat(min(0.065, 0.05 * pulse))

                // Gyroscopic 3D perspective tilt
                let pitch = sin(t * 0.8) * 6.5
                let roll = cos(t * 0.65) * 7.5
                let sheenOffset = CGFloat((t * 0.38).truncatingRemainder(dividingBy: 2.2) - 0.6) * size * 2.2

                ZStack {
                    // 1. Ambient chromatic aura bloom behind cover
                    if size >= 100 {
                        let auraColor = np.colors.first ?? .cyan
                        RoundedRectangle(cornerRadius: r * 1.15, style: .continuous)
                            .fill(auraColor.opacity(0.38 + 0.22 * pulse))
                            .blur(radius: size * 0.15)
                            .scaleEffect(1.0 + bump * 1.4)
                    }

                    // 2. Physical Album Cover artwork
                    Image(nsImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: size, height: size)
                        .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
                        .overlay(
                            // 3. Holographic Specular Light Sheen (sweeps diagonally across lacquer finish)
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: 0.0),
                                    .init(color: Color.white.opacity(0.0), location: 0.35),
                                    .init(color: Color.white.opacity(0.35), location: 0.50),
                                    .init(color: Color.white.opacity(0.0), location: 0.65),
                                    .init(color: .clear, location: 1.0)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            .offset(x: sheenOffset, y: sheenOffset)
                            .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
                            .blendMode(.plusLighter)
                        )
                        .overlay(
                            // 4. Subtle physical rim bevel highlight
                            RoundedRectangle(cornerRadius: r, style: .continuous)
                                .stroke(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.35), Color.white.opacity(0.08), Color.black.opacity(0.40)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1.2
                                )
                        )
                }
                .scaleEffect(1.0 + bump)
                .rotation3DEffect(.degrees(pitch), axis: (x: 1, y: 0, z: 0), perspective: 0.75)
                .rotation3DEffect(.degrees(roll), axis: (x: 0, y: 1, z: 0), perspective: 0.75)
            }
            .frame(width: size, height: size)
        } else {
            Group {
                if let art {
                    Image(nsImage: art).resizable().scaledToFill()
                } else {
                    ZStack { Color.white.opacity(0.12); Image(systemName: "music.note").foregroundStyle(.white.opacity(0.6)) }
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: r, style: .continuous))
        }
    }
}

/// Real notch geometry of the main display, so nothing is ever drawn under the camera cut-out.
enum NotchInfo {
    static var hasNotch: Bool { (NSScreen.main?.safeAreaInsets.top ?? 0) > 0 }
    /// Height of the notch (or a menu-bar-sized strip on Macs without one).
    static var height: CGFloat { hasNotch ? (NSScreen.main?.safeAreaInsets.top ?? 32) : 28 }
    /// Width of the notch cut-out; 0 on Macs without one.
    static var width: CGFloat {
        guard hasNotch, let scr = NSScreen.main,
              let l = scr.auxiliaryTopLeftArea, let r = scr.auxiliaryTopRightArea else { return 0 }
        return max(0, scr.frame.width - l.width - r.width)
    }
}
