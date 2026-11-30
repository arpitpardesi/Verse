import SwiftUI
import AppKit

// MARK: - 1. Kinetic Neon Cascade Theme (Matching Reel 1: DgQ_t0Rs1yC)

struct KineticNeonCascadeView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var words: [String] {
        curLine.split(separator: " ").map(String.init)
    }

    private var prefixText: String {
        guard words.count > 1 else { return "" }
        return words.dropLast().joined(separator: " ")
    }

    private var heroWord: String {
        words.last ?? curLine
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let pulse = smp.active ? Double(smp.low) : 0.4
            let glowScale = 1.0 + 0.08 * pulse

            VStack(spacing: 6) {
                if !prefixText.isEmpty {
                    Text(prefixText.lowercased())
                        .font(.system(size: 26 * CGFloat(s.scale), weight: .bold, design: .default))
                        .foregroundStyle(Color.white.opacity(0.78))
                        .shadow(color: Color.black.opacity(0.85), radius: 6, x: 0, y: 2)
                        .multilineTextAlignment(.center)
                        .transition(.scale(scale: 0.95).combined(with: .opacity))
                }

                Text(heroWord.lowercased())
                    .font(.system(size: 72 * CGFloat(s.scale), weight: .black, design: .default))
                    .foregroundStyle(Color.white)
                    // High-intensity multi-layer neon tube glow
                    .shadow(color: Color.white.opacity(0.95), radius: 2)
                    .shadow(color: accent.opacity(0.95), radius: 10 * glowScale)
                    .shadow(color: accent.opacity(0.85), radius: 24 * glowScale)
                    .shadow(color: accent.opacity(0.60), radius: 50 * glowScale)
                    .multilineTextAlignment(.center)
                    .scaleEffect(glowScale)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
            .padding(.horizontal, 40)
            .animation(.spring(response: 0.35, dampingFraction: 0.76), value: index)
            .id(index)
        }
    }
}

// MARK: - 2. Apple Maps Live Activity Card Theme (Matching Reel 2: DgLVfpagGpC & DgDc9LCgFDx)

struct AppleMapsCardView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var locationName: String {
        let t = NowPlaying.shared.track
        let title = t?.title ?? ""
        let artist = t?.artist ?? ""

        // Curated dynamic location based on song context
        let hash = abs((title.hashValue ^ artist.hashValue))
        let locations = [
            "Marina Bay, Singapore",
            "The Strip, Las Vegas",
            "Times Square, New York",
            "Shibuya Crossing, Tokyo",
            "Sunset Boulevard, Los Angeles",
            "Abbey Road, London",
            "Champs-Élysées, Paris",
            "Duomo di Milano, Italy",
            "Bondi Beach, Sydney"
        ]
        return locations[hash % locations.count]
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let radarScale = 1.0 + 1.2 * (t.truncatingRemainder(dividingBy: 2.0) / 2.0)
            let radarAlpha = max(0.0, 1.0 - (t.truncatingRemainder(dividingBy: 2.0) / 2.0))

            VStack(spacing: 0) {
                // Top Half: Stylized Vector Map Preview
                ZStack {
                    // Dark Map Canvas (terrain & roads)
                    Canvas { c, sz in
                        // Background terrain
                        c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.13, green: 0.15, blue: 0.17)))

                        // Curved River / Waterway
                        var water = Path()
                        water.move(to: CGPoint(x: 0, y: sz.height * 0.7))
                        water.addCurve(
                            to: CGPoint(x: sz.width, y: sz.height * 0.25),
                            control1: CGPoint(x: sz.width * 0.35, y: sz.height * 0.9),
                            control2: CGPoint(x: sz.width * 0.65, y: sz.height * 0.1)
                        )
                        water.addLine(to: CGPoint(x: sz.width, y: sz.height))
                        water.addLine(to: CGPoint(x: 0, y: sz.height))
                        water.closeSubpath()
                        c.fill(water, with: .color(Color(red: 0.08, green: 0.20, blue: 0.38)))

                        // Major Road Lines
                        var roads = Path()
                        roads.move(to: CGPoint(x: sz.width * 0.2, y: 0))
                        roads.addLine(to: CGPoint(x: sz.width * 0.8, y: sz.height))
                        roads.move(to: CGPoint(x: 0, y: sz.height * 0.45))
                        roads.addLine(to: CGPoint(x: sz.width, y: sz.height * 0.45))
                        roads.move(to: CGPoint(x: sz.width * 0.65, y: 0))
                        roads.addLine(to: CGPoint(x: sz.width * 0.35, y: sz.height))
                        c.stroke(roads, with: .color(Color.white.opacity(0.22)), lineWidth: 3.5)

                        // Subtle secondary street grid
                        for x in stride(from: 40.0, to: Double(sz.width), by: 60.0) {
                            var minor = Path()
                            minor.move(to: CGPoint(x: x, y: 0))
                            minor.addLine(to: CGPoint(x: x + 20, y: sz.height))
                            c.stroke(minor, with: .color(Color.white.opacity(0.08)), lineWidth: 1.0)
                        }
                    }

                    // Pulsing Apple Maps Location Pin (📍)
                    ZStack {
                        // Expanding radar wave
                        Circle()
                            .stroke(accent.opacity(radarAlpha * 0.8), lineWidth: 2.0)
                            .frame(width: 32 * CGFloat(radarScale), height: 32 * CGFloat(radarScale))

                        // Purple/Accent Pin Head
                        Circle()
                            .fill(accent)
                            .frame(width: 22, height: 22)
                            .shadow(color: accent.opacity(0.85), radius: 8)
                            .overlay(
                                Circle().fill(Color.white).frame(width: 8, height: 8)
                            )
                    }

                    // Top Card Header
                    VStack {
                        HStack {
                            HStack(spacing: 4) {
                                Image(systemName: "applelogo")
                                    .font(.system(size: 11, weight: .bold))
                                Text("Maps")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(Color.white.opacity(0.92))
                            .shadow(color: Color.black.opacity(0.8), radius: 3)

                            Spacer()

                            Text("LIVE")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.black.opacity(0.55), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)

                        Spacer()
                    }
                }
                .frame(height: 115)
                .clipped()

                // Bottom Half: Live Lyrics & Location Subtitle
                VStack(alignment: .leading, spacing: 6) {
                    Text(curLine)
                        .font(.system(size: 22 * CGFloat(s.scale), weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .shadow(color: Color.black.opacity(0.9), radius: 4)
                        .id(index)
                        .transition(.opacity)

                    HStack {
                        HStack(spacing: 5) {
                            Image(systemName: "location.north.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Color.cyan)
                                .rotationEffect(.degrees(45))
                            Text(locationName)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.75))
                        }

                        Spacer()

                        HStack(spacing: 3) {
                            Image(systemName: "applelogo")
                            Text("Pay")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.48))
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(white: 0.08).opacity(0.95))
            }
            .frame(width: min(440, NSScreen.main?.frame.width ?? 440) * 0.88, height: 215)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1.2)
            )
            .shadow(color: Color.black.opacity(0.85), radius: 28, x: 0, y: 14)
            .shadow(color: accent.opacity(0.25), radius: 18)
            .animation(.spring(response: 0.38, dampingFraction: 0.82), value: index)
        }
    }
}

// MARK: - 3. Apple iMessage Chat Bubbles Theme (Matching Reel 3: DgDc9LCgFDx)

struct IMessageLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var recentIndices: [Int] {
        guard index >= 0, !lines.isEmpty else { return [] }
        let start = max(0, index - 2)
        return Array(start...index)
    }

    var body: some View {
        VStack(spacing: 12) {
            // Header: Contact Profile
            HStack(spacing: 8) {
                if let art = NowPlaying.shared.artwork {
                    Image(nsImage: art)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 30, height: 30)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                } else {
                    Circle()
                        .fill(Color.gray.opacity(0.4))
                        .frame(width: 30, height: 30)
                        .overlay(
                            Image(systemName: "person.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.white)
                        )
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(NowPlaying.shared.track?.artist ?? "iMessage")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                    Text("iMessage • Now")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.55))
                }
            }
            .padding(.bottom, 6)

            // Conversation Stream (Up to 3 Recent Lines)
            VStack(spacing: 10) {
                ForEach(recentIndices, id: \.self) { i in
                    let isCur = (i == index)
                    let isOutgoing = (i % 2 == 0)
                    let text = lines[i].text.trimmingCharacters(in: .whitespacesAndNewlines)

                    HStack {
                        if isOutgoing { Spacer(minLength: 40) }

                        Text(text)
                            .font(.system(size: isCur ? 19 * CGFloat(s.scale) : 16 * CGFloat(s.scale), weight: isCur ? .semibold : .medium, design: .default))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(
                                isOutgoing
                                    ? Color(red: 0.05, green: 0.52, blue: 1.0) // Apple iMessage Blue
                                    : Color(white: 0.22).opacity(0.92),        // Apple Incoming Gray
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .opacity(isCur ? 1.0 : 0.50)
                            .scaleEffect(isCur ? 1.0 : 0.95)
                            .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 2)

                        if !isOutgoing { Spacer(minLength: 40) }
                    }
                    .transition(.asymmetric(
                        insertion: .scale(scale: 0.85).combined(with: .opacity).combined(with: .offset(y: 12)),
                        removal: .opacity
                    ))
                }
            }
            .frame(maxWidth: 480)

            // Subtitle status: "Delivered"
            HStack {
                Spacer()
                Text("Delivered")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.40))
                    .padding(.trailing, 8)
            }
            .frame(maxWidth: 480)
        }
        .padding(.horizontal, 32)
        .animation(.spring(response: 0.38, dampingFraction: 0.80), value: index)
    }
}

// MARK: - 4. 360° Radial Audio Corona / Celestial Orb Theme (Matching Reel 4: DfygIWuPap3)

struct AudioCoronaOrbView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var prevLine: String {
        guard index > 0, index - 1 < lines.count else { return "" }
        return lines[index - 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var nextLine: String {
        guard index + 1 < lines.count else { return "" }
        return lines[index + 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let spin = t * 30.0

            GeometryReader { geo in
                let sz = geo.size

                HStack(alignment: .center, spacing: 32) {
                    // Left Side: Bold Cinematic Uppercase Lyrics
                    VStack(alignment: .leading, spacing: 14) {
                        if !prevLine.isEmpty {
                            Text(prevLine.uppercased())
                                .font(.system(size: 17 * CGFloat(s.scale), weight: .bold, design: .default))
                                .foregroundStyle(Color.white.opacity(0.25))
                                .lineLimit(1)
                        }

                        Text(curLine.uppercased())
                            .font(.system(size: 38 * CGFloat(s.scale), weight: .black, design: .default))
                            .foregroundStyle(Color.white)
                            .shadow(color: Color.black.opacity(0.9), radius: 8, x: 0, y: 2)
                            .shadow(color: accent.opacity(0.85), radius: 24)
                            .lineLimit(3)
                            .minimumScaleFactor(0.65)
                            .id(index)
                            .transition(.scale(scale: 0.94).combined(with: .opacity))

                        if !nextLine.isEmpty {
                            Text(nextLine.uppercased())
                                .font(.system(size: 19 * CGFloat(s.scale), weight: .bold, design: .default))
                                .foregroundStyle(Color.white.opacity(0.42))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: sz.width * 0.48, alignment: .leading)
                    .padding(.leading, 48)

                    Spacer()

                    // Right Side: 360° Radial Audio Corona Visualizer
                    ZStack {
                        // 1. Surrounding 72 Radial Frequency Bars
                        Canvas { c, canvasSize in
                            let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                            let innerR: CGFloat = 88.0
                            let barCount = 72

                            for i in 0..<barCount {
                                let angleDeg = Double(i) * (360.0 / Double(barCount))
                                let angleRad = angleDeg * .pi / 180.0

                                // Audio energy distribution
                                let f = Double(i) / Double(barCount)
                                let energy: Double
                                if smp.active {
                                    energy = (f < 0.33 ? smp.low : (f < 0.66 ? smp.mid : smp.high))
                                } else {
                                    energy = 0.35 + 0.30 * sin(t * 3.0 + Double(i) * 0.4)
                                }

                                let barHeight = CGFloat(8.0 + 34.0 * pow(energy, 1.2))
                                let p0 = CGPoint(
                                    x: center.x + CGFloat(cos(angleRad)) * innerR,
                                    y: center.y + CGFloat(sin(angleRad)) * innerR
                                )
                                let p1 = CGPoint(
                                    x: center.x + CGFloat(cos(angleRad)) * (innerR + barHeight),
                                    y: center.y + CGFloat(sin(angleRad)) * (innerR + barHeight)
                                )

                                var bar = Path()
                                bar.move(to: p0)
                                bar.addLine(to: p1)

                                c.stroke(
                                    bar,
                                    with: .linearGradient(
                                        Gradient(colors: [Color.white.opacity(0.95), accent.opacity(0.85)]),
                                        startPoint: p0,
                                        endPoint: p1
                                    ),
                                    lineWidth: 2.2
                                )
                            }
                        }
                        .frame(width: 270, height: 270)

                        // 2. Central Album Artwork Orb / Planetary Disc
                        ZStack {
                            if let art = NowPlaying.shared.artwork {
                                Image(nsImage: art)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 170, height: 170)
                                    .clipShape(Circle())
                                    .rotationEffect(.degrees(animated && NowPlaying.shared.isPlaying ? spin.truncatingRemainder(dividingBy: 360) : 0))
                            } else {
                                Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [accent.opacity(0.85), Color.blue.opacity(0.9), Color.black],
                                            center: .center,
                                            startRadius: 0,
                                            endRadius: 85
                                        )
                                    )
                                    .frame(width: 170, height: 170)
                                    .overlay(
                                        Image(systemName: "music.note")
                                            .font(.system(size: 44, weight: .bold))
                                            .foregroundStyle(Color.white)
                                    )
                            }
                        }
                        .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.5))
                        .shadow(color: accent.opacity(0.90), radius: 28)
                        .shadow(color: Color.black.opacity(0.8), radius: 14)
                    }
                    .frame(maxWidth: sz.width * 0.44, alignment: .center)
                    .padding(.trailing, 48)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.80), value: index)
        }
    }
}
