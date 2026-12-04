import SwiftUI
import AppKit

// MARK: - 1. Kinetic Neon Cascade Theme (Full-Screen 3D Flowing Depth Stream)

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

    private var prevLine: String {
        guard index > 0, index - 1 < lines.count else { return "" }
        return lines[index - 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var nextLine: String {
        guard index + 1 < lines.count else { return "" }
        return lines[index + 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var words: [String] {
        let w = curLine.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)
            let continuousPos = Double(pacing.wordIndex) + pacing.wordFraction

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let minSide = min(w, h)
                let heroFont = max(18, min(92, minSide * 0.135)) * CGFloat(s.scale)
                let stepY = max(24, min(96, h * 0.145))

                ZStack {
                    // 1. Full-screen ambient neon aurora ribbons & rising embers
                    Canvas { c, sz in
                        let glowR = max(sz.width, sz.height) * (0.42 + 0.08 * pulse)
                        let cx = sz.width * 0.5 + CGFloat(sin(t * 0.4)) * sz.width * 0.12
                        let cy = sz.height * 0.5 + CGFloat(cos(t * 0.3)) * sz.height * 0.08
                        c.fill(
                            Path(ellipseIn: CGRect(x: cx - glowR, y: cy - glowR, width: glowR * 2, height: glowR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [accent.opacity(0.24 + 0.16 * pulse), s.c(1).opacity(0.08), .clear]),
                                center: CGPoint(x: cx, y: cy),
                                startRadius: 0,
                                endRadius: glowR
                            )
                        )

                        for i in 0..<24 {
                            let seed = Double(i) * 137.5
                            let px = (sin(seed + t * 0.25) * 0.46 + 0.5) * sz.width
                            let py = (1.0 - (t * (0.06 + Double(i % 4) * 0.025) + Double(i) / 24.0).truncatingRemainder(dividingBy: 1.0)) * sz.height
                            let pr = CGFloat(2.0 + 2.5 * (0.5 + 0.5 * sin(t * 2.0 + seed)))
                            c.fill(
                                Path(ellipseIn: CGRect(x: px - pr, y: py - pr, width: pr * 2, height: pr * 2)),
                                with: .color((i % 3 == 0 ? Color.white : accent).opacity(0.30 + 0.35 * pulse))
                            )
                        }
                    }

                    // 2. Context lines anchored cleanly at upper / lower periphery
                    if h > 160 {
                        if !prevLine.isEmpty {
                            Text(s.upper ? prevLine.uppercased() : prevLine)
                                .font(.system(size: max(12, min(22, minSide * 0.032)) * CGFloat(s.scale), weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.28))
                                .lineLimit(1)
                                .position(x: w * 0.5, y: h * 0.13)
                        }
                        if !nextLine.isEmpty {
                            Text(s.upper ? nextLine.uppercased() : nextLine)
                                .font(.system(size: max(12, min(22, minSide * 0.032)) * CGFloat(s.scale), weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.28))
                                .lineLimit(1)
                                .position(x: w * 0.5, y: h * 0.87)
                        }
                    }

                    // 3. Smooth Continuous 3D Flowing Word Stream spanning screen height & width
                    ForEach(0..<words.count, id: \.self) { i in
                        let delta = Double(i) - continuousPos
                        let absDelta = abs(delta)
                        let isCurrent = (i == pacing.wordIndex)

                        // Smooth spatial wave X across screen width so cascade feels panoramic
                        let lateralWave = sin(Double(i) * 1.15 + Double(index) * 0.7) * Double(w) * (absDelta < 0.5 ? 0.06 : 0.18)
                        let yPos = h * 0.5 + CGFloat(delta) * stepY
                        let depthScale = max(0.38, 1.0 - absDelta * 0.18)
                        let opacity = max(0.0, 1.0 - absDelta * 0.28)
                        let blurRadius = CGFloat(max(0.0, absDelta - 0.35) * 1.6)
                        let tiltAngle = max(-22.0, min(22.0, delta * 7.5))

                        if opacity > 0.03 {
                            Text(s.upper ? words[i].uppercased() : words[i].lowercased())
                                .font(.system(size: heroFont, weight: isCurrent ? .black : .bold, design: .default))
                                .foregroundStyle(isCurrent ? Color.white : Color.white.opacity(opacity * 0.82))
                                .lineLimit(1)
                                .minimumScaleFactor(0.4)
                                .shadow(color: Color.black.opacity(0.9), radius: 6, x: 0, y: 3)
                                .modifier(NeonGlowModifier(isCurrent: isCurrent, accent: accent, pulse: pulse))
                                .scaleEffect(depthScale)
                                .blur(radius: blurRadius)
                                .rotation3DEffect(.degrees(tiltAngle), axis: (x: 1, y: 0, z: 0), perspective: 0.75)
                                .position(x: w * 0.5 + CGFloat(lateralWave), y: yPos)
                                .zIndex(20.0 - absDelta)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
    }
}

private struct NeonGlowModifier: ViewModifier {
    let isCurrent: Bool
    let accent: Color
    let pulse: Double

    func body(content: Content) -> some View {
        if isCurrent {
            content
                .shadow(color: Color.white.opacity(0.95), radius: 2)
                .shadow(color: accent.opacity(0.95), radius: 10 * (1.0 + 0.20 * pulse))
                .shadow(color: accent.opacity(0.85), radius: 26 * (1.0 + 0.25 * pulse))
                .shadow(color: accent.opacity(0.55), radius: 52 * (1.0 + 0.30 * pulse))
        } else {
            content
        }
    }
}

// MARK: - 2. Apple Maps Live Activity Theme (Full-Screen 3D Flyover & Floating Live Bar)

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

    private var nextLine: String {
        guard index + 1 < lines.count else { return "" }
        return lines[index + 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var locationName: String {
        let t = NowPlaying.shared.track
        let title = t?.title ?? ""
        let artist = t?.artist ?? ""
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
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let radarCycle = (t * 0.72).truncatingRemainder(dividingBy: 1.0)
            let radarScale1 = 1.0 + 2.4 * radarCycle
            let radarAlpha1 = max(0.0, 1.0 - radarCycle)
            let radarCycle2 = (t * 0.72 + 0.5).truncatingRemainder(dividingBy: 1.0)
            let radarScale2 = 1.0 + 2.4 * radarCycle2
            let radarAlpha2 = max(0.0, 1.0 - radarCycle2)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompactTile = minSide < 150
                let cardW = min(sz.width * 0.86, 860)

                ZStack {
                    // 1. Full-Screen Animated 3D Apple Maps Flyover Canvas
                    Canvas { c, csz in
                        // Midnight satellite terrain
                        c.fill(Path(CGRect(origin: .zero, size: csz)), with: .color(Color(red: 0.055, green: 0.075, blue: 0.105)))

                        // Smooth Flyover camera drift
                        let driftX = CGFloat(t * 22.0).truncatingRemainder(dividingBy: 260)
                        let driftY = CGFloat(sin(t * 0.18) * 18.0)

                        // Curved Midnight Waterway spanning entire width
                        var water = Path()
                        water.move(to: CGPoint(x: -40, y: csz.height * 0.72 + driftY))
                        water.addCurve(
                            to: CGPoint(x: csz.width + 40, y: csz.height * 0.24 - driftY),
                            control1: CGPoint(x: csz.width * 0.35, y: csz.height * 0.90 + driftY),
                            control2: CGPoint(x: csz.width * 0.65, y: csz.height * 0.06 - driftY)
                        )
                        water.addLine(to: CGPoint(x: csz.width + 40, y: csz.height + 40))
                        water.addLine(to: CGPoint(x: -40, y: csz.height + 40))
                        water.closeSubpath()
                        c.fill(water, with: .linearGradient(
                            Gradient(colors: [Color(red: 0.03, green: 0.12, blue: 0.24), Color(red: 0.02, green: 0.06, blue: 0.14)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: csz.height)
                        ))

                        // Subtle street grid scrolling smoothly
                        let gridSpacing: CGFloat = max(44, min(90, csz.width * 0.08))
                        var gx = -driftX
                        while gx < csz.width + gridSpacing {
                            var st = Path()
                            st.move(to: CGPoint(x: gx, y: 0))
                            st.addLine(to: CGPoint(x: gx + csz.height * 0.18, y: csz.height))
                            c.stroke(st, with: .color(Color.white.opacity(0.045)), lineWidth: 1)
                            gx += gridSpacing
                        }
                        var gy: CGFloat = 0
                        while gy < csz.height + gridSpacing {
                            var st = Path()
                            st.move(to: CGPoint(x: 0, y: gy))
                            st.addLine(to: CGPoint(x: csz.width, y: gy + sin(t * 0.1) * 12))
                            c.stroke(st, with: .color(Color.white.opacity(0.04)), lineWidth: 1)
                            gy += gridSpacing
                        }

                        // Extruded 3D Isometric Skyline Buildings distributed across entire viewport
                        let bCols = 7
                        let bRows = 4
                        let stepX = (csz.width + 260) / CGFloat(bCols)
                        let stepY = csz.height / CGFloat(bRows)
                        for r in 0..<bRows {
                            for col in 0...bCols {
                                let seed = r * 31 + col * 17
                                let bw = CGFloat(24 + (seed % 26)) * max(0.6, min(1.3, csz.width / 1000))
                                let bh = CGFloat(20 + ((seed * 7) % 34)) * max(0.6, min(1.3, csz.height / 700))
                                let bd = CGFloat(10 + (seed % 10))
                                let rawX = CGFloat(col) * stepX - driftX + CGFloat((seed % 40) - 20)
                                let rawY = CGFloat(r) * stepY + stepY * 0.35 + CGFloat(((seed * 3) % 30) - 15) + driftY * 0.5

                                var front = Path()
                                front.addRect(CGRect(x: rawX, y: rawY, width: bw, height: bh))
                                c.fill(front, with: .color(Color(red: 0.11, green: 0.13, blue: 0.17).opacity(0.88)))

                                var side = Path()
                                side.move(to: CGPoint(x: rawX + bw, y: rawY))
                                side.addLine(to: CGPoint(x: rawX + bw + bd, y: rawY - bd * 0.6))
                                side.addLine(to: CGPoint(x: rawX + bw + bd, y: rawY + bh - bd * 0.6))
                                side.addLine(to: CGPoint(x: rawX + bw, y: rawY + bh))
                                side.closeSubpath()
                                c.fill(side, with: .color(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.92)))

                                var roof = Path()
                                roof.move(to: CGPoint(x: rawX, y: rawY))
                                roof.addLine(to: CGPoint(x: rawX + bd, y: rawY - bd * 0.6))
                                roof.addLine(to: CGPoint(x: rawX + bw + bd, y: rawY - bd * 0.6))
                                roof.addLine(to: CGPoint(x: rawX + bw, y: rawY))
                                roof.closeSubpath()
                                c.fill(roof, with: .color(Color(red: 0.18, green: 0.21, blue: 0.27).opacity(0.92)))
                                c.stroke(roof, with: .color(accent.opacity(0.14 + 0.15 * pulse)), lineWidth: 0.8)
                            }
                        }

                        // Glowing Illuminated Route Artery & Flowing Traffic Light Pulses
                        var route = Path()
                        let p0 = CGPoint(x: 0, y: csz.height * 0.42)
                        let p3 = CGPoint(x: csz.width, y: csz.height * 0.52)
                        let c1 = CGPoint(x: csz.width * 0.36, y: csz.height * 0.28)
                        let c2 = CGPoint(x: csz.width * 0.64, y: csz.height * 0.72)
                        route.move(to: p0)
                        route.addCurve(to: p3, control1: c1, control2: c2)

                        c.drawLayer { l in
                            l.addFilter(.blur(radius: 6))
                            l.stroke(route, with: .color(accent.opacity(0.45 + 0.25 * pulse)), lineWidth: 7)
                        }
                        c.stroke(route, with: .color(Color.cyan.opacity(0.85)), lineWidth: 2.8)

                        // Moving navigation photon dots
                        for k in 0..<4 {
                            let u = (t * 0.22 + Double(k) * 0.25).truncatingRemainder(dividingBy: 1.0)
                            let oneMinusU = 1.0 - u
                            let bx = pow(oneMinusU, 3) * p0.x + 3 * pow(oneMinusU, 2) * u * c1.x + 3 * oneMinusU * pow(u, 2) * c2.x + pow(u, 3) * p3.x
                            let by = pow(oneMinusU, 3) * p0.y + 3 * pow(oneMinusU, 2) * u * c1.y + 3 * oneMinusU * pow(u, 2) * c2.y + pow(u, 3) * p3.y
                            c.fill(
                                Path(ellipseIn: CGRect(x: bx - 3.5, y: by - 3.5, width: 7, height: 7)),
                                with: .color(Color.white.opacity(0.92))
                            )
                        }
                    }

                    // Soft edge vignette
                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.35),
                            .init(color: Color.black.opacity(0.55), location: 1.0)
                        ],
                        center: .center,
                        startRadius: minSide * 0.25,
                        endRadius: max(sz.width, sz.height) * 0.75
                    )

                    // 2. Elevated Navigation Pin & Sonar Waves in Upper-Center Terrain
                    VStack(spacing: isCompactTile ? 6 : 22) {
                        if !isCompactTile {
                            Spacer()
                        }

                        ZStack {
                            Ellipse()
                                .fill(Color.black.opacity(0.6))
                                .frame(width: isCompactTile ? 14 : 28, height: isCompactTile ? 6 : 12)
                                .offset(y: isCompactTile ? 10 : 22)

                            Circle()
                                .stroke(accent.opacity(radarAlpha1 * 0.80), lineWidth: isCompactTile ? 1.5 : 2.4)
                                .frame(width: (isCompactTile ? 20 : 48) * CGFloat(radarScale1), height: (isCompactTile ? 20 : 48) * CGFloat(radarScale1))
                            Circle()
                                .stroke(Color.cyan.opacity(radarAlpha2 * 0.70), lineWidth: isCompactTile ? 1.0 : 1.8)
                                .frame(width: (isCompactTile ? 20 : 48) * CGFloat(radarScale2), height: (isCompactTile ? 20 : 48) * CGFloat(radarScale2))

                            Circle()
                                .fill(LinearGradient(colors: [Color(red: 0.78, green: 0.34, blue: 1.0), accent], startPoint: .top, endPoint: .bottom))
                                .frame(width: (isCompactTile ? 18 : 38) * (1.0 + 0.08 * pulse), height: (isCompactTile ? 18 : 38) * (1.0 + 0.08 * pulse))
                                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.5))
                                .overlay(
                                    Image(systemName: "location.fill")
                                        .font(.system(size: isCompactTile ? 8 : 16, weight: .black))
                                        .foregroundStyle(Color.white)
                                )
                                .shadow(color: accent.opacity(0.9), radius: 14)
                        }

                        if !isCompactTile {
                            Spacer()
                        }

                        // 3. Full-Span Floating Apple Maps Frosted Live Navigation Card
                        VStack(alignment: .leading, spacing: isCompactTile ? 3 : 10) {
                            if !isCompactTile {
                                HStack {
                                    HStack(spacing: 6) {
                                        Image(systemName: "applelogo")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("Maps • Live Route")
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                    }
                                    .foregroundStyle(Color.white.opacity(0.9))

                                    Spacer()

                                    HStack(spacing: 5) {
                                        Circle()
                                            .fill(Color.green)
                                            .frame(width: 6, height: 6)
                                            .scaleEffect(1.0 + 0.35 * pulse)
                                        Text("LIVE")
                                            .font(.system(size: 10, weight: .black, design: .monospaced))
                                    }
                                    .foregroundStyle(Color.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3.5)
                                    .background(Color.black.opacity(0.5), in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 0.8))
                                }
                            }

                            Text(s.upper ? curLine.uppercased() : curLine)
                                .font(.system(size: max(12, min(42, sz.height * 0.052)) * CGFloat(s.scale), weight: .bold, design: .rounded))
                                .foregroundStyle(Color.white)
                                .lineLimit(2)
                                .minimumScaleFactor(0.5)
                                .shadow(color: Color.black.opacity(0.9), radius: 5)
                                .id(index)
                                .transition(.asymmetric(
                                    insertion: .opacity.combined(with: .offset(y: 10)),
                                    removal: .opacity
                                ))

                            if !nextLine.isEmpty && !isCompactTile {
                                Text("THEN: \(nextLine)")
                                    .font(.system(size: max(11, min(16, sz.height * 0.022)), weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.50))
                                    .lineLimit(1)
                            }

                            if !isCompactTile {
                                HStack {
                                    HStack(spacing: 6) {
                                        Image(systemName: "location.north.fill")
                                            .font(.system(size: 11, weight: .black))
                                            .foregroundStyle(Color.cyan)
                                            .rotationEffect(.degrees(45))
                                        Text(locationName)
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .foregroundStyle(Color.white.opacity(0.80))
                                    }
                                    Spacer()
                                    if let dur = NowPlaying.shared.track?.duration, dur > 0 {
                                        Text("ETA -\(fmtTime(max(0, dur - pos)))")
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundStyle(Color.cyan.opacity(0.9))
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, isCompactTile ? 10 : 26)
                        .padding(.vertical, isCompactTile ? 6 : 20)
                        .frame(width: isCompactTile ? sz.width * 0.92 : cardW, alignment: .leading)
                        .background(Color(red: 0.06, green: 0.07, blue: 0.10).opacity(0.80), in: RoundedRectangle(cornerRadius: isCompactTile ? 10 : 26, style: .continuous))
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: isCompactTile ? 10 : 26, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: isCompactTile ? 10 : 26, style: .continuous)
                                .stroke(
                                    LinearGradient(colors: [Color.white.opacity(0.35), accent.opacity(0.35), Color.white.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    lineWidth: 1.2
                                )
                        )
                        .shadow(color: accent.opacity(0.30 + 0.20 * pulse), radius: 26)
                        .shadow(color: Color.black.opacity(0.75), radius: 22, y: 10)
                        .padding(.bottom, isCompactTile ? 6 : max(sz.height * 0.12, 42))
                    }
                    .animation(.spring(response: 0.38, dampingFraction: 0.80), value: index)
                }
            }
        }
    }
}

// MARK: - 3. Apple iMessage Chat Bubbles Theme (Full-Screen Animated Conversation Flow)

struct IMessageLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var recentIndices: [Int] {
        guard index >= 0, !lines.isEmpty else { return [] }
        let safeIdx = min(index, lines.count - 1)
        let start = max(0, safeIdx - 4)
        return Array(start...safeIdx)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size
                let isCompactTile = min(sz.width, sz.height) < 150
                let streamW = isCompactTile ? sz.width * 0.92 : min(sz.width * 0.84, 960)
                let curSize = max(12, min(32, sz.height * 0.042)) * CGFloat(s.scale)
                let pastSize = max(10, min(23, sz.height * 0.029)) * CGFloat(s.scale)

                ZStack {
                    // Ambient soft floating glow orbs across whole canvas
                    Canvas { c, csz in
                        let r1 = max(csz.width, csz.height) * 0.38
                        let x1 = csz.width * (0.30 + 0.10 * sin(t * 0.3))
                        let y1 = csz.height * (0.35 + 0.08 * cos(t * 0.25))
                        c.fill(
                            Path(ellipseIn: CGRect(x: x1 - r1, y: y1 - r1, width: r1 * 2, height: r1 * 2)),
                            with: .radialGradient(Gradient(colors: [Color(red: 0.05, green: 0.48, blue: 1.0).opacity(0.16 + 0.08 * pulse), .clear]), center: CGPoint(x: x1, y: y1), startRadius: 0, endRadius: r1)
                        )
                        let r2 = max(csz.width, csz.height) * 0.35
                        let x2 = csz.width * (0.72 + 0.08 * cos(t * 0.35))
                        let y2 = csz.height * (0.65 + 0.08 * sin(t * 0.28))
                        c.fill(
                            Path(ellipseIn: CGRect(x: x2 - r2, y: y2 - r2, width: r2 * 2, height: r2 * 2)),
                            with: .radialGradient(Gradient(colors: [accent.opacity(0.14 + 0.08 * pulse), .clear]), center: CGPoint(x: x2, y: y2), startRadius: 0, endRadius: r2)
                        )
                    }

                    VStack(spacing: isCompactTile ? 4 : 16) {
                        if !isCompactTile {
                            // Subtle Thread Header
                            Text(NowPlaying.shared.track?.artist ?? "Messages")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.55))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        }

                        ForEach(recentIndices, id: \.self) { i in
                            let isCur = (i == index)
                            let isOutgoing = (i % 2 == 0)
                            let dist = index - i
                            let text = lines[i].text.trimmingCharacters(in: .whitespacesAndNewlines)
                            let driftY = CGFloat(sin(t * 1.1 + Double(i) * 1.3) * (isCompactTile ? 1.0 : 3.5))

                            HStack {
                                if isOutgoing { Spacer(minLength: isCompactTile ? 12 : sz.width * 0.14) }

                                let bubbleGrad = isOutgoing
                                    ? LinearGradient(
                                        colors: [Color(red: 0.10, green: 0.58, blue: 1.0), Color(red: 0.02, green: 0.44, blue: 0.96)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                    : LinearGradient(
                                        colors: [Color(red: 0.20, green: 0.20, blue: 0.23), Color(red: 0.14, green: 0.14, blue: 0.17)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                let bubbleOpacity: Double = isCur ? 1.0 : max(0.24, 0.72 - Double(dist) * 0.16)
                                let bubbleScale: CGFloat = isCur ? 1.0 : max(0.86, 1.0 - CGFloat(dist) * 0.03)
                                let bubbleShadow: Color = isCur ? (isOutgoing ? Color.blue.opacity(0.45) : accent.opacity(0.3)) : Color.black.opacity(0.35)

                                Text(s.upper ? text.uppercased() : text)
                                    .font(.system(size: isCur ? curSize : pastSize, weight: isCur ? .semibold : .regular, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .padding(.horizontal, isCompactTile ? 10 : 22)
                                    .padding(.vertical, isCompactTile ? 5 : 14)
                                    .background(bubbleGrad)
                                    .clipShape(AppleBubbleShape(isOutgoing: isOutgoing))
                                    .opacity(bubbleOpacity)
                                    .scaleEffect(bubbleScale)
                                    .offset(y: driftY)
                                    .shadow(color: bubbleShadow, radius: isCur ? 16 : 6, y: 4)
                                    .overlay(alignment: isOutgoing ? .topLeading : .topTrailing) {
                                        // Animated Tapback badge on current outgoing/beat hit
                                        if isCur && !isCompactTile && lv.transient > 0.38 {
                                            Image(systemName: isOutgoing ? "heart.fill" : "sparkles")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(isOutgoing ? Color.pink : Color.yellow)
                                                .padding(6)
                                                .background(Color(red: 0.16, green: 0.16, blue: 0.20), in: Circle())
                                                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                                .offset(x: isOutgoing ? -10 : 10, y: -10)
                                                .transition(.scale.combined(with: .opacity))
                                        }
                                    }

                                if !isOutgoing { Spacer(minLength: isCompactTile ? 12 : sz.width * 0.14) }
                            }
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.76).combined(with: .opacity).combined(with: .offset(y: 22)),
                                removal: .opacity.combined(with: .offset(y: -18))
                            ))
                        }

                        // Animated Typing Indicator & Delivered status
                        if !isCompactTile {
                            HStack {
                                if index % 2 == 0 {
                                    // Incoming typing indicator
                                    HStack(spacing: 5) {
                                        ForEach(0..<3, id: \.self) { dot in
                                            let wave = 0.45 + 0.55 * sin(t * 5.0 - Double(dot) * 0.9)
                                            Circle()
                                                .fill(Color.white.opacity(0.45 + 0.45 * wave))
                                                .frame(width: 7, height: 7)
                                                .offset(y: CGFloat(-wave * 3.0))
                                        }
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(Color(red: 0.17, green: 0.17, blue: 0.20), in: AppleBubbleShape(isOutgoing: false))
                                }
                                Spacer()
                                if index % 2 == 0 {
                                    Text("Delivered")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Color.white.opacity(0.48))
                                        .padding(.trailing, 14)
                                }
                            }
                        }
                    }
                    .frame(width: streamW)
                }
                .frame(width: sz.width, height: sz.height)
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.76), value: index)
        }
    }
}

struct AppleBubbleShape: Shape {
    let isOutgoing: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = min(18.0, rect.height * 0.42)
        let tailWidth: CGFloat = min(8.0, rect.width * 0.08)

        if isOutgoing {
            let bodyRect = CGRect(x: rect.minX, y: rect.minY, width: max(1, rect.width - tailWidth), height: rect.height)
            path.addRoundedRect(in: bodyRect, cornerSize: CGSize(width: radius, height: radius))

            var tail = Path()
            tail.move(to: CGPoint(x: bodyRect.maxX - 2, y: rect.maxY - min(12, rect.height * 0.4)))
            tail.addCurve(
                to: CGPoint(x: rect.maxX, y: rect.maxY),
                control1: CGPoint(x: bodyRect.maxX + 4, y: rect.maxY - 6),
                control2: CGPoint(x: rect.maxX - 1, y: rect.maxY - 1)
            )
            tail.addCurve(
                to: CGPoint(x: bodyRect.maxX - 10, y: rect.maxY),
                control1: CGPoint(x: rect.maxX - 4, y: rect.maxY),
                control2: CGPoint(x: bodyRect.maxX - 6, y: rect.maxY)
            )
            tail.closeSubpath()
            path.addPath(tail)
        } else {
            let bodyRect = CGRect(x: rect.minX + tailWidth, y: rect.minY, width: max(1, rect.width - tailWidth), height: rect.height)
            path.addRoundedRect(in: bodyRect, cornerSize: CGSize(width: radius, height: radius))

            var tail = Path()
            tail.move(to: CGPoint(x: bodyRect.minX + 2, y: rect.maxY - min(12, rect.height * 0.4)))
            tail.addCurve(
                to: CGPoint(x: rect.minX, y: rect.maxY),
                control1: CGPoint(x: bodyRect.minX - 4, y: rect.maxY - 6),
                control2: CGPoint(x: rect.minX + 1, y: rect.maxY - 1)
            )
            tail.addCurve(
                to: CGPoint(x: bodyRect.minX + 10, y: rect.maxY),
                control1: CGPoint(x: rect.minX + 4, y: rect.maxY),
                control2: CGPoint(x: bodyRect.minX + 6, y: rect.maxY)
            )
            tail.closeSubpath()
            path.addPath(tail)
        }
        return path
    }
}

// MARK: - 4. 360° Radial Audio Corona / Celestial Orb Theme (Full-Screen Responsive)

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

    private var words: [String] {
        let w = curLine.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let spin = t * 22.0
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompactTile = minSide < 150
                let orbDiam = isCompactTile ? minSide * 0.56 : min(sz.width * 0.34, sz.height * 0.56)
                let discDiam = orbDiam * 0.62
                let heroWordFont = max(11, min(52, sz.height * 0.068)) * CGFloat(s.scale)

                ZStack {
                    // 1. Curved Celestial Planet Horizon + Expanding Sonic Shockwave Rings across full canvas
                    Canvas { c, canvasSize in
                        var planetArc = Path()
                        let arcCenter = CGPoint(x: canvasSize.width * 0.75, y: canvasSize.height * 1.35)
                        planetArc.addArc(center: arcCenter, radius: canvasSize.height * 0.95, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                        c.stroke(
                            planetArc,
                            with: .linearGradient(
                                Gradient(colors: [accent.opacity(0.35), s.c(1).opacity(0.22), .clear]),
                                startPoint: CGPoint(x: 0, y: 0),
                                endPoint: CGPoint(x: canvasSize.width, y: canvasSize.height)
                            ),
                            lineWidth: 2.5
                        )

                        // Ambient orbital star dust
                        for i in 0..<28 {
                            let fx = Double((i * 7919) % 1000) / 1000.0
                            let fy = Double((i * 104729) % 997) / 997.0
                            let tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * 2.1 + Double(i)))
                            let r: CGFloat = i % 4 == 0 ? 1.6 : 1.0
                            c.fill(
                                Path(ellipseIn: CGRect(x: fx * canvasSize.width - r, y: fy * canvasSize.height - r, width: r * 2, height: r * 2)),
                                with: .color(Color.white.opacity(tw * 0.45))
                            )
                        }
                    }

                    HStack(alignment: .center, spacing: isCompactTile ? 8 : sz.width * 0.04) {
                        // Left Side: Wrapped Multi-Line Word-by-Word Kinetic Lyrics
                        VStack(alignment: .leading, spacing: isCompactTile ? 2 : 16) {
                            if !prevLine.isEmpty && !isCompactTile {
                                Text(s.upper ? prevLine.uppercased() : prevLine)
                                    .font(.system(size: max(12, heroWordFont * 0.42), weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.30))
                                    .lineLimit(1)
                            }

                            FlowLayout(spacing: isCompactTile ? 4 : 12) {
                                ForEach(0..<words.count, id: \.self) { i in
                                    let isPast = (i < pacing.wordIndex)
                                    let isCur = (i == pacing.wordIndex)
                                    let wordText = s.upper ? words[i].uppercased() : words[i]

                                    Text(wordText)
                                        .font(.system(size: isCur ? heroWordFont : heroWordFont * 0.84, weight: .black, design: .default))
                                        .foregroundStyle(
                                            isCur
                                                ? Color.white
                                                : (isPast ? Color.white.opacity(0.86) : Color.white.opacity(0.24))
                                        )
                                        .shadow(color: Color.black.opacity(0.85), radius: 5, x: 0, y: 2)
                                        .modifier(CoronaWordGlow(isCurrent: isCur, accent: accent, pulse: lv.low))
                                        .scaleEffect(isCur ? 1.06 : 0.98)
                                        .animation(.spring(response: 0.30, dampingFraction: 0.74), value: pacing.wordIndex)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.52, alignment: .leading)

                            if !nextLine.isEmpty && !isCompactTile {
                                Text(s.upper ? nextLine.uppercased() : nextLine)
                                    .font(.system(size: max(12, heroWordFont * 0.42), weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.30))
                                    .lineLimit(1)
                            }
                        }
                        .padding(.leading, isCompactTile ? 8 : sz.width * 0.06)

                        Spacer(minLength: 0)

                        // Right Side: Responsive Scaled 96-Bar 360° Radial Audio Corona
                        ZStack {
                            // Outer Audio Pulse Halo
                            Circle()
                                .stroke(accent.opacity(0.18 + 0.28 * lv.transient), lineWidth: isCompactTile ? 1 : 2.0)
                                .frame(width: orbDiam * (1.12 + 0.14 * CGFloat(lv.low)), height: orbDiam * (1.12 + 0.14 * CGFloat(lv.low)))

                            // 96 Smoothly Interpolated Radial Frequency Bars
                            Canvas { c, canvasSize in
                                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                                let innerR: CGFloat = discDiam * 0.54
                                let maxBarH: CGFloat = orbDiam * 0.24
                                let barCount = 96

                                for i in 0..<barCount {
                                    let angleDeg = Double(i) * (360.0 / Double(barCount)) + (animated ? t * 8.0 : 0)
                                    let angleRad = angleDeg * .pi / 180.0
                                    let sym = abs(sin(Double(i) / Double(barCount) * .pi * 4.0))
                                    let harmonic = 0.5 + 0.5 * sin(t * 4.2 + Double(i) * 0.42)
                                    let band = sym < 0.33 ? lv.low : (sym < 0.66 ? lv.mid : lv.high)
                                    let energy = min(1.0, band * 0.72 + harmonic * 0.32)

                                    let barHeight = max(2.0, maxBarH * CGFloat(0.18 + 0.82 * pow(energy, 1.15)))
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
                                        lineWidth: isCompactTile ? 1.2 : 2.4
                                    )
                                }
                            }
                            .frame(width: orbDiam * 1.15, height: orbDiam * 1.15)

                            // Central Album Artwork Disc
                            ZStack {
                                if let art = NowPlaying.shared.artwork, NowPlaying.shared.artworkTrack == NowPlaying.shared.track {
                                    Image(nsImage: art)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: discDiam, height: discDiam)
                                        .clipShape(Circle())
                                        .rotationEffect(.degrees(animated && NowPlaying.shared.isPlaying ? spin.truncatingRemainder(dividingBy: 360) : 0))
                                } else {
                                    Circle()
                                        .fill(
                                            RadialGradient(
                                                colors: [accent.opacity(0.88), s.c(1).opacity(0.85), Color.black],
                                                center: .center,
                                                startRadius: 0,
                                                endRadius: discDiam * 0.5
                                            )
                                        )
                                        .frame(width: discDiam, height: discDiam)
                                }
                            }
                            .scaleEffect(1.0 + 0.045 * lv.low)
                            .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: isCompactTile ? 1.0 : 1.8))
                            .shadow(color: accent.opacity(0.80), radius: isCompactTile ? 6 : 26)
                        }
                        .padding(.trailing, isCompactTile ? 8 : sz.width * 0.06)
                    }
                    .frame(width: sz.width, height: sz.height)
                }
            }
        }
    }
}

private struct CoronaWordGlow: ViewModifier {
    let isCurrent: Bool
    let accent: Color
    let pulse: Double

    func body(content: Content) -> some View {
        if isCurrent {
            content
                .shadow(color: Color.white.opacity(0.95), radius: 4)
                .shadow(color: accent.opacity(0.95), radius: 16 * (1.0 + 0.25 * pulse))
                .shadow(color: accent.opacity(0.70), radius: 36 * (1.0 + 0.35 * pulse))
        } else {
            content
        }
    }
}

// MARK: - 5. Full-Screen Kinetic Poster Grid (Edge-to-Edge Animated Swiss Poster)

struct KineticPosterGridView: View {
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

    private var words: [String] {
        let w = curLine.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompactTile = minSide < 150
                let heroSize = max(14, min(78, minSide * 0.11)) * CGFloat(s.scale)

                ZStack {
                    // 1. Animated Full-Screen Architectural Swiss Grid Lines + Diagonal Accent Sweep
                    Canvas { c, csz in
                        let colW = csz.width / 4
                        for col in 1..<4 {
                            var line = Path()
                            line.move(to: CGPoint(x: colW * CGFloat(col), y: 0))
                            line.addLine(to: CGPoint(x: colW * CGFloat(col), y: csz.height))
                            c.stroke(line, with: .color(Color.white.opacity(0.05)), lineWidth: 1)
                        }
                        let barH = max(3, csz.height * 0.006)
                        let slideX = CGFloat((t * 0.18).truncatingRemainder(dividingBy: 1.0)) * csz.width
                        c.fill(
                            Path(CGRect(x: slideX - csz.width * 0.35, y: csz.height * 0.5, width: csz.width * 0.35, height: barH)),
                            with: .linearGradient(Gradient(colors: [.clear, accent.opacity(0.35 + 0.3 * pulse), .clear]), startPoint: .zero, endPoint: CGPoint(x: csz.width, y: 0))
                        )
                    }

                    // 2. Giant Drifting Background Artist Watermark
                    Text(NowPlaying.shared.track?.artist.uppercased() ?? "VERSE")
                        .font(.system(size: max(28, minSide * 0.34), weight: .black, design: .default))
                        .foregroundStyle(Color.white.opacity(0.045))
                        .lineLimit(1)
                        .rotationEffect(.degrees(-8))
                        .offset(x: CGFloat(sin(t * 0.25) * sz.width * 0.06), y: CGFloat(cos(t * 0.2) * sz.height * 0.04))

                    // 3. Full-Screen Edge-to-Edge Kinetic Poster Composition
                    VStack(alignment: .leading, spacing: 0) {
                        if !isCompactTile {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("NOW PLAYING // LIVE POSTER")
                                        .font(.system(size: 10, weight: .black, design: .monospaced))
                                        .foregroundStyle(accent)
                                    Text(NowPlaying.shared.track?.title ?? "Verse Audio")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.88))
                                }

                                Spacer()

                                HStack(alignment: .bottom, spacing: 3.5) {
                                    ForEach(0..<14, id: \.self) { bar in
                                        let band = bar < 5 ? lv.low : (bar < 10 ? lv.mid : lv.high)
                                        let energy = min(1.0, band * 0.7 + 0.3 * (0.5 + 0.5 * sin(t * 5.0 + Double(bar))))
                                        RoundedRectangle(cornerRadius: 1.5)
                                            .fill(accent)
                                            .frame(width: 4, height: CGFloat(6.0 + 26.0 * energy))
                                    }
                                }
                            }
                            .padding(.horizontal, sz.width * 0.05)
                            .padding(.top, max(36, sz.height * 0.08))
                        }

                        Spacer(minLength: 4)

                        VStack(alignment: .leading, spacing: isCompactTile ? 3 : 20) {
                            if !prevLine.isEmpty && !isCompactTile {
                                Text(s.upper ? prevLine.uppercased() : prevLine)
                                    .font(.system(size: max(14, heroSize * 0.44), weight: .bold, design: .default))
                                    .foregroundStyle(Color.white.opacity(0.32))
                                    .lineLimit(1)
                                    .offset(x: CGFloat(12 + sin(t * 0.9) * 8))
                            }

                            // Word-by-word kinetic poster spotlight
                            FlowLayout(spacing: isCompactTile ? 4 : 14) {
                                ForEach(0..<words.count, id: \.self) { i in
                                    let isCur = (i == pacing.wordIndex)
                                    let isPast = (i < pacing.wordIndex)
                                    Text(s.upper ? words[i].uppercased() : words[i])
                                        .font(.system(size: heroSize, weight: .black, design: .default))
                                        .foregroundStyle(isCur ? accent : (isPast ? Color.white : Color.white.opacity(0.30)))
                                        .shadow(color: isCur ? accent.opacity(0.85) : Color.black.opacity(0.85), radius: isCur ? 22 : 6)
                                        .scaleEffect(isCur ? 1.06 : 1.0)
                                        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pacing.wordIndex)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.90, alignment: .leading)
                            .id(index)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.94).combined(with: .opacity).combined(with: .offset(y: 16)),
                                removal: .opacity.combined(with: .offset(y: -16))
                            ))

                            if !nextLine.isEmpty && !isCompactTile {
                                Text(s.upper ? nextLine.uppercased() : nextLine)
                                    .font(.system(size: max(14, heroSize * 0.46), weight: .bold, design: .default))
                                    .foregroundStyle(Color.white.opacity(0.42))
                                    .lineLimit(1)
                                    .offset(x: CGFloat(24 - sin(t * 0.9) * 8))
                            }
                        }
                        .padding(.horizontal, isCompactTile ? 8 : sz.width * 0.05)

                        Spacer(minLength: 4)

                        if !isCompactTile {
                            // Continuous Scrolling Bottom Kinetic Marquee
                            let marqueeText = "\(NowPlaying.shared.track?.title.uppercased() ?? "VERSE")  //  \(NowPlaying.shared.track?.artist.uppercased() ?? "MUSIC")  //  LINE \(max(index + 1, 1)) OF \(max(1, lines.count))  //  "
                            HStack {
                                Text(marqueeText + marqueeText + marqueeText)
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .tracking(3)
                                    .foregroundStyle(Color.white.opacity(0.42))
                                    .lineLimit(1)
                                    .offset(x: -CGFloat((t * 48.0).truncatingRemainder(dividingBy: 360)))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .clipped()
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.05))
                            .overlay(Rectangle().fill(accent.opacity(0.45)).frame(height: 1), alignment: .top)
                            .padding(.bottom, max(24, sz.height * 0.05))
                        }
                    }
                    .frame(width: sz.width, height: sz.height)
                }
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: index)
        }
    }
}

// MARK: - 6. Zero-Gravity Word Physics Theme (Collision-Free Full-Screen Floating Field)

struct ZeroGravityWordsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var words: [String] {
        guard index >= 0, index < lines.count else { return ["♪"] }
        let text = lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
        let w = text.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    private func computeFloatingPositions(sz: CGSize, t: Double, activeIdx: Int) -> [CGPoint] {
        let count = words.count
        guard count > 0 else { return [] }
        let minX = sz.width * 0.14
        let maxX = sz.width * 0.86
        let minY = sz.height * 0.18
        let maxY = sz.height * 0.82

        var pts: [CGPoint] = []
        for i in 0..<count {
            let angle = (Double(i) / Double(max(1, count))) * .pi * 2.0 + Double(index % 5) * 0.8
            let radiusFrac = count == 1 ? 0.0 : (0.55 + 0.30 * sin(Double(i) * 1.9))
            let orbitDriftX = sin(t * 0.45 + Double(i) * 1.7) * Double(sz.width) * 0.055
            let orbitDriftY = cos(t * 0.38 + Double(i) * 2.1) * Double(sz.height) * 0.055

            let rawX = sz.width * 0.5 + CGFloat(cos(angle) * radiusFrac) * (maxX - minX) * 0.46 + CGFloat(orbitDriftX)
            let rawY = sz.height * 0.5 + CGFloat(sin(angle) * radiusFrac) * (maxY - minY) * 0.46 + CGFloat(orbitDriftY)

            // Active word magnetizes smoothly toward visual foreground without forcing overlaps
            let tx = (i == activeIdx) ? (sz.width * 0.5 + CGFloat(sin(t * 0.6) * 22)) : min(maxX, max(minX, rawX))
            let ty = (i == activeIdx) ? (sz.height * 0.5 + CGFloat(cos(t * 0.5) * 16)) : min(maxY, max(minY, rawY))
            pts.append(CGPoint(x: tx, y: ty))
        }

        // Spatial repulsion pass so capsules never stack on top of each other
        let minSep = max(36.0, min(sz.width, sz.height) * 0.22)
        for _ in 0..<6 {
            for a in 0..<pts.count {
                if a == activeIdx { continue }
                var fx: CGFloat = 0, fy: CGFloat = 0
                for b in 0..<pts.count where a != b {
                    let dx = pts[a].x - pts[b].x
                    let dy = pts[a].y - pts[b].y
                    let dist = max(1, sqrt(dx * dx + dy * dy))
                    let reqSep = (b == activeIdx) ? minSep * 1.25 : minSep
                    if dist < reqSep {
                        let push = (reqSep - dist) / dist * 0.55
                        fx += dx * push
                        fy += dy * push
                    }
                }
                pts[a].x = min(maxX, max(minX, pts[a].x + fx))
                pts[a].y = min(maxY, max(minY, pts[a].y + fy))
            }
        }
        return pts
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompactTile = minSide < 150
                let activeFont = max(12, min(68, minSide * 0.095)) * CGFloat(s.scale)
                let floatFont = max(9, min(32, minSide * 0.044)) * CGFloat(s.scale)
                let positions = computeFloatingPositions(sz: sz, t: t, activeIdx: pacing.wordIndex)

                ZStack {
                    // Subtle Gravitational Filaments between drifting bubbles
                    Canvas { c, _ in
                        guard positions.count > 1 else { return }
                        for i in 0..<(positions.count - 1) {
                            var link = Path()
                            link.move(to: positions[i])
                            link.addLine(to: positions[i + 1])
                            let isHot = (i == pacing.wordIndex || i + 1 == pacing.wordIndex)
                            c.stroke(link, with: .color(isHot ? accent.opacity(0.45) : Color.white.opacity(0.10)), lineWidth: isHot ? 1.5 : 0.8)
                        }
                    }

                    ForEach(0..<words.count, id: \.self) { i in
                        let isCur = (i == pacing.wordIndex)
                        let pt = i < positions.count ? positions[i] : CGPoint(x: sz.width / 2, y: sz.height / 2)
                        let tilt = sin(t * 0.8 + Double(i) * 1.4) * (isCur ? 2.5 : 5.5)

                        let fgCol: Color = isCur ? Color.white : Color.white.opacity(i < pacing.wordIndex ? 0.78 : 0.45)
                        let hPad: CGFloat = isCompactTile ? (isCur ? 8 : 5) : (isCur ? 28 : 16)
                        let vPad: CGFloat = isCompactTile ? (isCur ? 4 : 2) : (isCur ? 14 : 9)
                        let bgCol: Color = isCur ? accent.opacity(0.42 + 0.25 * Double(pulse)) : Color.white.opacity(0.08)
                        let strokeCol: Color = isCur ? Color.white.opacity(0.88) : Color.white.opacity(0.18)
                        let glowCol: Color = isCur ? accent.opacity(0.90) : .clear
                        let wordScale: CGFloat = isCur ? 1.08 : 0.95

                        Text(s.upper ? words[i].uppercased() : words[i])
                            .font(.system(size: isCur ? activeFont : floatFont, weight: isCur ? .black : .bold, design: .rounded))
                            .foregroundStyle(fgCol)
                            .padding(.horizontal, hPad)
                            .padding(.vertical, vPad)
                            .background(bgCol, in: Capsule())
                            .overlay(Capsule().stroke(strokeCol, lineWidth: isCur ? 1.8 : 0.9))
                            .shadow(color: glowCol, radius: isCompactTile ? 6 : 26)
                            .shadow(color: Color.black.opacity(0.55), radius: 10, y: 4)
                            .rotationEffect(.degrees(tilt))
                            .scaleEffect(wordScale)
                            .position(pt)
                            .zIndex(isCur ? 30 : Double(i))
                            .animation(.spring(response: 0.45, dampingFraction: 0.74), value: pacing.wordIndex)
                    }
                }
            }
        }
    }
}

// MARK: - 7. Hyperdrive 3D Warp Tunnel Theme (Sci-Fi Perspective Warp Corridor)

struct HyperdriveTunnelView: View {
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

    private var nextLine: String {
        guard index + 1 < lines.count else { return "" }
        return lines[index + 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var lineProgress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let curTime = lines[index].time
        let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + 3.5)
        let dur = max(0.8, nextTime - curTime)
        return min(1.0, max(0.0, (pos - curTime) / dur))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let heroFont = max(14, min(70, minSide * 0.095)) * CGFloat(s.scale)

                ZStack {
                    // 1. 3D Tunnel Warp Rings + 72 Radiating Chromatic Star Streaks
                    Canvas { c, canvasSize in
                        let cnt = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                        let maxDim = hypot(canvasSize.width, canvasSize.height) * 0.56

                        // Zooming Octagonal Warp Tunnel Gates
                        let gateCount = 9
                        for g in 0..<gateCount {
                            let phase = (t * 0.55 + Double(g) / Double(gateCount)).truncatingRemainder(dividingBy: 1.0)
                            let depth = pow(phase, 2.2)
                            let rx = max(12, canvasSize.width * 0.58 * CGFloat(depth))
                            let ry = max(8, canvasSize.height * 0.58 * CGFloat(depth))
                            let alpha = min(1.0, phase * 1.4) * (1.0 - phase * 0.25) * (0.28 + 0.35 * pulse)
                            var gate = Path()
                            gate.addRoundedRect(
                                in: CGRect(x: cnt.x - rx, y: cnt.y - ry, width: rx * 2, height: ry * 2),
                                cornerSize: CGSize(width: rx * 0.25, height: ry * 0.25)
                            )
                            c.stroke(gate, with: .color((g % 2 == 0 ? accent : Color.cyan).opacity(alpha)), lineWidth: CGFloat(0.8 + 2.2 * depth))
                        }

                        // 72 Radiating Warp Streaks
                        let streakCount = 72
                        for i in 0..<streakCount {
                            let angle = Double(i) * (360.0 / Double(streakCount)) * .pi / 180.0
                            let speed = 0.55 + Double(i % 6) * 0.16
                            let phase = (t * speed + Double(i) * 0.13).truncatingRemainder(dividingBy: 1.0)

                            let r0 = CGFloat(pow(phase, 1.8)) * (maxDim * 0.45)
                            let r1 = CGFloat(pow(min(1.0, phase + 0.18), 1.8)) * maxDim

                            let p0 = CGPoint(x: cnt.x + CGFloat(cos(angle)) * r0, y: cnt.y + CGFloat(sin(angle)) * r0)
                            let p1 = CGPoint(x: cnt.x + CGFloat(cos(angle)) * r1, y: cnt.y + CGFloat(sin(angle)) * r1)

                            var line = Path()
                            line.move(to: p0)
                            line.addLine(to: p1)

                            let col = i % 3 == 0 ? Color.white : (i % 2 == 0 ? accent : s.c(1))
                            c.stroke(
                                line,
                                with: .color(col.opacity(phase * (0.35 + 0.45 * pulse))),
                                lineWidth: CGFloat(0.7 + 2.4 * phase)
                            )
                        }
                    }

                    // 2. Next Lyric glimmering inside vanishing point
                    if !nextLine.isEmpty && minSide >= 150 {
                        Text(s.upper ? nextLine.uppercased() : nextLine)
                            .font(.system(size: max(12, heroFont * 0.36), weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.28 + 0.15 * lineProgress))
                            .lineLimit(1)
                            .scaleEffect(0.68 + 0.18 * lineProgress)
                            .position(x: center.x, y: center.y - heroFont * 1.15)
                    }

                    // 3. Active Hero Lyric zooming smoothly from readable depth forward
                    let zoomScale = CGFloat(0.82 + 0.24 * min(1.0, lineProgress * 1.25))
                    let textAlpha = min(1.0, 0.45 + lineProgress * 3.5)

                    Text(s.upper ? curLine.uppercased() : curLine)
                        .foregroundStyle(Color.white)
                        .font(.system(size: heroFont, weight: .black, design: .default))
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.35)
                        .frame(maxWidth: sz.width * 0.86)
                        .shadow(color: Color.black.opacity(0.95), radius: 8, x: 0, y: 3)
                        .shadow(color: accent.opacity(0.95), radius: 26 * (1.0 + 0.25 * pulse))
                        .shadow(color: accent.opacity(0.60), radius: 55 * (1.0 + 0.35 * pulse))
                        .scaleEffect(zoomScale)
                        .opacity(textAlpha)
                        .rotation3DEffect(.degrees(Double(1.0 - min(1.0, lineProgress * 2.0)) * 10.0), axis: (x: 1, y: 0, z: 0))
                        .position(center)
                        .id(index)
                        .transition(.scale(scale: 0.45).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.76), value: index)
        }
    }
}


// MARK: - Shared Chisel-Tip Highlighter Wipe Helper

/// Paints a smooth left-to-right marker highlight behind a single word based on vocal progress.
private struct HighlighterWipeWord: View {
    let text: String
    let fillFraction: Double
    let isCompact: Bool
    let font: Font
    let activeColor: Color
    let dimColor: Color
    let markerColor: Color
    var glowRadius: CGFloat = 8
    var underlineColor: Color? = nil

    var body: some View {
        let clamped = min(1.0, max(0.0, fillFraction))
        let isHighlighted = clamped > 0.01

        Text(text)
            .font(font)
            .foregroundStyle(isHighlighted ? activeColor : dimColor)
            .padding(.horizontal, isCompact ? 2 : 5)
            .padding(.vertical, isCompact ? 0.5 : 2)
            .background {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(markerColor.opacity(isHighlighted ? 0.94 : 0.0))
                            .frame(width: geo.size.width * CGFloat(clamped))
                            .shadow(color: markerColor.opacity(isHighlighted ? 0.65 : 0.0), radius: isCompact ? 2 : glowRadius)

                        if let underlineColor, clamped > 0.05 && clamped < 0.99 && !isCompact {
                            Rectangle()
                                .fill(underlineColor)
                                .frame(width: geo.size.width * CGFloat(clamped), height: 2)
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                    }
                }
            }
    }
}

// MARK: - 8. Daily Newspaper Broadsheet Theme

/// Heirloom broadsheet front-page lyric display featuring warm archival grain, multi-column dispatch
/// context with drop-cap, halftone album press plate, scrolling black-ink breaking wire, and chisel highlighter.
struct NewspaperLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var isLockOverlay: Bool = false

    private func lineText(_ i: Int) -> String {
        guard i >= 0, i < lines.count else { return "" }
        return lines[i].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lineText(index)
    }

    private var dateBadge: String {
        let fmt = DateFormatter()
        fmt.dateFormat = "EEEE, MMM d, yyyy"
        return fmt.string(from: Date()).uppercased()
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let words = curLine.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)
            let np = NowPlaying.shared

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompact = minSide < 160
                let ink = Color(red: 0.09, green: 0.08, blue: 0.07)
                let mutedInk = Color(red: 0.25, green: 0.23, blue: 0.20)
                let paperBg = Color(red: 0.948, green: 0.924, blue: 0.875)
                let highlightGold = Color(red: 0.99, green: 0.86, blue: 0.28)
                let pressCrimson = Color(red: 0.72, green: 0.12, blue: 0.10)
                let headSize = max(12, min(56, minSide * 0.080)) * CGFloat(s.scale)
                let bodySize = max(9, min(15, sz.height * 0.020))

                ZStack {
                    if !isLockOverlay {
                        ZStack {
                            paperBg
                            RadialGradient(
                                colors: [.clear, Color(red: 0.80, green: 0.74, blue: 0.63).opacity(0.50)],
                                center: .center,
                                startRadius: minSide * 0.22,
                                endRadius: max(sz.width, sz.height) * 0.78
                            )
                            Canvas { c, csz in
                                // Press stipple grain & broadsheet center fold crease
                                let step: CGFloat = isCompact ? 16 : 22
                                var gy: CGFloat = 5
                                while gy < csz.height {
                                    var gx: CGFloat = 5
                                    while gx < csz.width {
                                        let h = Int(gx * 37 + gy * 91) % 6
                                        if h == 0 {
                                            c.fill(Path(ellipseIn: CGRect(x: gx, y: gy, width: 1.3, height: 1.3)),
                                                   with: .color(ink.opacity(0.085)))
                                        }
                                        gx += step
                                    }
                                    gy += step
                                }
                                var fold = Path()
                                fold.move(to: CGPoint(x: 0, y: csz.height * 0.50))
                                fold.addLine(to: CGPoint(x: csz.width, y: csz.height * 0.50))
                                c.stroke(fold, with: .color(ink.opacity(0.06)), lineWidth: 1.4)
                            }
                        }
                    }

                    VStack(spacing: isCompact ? 4 : max(8, sz.height * 0.016)) {
                        // Broadsheet Masthead
                        VStack(spacing: isCompact ? 2 : 5) {
                            if !isCompact {
                                HStack {
                                    Text("VOL. CCLIII • NO. \(max(1, index + 1))")
                                    Spacer()
                                    Text(dateBadge)
                                    Spacer()
                                    Text("\((np.track?.source ?? "MUSIC").uppercased()) PRESS WIRE • \(fmtTime(pos))")
                                }
                                .font(.system(size: max(9, sz.height * 0.013), weight: .bold, design: .serif))
                                .tracking(1.4)
                                .foregroundStyle(mutedInk)
                            }

                            HStack(alignment: .center) {
                                if !isCompact && sz.width > 560 {
                                    Text("FINAL\nEDITION")
                                        .font(.system(size: 8, weight: .black, design: .monospaced))
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .overlay(Rectangle().stroke(ink, lineWidth: 1))
                                        .foregroundStyle(ink)
                                }

                                Spacer(minLength: 0)

                                Text("THE DAILY VERSE")
                                    .font(.system(size: isCompact ? 13 : min(46, sz.height * 0.056), weight: .black, design: .serif))
                                    .tracking(isCompact ? 1 : 4.5)
                                    .foregroundStyle(ink)
                                    .lineLimit(1)

                                Spacer(minLength: 0)

                                if !isCompact && sz.width > 560 {
                                    Text("EXTRA\nLYRICS")
                                        .font(.system(size: 8, weight: .black, design: .monospaced))
                                        .multilineTextAlignment(.center)
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(pressCrimson)
                                }
                            }

                            if !isCompact {
                                HStack {
                                    Text(np.track?.title ?? "Evening Gazette")
                                        .font(.system(size: max(10, sz.height * 0.016), weight: .semibold, design: .serif))
                                    Spacer()
                                    Text(np.track?.artist ?? "Live Editorial Desk")
                                        .font(.system(size: max(10, sz.height * 0.016), weight: .regular, design: .serif).italic())
                                }
                                .foregroundStyle(mutedInk)
                            }

                            Rectangle().fill(ink).frame(height: isCompact ? 1.5 : 2.5)
                            if !isCompact {
                                Rectangle().fill(ink.opacity(0.65)).frame(height: 0.8)
                            }
                        }
                        .padding(.top, isLockOverlay ? sz.height * 0.14 : (isCompact ? 6 : sz.height * 0.028))

                        Spacer(minLength: 0)

                        // Three-Column Broadsheet Spread
                        HStack(alignment: .top, spacing: isCompact ? 0 : sz.width * 0.025) {
                            if !isCompact && sz.width > 560 {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("EARLIER DISPATCH")
                                        .font(.system(size: 10, weight: .black, design: .serif))
                                        .tracking(1.4)
                                        .foregroundStyle(ink)
                                    Rectangle().fill(ink.opacity(0.35)).frame(height: 0.8)

                                    let prevStr = lineText(index - 1)
                                    if let first = prevStr.first {
                                        HStack(alignment: .top, spacing: 5) {
                                            Text(String(first).uppercased())
                                                .font(.system(size: bodySize * 2.1, weight: .black, design: .serif))
                                                .foregroundStyle(ink)
                                                .lineLimit(1)
                                            Text(String(prevStr.dropFirst()))
                                                .font(.system(size: bodySize, weight: .regular, design: .serif))
                                                .foregroundStyle(mutedInk.opacity(0.92))
                                                .lineSpacing(3)
                                        }
                                    }

                                    let prevLo = min(lines.count, max(0, index - 3))
                                    let prevHi = min(lines.count, max(prevLo, index - 1))
                                    ForEach(Array(prevLo..<prevHi).reversed(), id: \.self) { pi in
                                        Text(lineText(pi))
                                            .font(.system(size: bodySize * 0.94, weight: .regular, design: .serif))
                                            .foregroundStyle(mutedInk.opacity(0.62))
                                            .lineSpacing(3)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .frame(width: sz.width * 0.21, alignment: .leading)
                                Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9)
                            }

                            // Center Headline Story with Chisel-Tip Sweeping Highlighter
                            VStack(alignment: .leading, spacing: isCompact ? 4 : 14) {
                                if !isCompact {
                                    HStack(spacing: 6) {
                                        Text("SPECIAL REPORT")
                                            .font(.system(size: 9, weight: .black, design: .monospaced))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 5).padding(.vertical, 2)
                                            .background(pressCrimson)
                                        Text("FEATURED STANZA • LINE \(max(1, index + 1))")
                                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                            .tracking(1.3)
                                            .foregroundStyle(pressCrimson)
                                    }
                                }

                                FlowLayout(spacing: isCompact ? 3 : 8) {
                                    ForEach(0..<words.count, id: \.self) { wi in
                                        let fillFrac: Double = wi < pacing.wordIndex ? 1.0 : (wi == pacing.wordIndex ? max(0.18, pacing.wordFraction) : 0.0)
                                        let displayWord = s.upper ? words[wi].uppercased() : words[wi]

                                        HighlighterWipeWord(
                                            text: displayWord,
                                            fillFraction: fillFrac,
                                            isCompact: isCompact,
                                            font: .system(size: headSize, weight: .bold, design: .serif),
                                            activeColor: ink,
                                            dimColor: ink.opacity(0.75),
                                            markerColor: highlightGold,
                                            glowRadius: 4,
                                            underlineColor: ink
                                        )
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(index)
                                .transition(.opacity)

                                if !isCompact && !lineText(index + 1).isEmpty {
                                    Rectangle().fill(ink.opacity(0.22)).frame(height: 0.8)
                                    Text("NEXT IN COLUMN: " + lineText(index + 1))
                                        .font(.system(size: max(12, sz.height * 0.023), weight: .medium, design: .serif).italic())
                                        .foregroundStyle(mutedInk.opacity(0.85))
                                        .lineLimit(2)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            if !isCompact && sz.width > 640 {
                                Rectangle().fill(ink.opacity(0.28)).frame(width: 0.9)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("PRESS PHOTOGRAPH")
                                        .font(.system(size: 10, weight: .black, design: .serif))
                                        .tracking(1.4)
                                        .foregroundStyle(ink)

                                    let plateSize = min(132, sz.width * 0.14)
                                    ZStack {
                                        if let art = np.artwork {
                                            Image(nsImage: art)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(width: plateSize, height: plateSize * 0.82)
                                                .saturation(0.22)
                                                .contrast(1.22)
                                                .clipped()
                                        } else {
                                            Rectangle()
                                                .fill(ink.opacity(0.12))
                                                .frame(width: plateSize, height: plateSize * 0.82)
                                                .overlay(Image(systemName: "newspaper.fill").foregroundStyle(mutedInk))
                                        }
                                    }
                                    .padding(4)
                                    .background(Color.white.opacity(0.70))
                                    .overlay(Rectangle().stroke(ink.opacity(0.65), lineWidth: 1))

                                    if let album = np.track?.album, !album.isEmpty {
                                        Text("Fig 1. \(album)")
                                            .font(.system(size: 9, weight: .medium, design: .serif).italic())
                                            .foregroundStyle(mutedInk)
                                            .lineLimit(2)
                                    }

                                    // Mini Circulation Acoustic Sparkline
                                    HStack(alignment: .bottom, spacing: 2) {
                                        ForEach(0..<14, id: \.self) { b in
                                            let energy = b < 5 ? lv.low : (b < 10 ? lv.mid : lv.high)
                                            Rectangle().fill(ink.opacity(0.55))
                                                .frame(maxWidth: .infinity)
                                                .frame(height: max(2, CGFloat(energy * 14 + abs(sin(t * 4 + Double(b))) * 6)))
                                        }
                                    }
                                    .frame(height: 18, alignment: .bottom)

                                    Rectangle().fill(ink.opacity(0.22)).frame(height: 0.8)
                                    let nextLo = min(lines.count, max(0, index + 2))
                                    let nextHi = min(lines.count, max(nextLo, index + 4))
                                    ForEach(Array(nextLo..<nextHi), id: \.self) { ni in
                                        Text(lineText(ni))
                                            .font(.system(size: bodySize * 0.90, weight: .regular, design: .serif))
                                            .foregroundStyle(mutedInk.opacity(0.70))
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .frame(width: sz.width * 0.21, alignment: .leading)
                            }
                        }
                        .frame(maxWidth: .infinity)

                        Spacer(minLength: 0)

                        // Bottom Inverted Breaking News Wire Strip
                        if !isCompact {
                            let wireItem = "  ••  BREAKING VERSE: \(np.track?.title.uppercased() ?? "THE DAILY VERSE") — \(np.track?.artist.uppercased() ?? "LIVE")  ••  \(curLine.uppercased())  "
                            let offset = CGFloat((t * 52).truncatingRemainder(dividingBy: max(220, Double(sz.width))))
                            HStack(spacing: 0) {
                                Text("WIRE")
                                    .font(.system(size: 9, weight: .black, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(pressCrimson)

                                ZStack(alignment: .leading) {
                                    Text(wireItem + wireItem + wireItem)
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(paperBg)
                                        .fixedSize()
                                        .offset(x: -offset)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 4)
                                .background(ink)
                                .clipped()
                            }
                            .padding(.bottom, isLockOverlay ? sz.height * 0.14 : sz.height * 0.022)
                        }
                    }
                    .padding(.horizontal, isCompact ? 8 : sz.width * 0.05)
                    .padding(isLockOverlay ? 24 : 0)
                    .background {
                        if isLockOverlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(paperBg.opacity(0.94))
                                .padding(.horizontal, sz.width * 0.04)
                                .padding(.vertical, sz.height * 0.16)
                                .shadow(color: .black.opacity(0.35), radius: 24)
                        }
                    }
                }
                .frame(width: sz.width, height: sz.height)
                .clipped()
            }
            .animation(.easeInOut(duration: 0.28), value: index)
        }
    }
}

// MARK: - 9. Book Page Highlighter Theme (Reel 6.5s - 8.5s)

/// Full-bleed macro literary book page with realistic hardcover spine shadow, periwinkle paper focus lighting,
/// optical depth blur on surrounding prose, page folio, and sweeping neon-yellow highlighter brush.
struct BookHighlightLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var isLockOverlay: Bool = false

    private func lineText(_ i: Int) -> String {
        guard i >= 0, i < lines.count else { return "" }
        return lines[i].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lineText(index)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let words = curLine.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            let beforeProse: String = {
                let fillers = [
                    "nearly level with the long bank of clouds turning silver along the horizon,",
                    "stopping now and then to compare every step with the hush along the wet pavement beneath the trees."
                ]
                let prevParts = (max(0, index - 3)..<max(0, index)).map { lineText($0) }.filter { !$0.isEmpty }
                let joined = prevParts.joined(separator: " ")
                return fillers.joined(separator: " ") + (joined.isEmpty ? "" : " " + joined)
            }()

            let afterProse: String = {
                let fillers = [
                    "in the rain that had begun again across the quiet avenue.",
                    "There were several footsteps echoing softly like a chair drawn across old stones, able to see where every quiet shadow had been waiting."
                ]
                let nextLo = min(lines.count, max(0, index + 1))
                let nextHi = min(lines.count, max(nextLo, index + 4))
                let nextParts = (nextLo..<nextHi).map { lineText($0) }.filter { !$0.isEmpty }
                let joined = nextParts.joined(separator: " ")
                return (joined.isEmpty ? "" : joined + " ") + fillers.joined(separator: " ")
            }()

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompact = minSide < 160
                let bookBlue = Color(red: 0.785, green: 0.865, blue: 0.995)
                let inkSerif = Color(red: 0.05, green: 0.08, blue: 0.16)
                let cobaltSans = Color(red: 0.0, green: 0.12, blue: 0.94)
                let highlighterYellow = Color(red: 1.0, green: 0.94, blue: 0.08)

                let proseSize = max(10, min(32, sz.height * 0.044)) * CGFloat(s.scale)
                let activeSize = max(11, min(35, sz.height * 0.048)) * CGFloat(s.scale)

                ZStack {
                    if !isLockOverlay {
                        ZStack {
                            bookBlue
                            RadialGradient(
                                colors: [Color(red: 0.92, green: 0.96, blue: 1.0).opacity(0.70), Color(red: 0.64, green: 0.76, blue: 0.96).opacity(0.55)],
                                center: UnitPoint(x: 0.52 + 0.06 * sin(t * 0.32), y: 0.50 + 0.04 * cos(t * 0.26)),
                                startRadius: 20,
                                endRadius: max(sz.width, sz.height) * 0.75
                            )
                            // Realistic Left Book Spine Gutter Crease
                            if !isCompact {
                                HStack {
                                    LinearGradient(
                                        colors: [inkSerif.opacity(0.16), inkSerif.opacity(0.04), .clear],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                    .frame(width: sz.width * 0.05)
                                    Spacer()
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: isCompact ? 4 : max(10, sz.height * 0.02)) {
                        if !isCompact {
                            Text(beforeProse)
                                .font(.system(size: proseSize, weight: .regular, design: .serif))
                                .foregroundStyle(inkSerif.opacity(0.76))
                                .lineSpacing(sz.height * 0.012)
                                .blur(radius: 0.8)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        // Sweeping Yellow Chisel Highlighter over Cobalt Sans Phrase
                        FlowLayout(spacing: isCompact ? 3 : 8) {
                            ForEach(0..<words.count, id: \.self) { wi in
                                let fillFrac: Double = wi < pacing.wordIndex ? 1.0 : (wi == pacing.wordIndex ? max(0.15, pacing.wordFraction) : 0.0)
                                let wordStr = s.upper ? words[wi].uppercased() : words[wi]

                                HighlighterWipeWord(
                                    text: wordStr,
                                    fillFraction: fillFrac,
                                    isCompact: isCompact,
                                    font: .system(size: activeSize, weight: .bold, design: .default),
                                    activeColor: cobaltSans,
                                    dimColor: inkSerif.opacity(0.84),
                                    markerColor: highlighterYellow,
                                    glowRadius: 9
                                )
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .id(index)

                        if !isCompact {
                            Text(afterProse)
                                .font(.system(size: proseSize, weight: .regular, design: .serif))
                                .foregroundStyle(inkSerif.opacity(0.76))
                                .lineSpacing(sz.height * 0.012)
                                .blur(radius: 0.8)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, isCompact ? 8 : sz.width * 0.065)
                    .padding(.vertical, isLockOverlay ? sz.height * 0.18 : 0)
                    .frame(width: sz.width, height: sz.height, alignment: .center)
                    .background {
                        if isLockOverlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(bookBlue.opacity(0.94))
                                .padding(.horizontal, sz.width * 0.04)
                                .padding(.vertical, sz.height * 0.18)
                                .shadow(color: .black.opacity(0.35), radius: 24)
                        }
                    }

                    if !isCompact && !isLockOverlay {
                        VStack {
                            Spacer()
                            HStack {
                                Text(NowPlaying.shared.track?.title ?? "")
                                    .font(.system(size: 10, weight: .medium, design: .serif).italic())
                                    .foregroundStyle(inkSerif.opacity(0.45))
                                Spacer()
                                Text("p. \(101 + max(0, index))")
                                    .font(.system(size: 10, weight: .semibold, design: .serif))
                                    .foregroundStyle(inkSerif.opacity(0.45))
                            }
                            .padding(.horizontal, sz.width * 0.065)
                            .padding(.bottom, 16)
                        }
                    }
                }
                .clipped()
            }
            .animation(.easeInOut(duration: 0.30), value: index)
        }
    }
}

// MARK: - 10. Acid Lime & Cobalt Pop Theme (Reel 0.5s - 5.5s & 11.0s - 13.4s)

/// High-saturation chartreuse-lime & cobalt-blue pop-art theme with radiating warp speed lines,
/// contextual floating eyebrow phrase, coral pop highlights, and translucent streak trails.
struct AcidPopLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var isLockOverlay: Bool = false

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var prevLine: String {
        guard index > 0, index - 1 < lines.count else { return "" }
        return lines[index - 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let words = curLine.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            let lime = Color(red: 0.83, green: 0.95, blue: 0.26)
            let cobalt = Color(red: 0.0, green: 0.08, blue: 0.78)
            let brightCobalt = Color(red: 0.0, green: 0.12, blue: 0.95)
            let coral = Color(red: 1.0, green: 0.31, blue: 0.18)
            let isLimeCanvas = (index % 2 == 0)

            let elapsed = (index >= 0 && index < lines.count) ? max(0, pos - lines[index].time) : 0
            let trailFade = max(0.0, 1.0 - elapsed / 0.70)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompact = minSide < 160
                let heroSize = max(16, min(92, min(sz.width * 0.11, sz.height * 0.16))) * CGFloat(s.scale)

                ZStack {
                    if !isLockOverlay {
                        ZStack {
                            isLimeCanvas ? lime : cobalt

                            Canvas { c, csz in
                                let center = CGPoint(x: csz.width * 0.5, y: csz.height * 0.48)
                                let lineColor = isLimeCanvas ? cobalt.opacity(0.08) : Color.white.opacity(0.24 + 0.16 * lv.high)
                                let count = isCompact ? 16 : 40
                                for i in 0..<count {
                                    let a = Double(i) / Double(count) * .pi * 2.0 + t * 0.08
                                    let phase = (t * 1.15 + Double((i * 19) % 11) * 0.13).truncatingRemainder(dividingBy: 1.0)
                                    let r0 = min(csz.width, csz.height) * CGFloat(0.14 + phase * 0.44)
                                    let r1 = r0 + min(csz.width, csz.height) * CGFloat(0.10 + 0.08 * lv.low)
                                    var ray = Path()
                                    ray.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * r0, y: center.y + CGFloat(sin(a)) * r0))
                                    ray.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * r1, y: center.y + CGFloat(sin(a)) * r1))
                                    c.stroke(ray, with: .color(lineColor), lineWidth: isCompact ? 1.0 : 1.7)
                                }
                            }
                        }
                    }

                    if trailFade > 0.02 && !isCompact {
                        ForEach(1...5, id: \.self) { echoIdx in
                            let frac = CGFloat(echoIdx)
                            Text(s.upper ? curLine.uppercased() : curLine)
                                .font(.system(size: heroSize, weight: .black, design: .default))
                                .foregroundStyle((isLimeCanvas ? brightCobalt : lime).opacity(0.16 * trailFade / Double(echoIdx)))
                                .offset(y: frac * 20 * CGFloat(trailFade))
                                .scaleEffect(1.0 + frac * 0.03 * CGFloat(trailFade))
                                .blur(radius: frac * 2.4)
                                .frame(maxWidth: sz.width * 0.86)
                                .multilineTextAlignment(.center)
                        }
                    }

                    VStack(spacing: isCompact ? 3 : max(12, sz.height * 0.028)) {
                        if !isCompact && !prevLine.isEmpty {
                            Text(prevLine)
                                .font(.system(size: max(12, heroSize * 0.28), weight: .bold, design: .serif).italic())
                                .foregroundStyle((isLimeCanvas ? brightCobalt : Color(red: 0.72, green: 0.80, blue: 1.0)).opacity(0.65))
                                .lineLimit(1)
                        }

                        FlowLayout(spacing: isCompact ? 4 : 14) {
                            ForEach(0..<words.count, id: \.self) { wi in
                                let isLit = wi <= pacing.wordIndex
                                let isCur = wi == pacing.wordIndex
                                let wordText = s.upper ? words[wi].uppercased() : words[wi]
                                let baseInk: Color = isLimeCanvas ? brightCobalt : lime
                                let curInk: Color = isLimeCanvas ? Color.black : coral
                                let dimInk: Color = baseInk.opacity(0.42)

                                Text(wordText)
                                    .font(.system(size: heroSize, weight: .black, design: .default))
                                    .foregroundStyle(isCur ? curInk : (isLit ? baseInk : dimInk))
                                    .animation(.easeOut(duration: 0.16), value: pacing.wordIndex)
                            }
                        }
                        .frame(maxWidth: sz.width * 0.86)
                        .id(index)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.90).combined(with: .opacity),
                            removal: .opacity
                        ))
                    }
                    .padding(.vertical, isLockOverlay ? sz.height * 0.20 : 0)
                    .frame(width: sz.width, height: sz.height)
                    .background {
                        if isLockOverlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill((isLimeCanvas ? lime : cobalt).opacity(0.94))
                                .padding(.horizontal, sz.width * 0.06)
                                .padding(.vertical, sz.height * 0.22)
                                .shadow(color: .black.opacity(0.45), radius: 26)
                        }
                    }
                }
                .clipped()
            }
            .animation(.easeInOut(duration: 0.24), value: index)
        }
    }
}

// MARK: - 11. Frost Watermark Echo Theme (Reel 9.0s - 9.5s)

/// Radiant icy-white vignette surface where an oversized low-opacity ghostly watermark echo
/// drifts smoothly behind crisp dark geometric sans lyrics and a margin ribbon ticker.
struct WatermarkEchoLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var isLockOverlay: Bool = false

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var prevLine: String {
        guard index > 0, index - 1 < lines.count else { return "" }
        return lines[index - 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let words = curLine.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompact = minSide < 160
                let heroSize = max(14, min(64, min(sz.width * 0.078, sz.height * 0.11))) * CGFloat(s.scale)
                let echoSize = heroSize * (isCompact ? 2.2 : 3.0)
                let ink = Color(red: 0.06, green: 0.08, blue: 0.13)
                let ghostSlate = Color(red: 0.52, green: 0.65, blue: 0.85)

                ZStack {
                    if !isLockOverlay {
                        RadialGradient(
                            colors: [.white, Color(red: 0.90, green: 0.95, blue: 1.0), Color(red: 0.74, green: 0.85, blue: 0.99)],
                            center: UnitPoint(x: 0.5 + 0.08 * sin(t * 0.25), y: 0.5 + 0.06 * cos(t * 0.2)),
                            startRadius: 10,
                            endRadius: max(sz.width, sz.height) * 0.72
                        )
                    }

                    Text(s.upper ? curLine.uppercased() : curLine)
                        .font(.system(size: echoSize, weight: .light, design: .default))
                        .foregroundStyle(ghostSlate.opacity(0.34))
                        .lineLimit(1)
                        .minimumScaleFactor(0.45)
                        .offset(x: CGFloat(sin(t * 0.45) * Double(sz.width) * 0.045), y: CGFloat(cos(t * 0.35) * 6))
                        .blur(radius: 1.2)
                        .frame(width: sz.width * 1.18)
                        .clipped()

                    VStack(spacing: isCompact ? 3 : 16) {
                        if !prevLine.isEmpty && !isCompact {
                            Text(s.upper ? prevLine.uppercased() : prevLine)
                                .font(.system(size: max(12, heroSize * 0.38), weight: .regular, design: .default))
                                .foregroundStyle(ink.opacity(0.30))
                                .lineLimit(1)
                        }

                        FlowLayout(spacing: isCompact ? 4 : 12) {
                            ForEach(0..<words.count, id: \.self) { wi in
                                let isLit = wi <= pacing.wordIndex
                                let wordText = s.upper ? words[wi].uppercased() : words[wi]
                                Text(wordText)
                                    .font(.system(size: heroSize, weight: .semibold, design: .default))
                                    .foregroundStyle(isLit ? ink : ink.opacity(0.28))
                                    .animation(.easeOut(duration: 0.18), value: pacing.wordIndex)
                            }
                        }
                        .frame(maxWidth: sz.width * 0.86)
                        .id(index)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    }
                    .frame(width: sz.width, height: sz.height)
                    .background {
                        if isLockOverlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white.opacity(0.90))
                                .padding(.horizontal, sz.width * 0.06)
                                .padding(.vertical, sz.height * 0.22)
                                .shadow(color: .black.opacity(0.30), radius: 24)
                        }
                    }

                    if !isCompact && !isLockOverlay {
                        VStack {
                            Spacer()
                            let ribbon = "  •  " + (NowPlaying.shared.track?.title ?? "") + "  —  " + curLine + "  "
                            let drift = CGFloat((t * 36).truncatingRemainder(dividingBy: max(180, Double(sz.width))))
                            HStack(spacing: 0) {
                                Text(ribbon + ribbon + ribbon)
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .foregroundStyle(ink.opacity(0.38))
                                    .fixedSize()
                                    .offset(x: -drift)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 16)
                            .clipped()
                        }
                    }
                }
                .clipped()
            }
            .animation(.easeInOut(duration: 0.34), value: index)
        }
    }
}

// MARK: - 12. Editorial Didone Polarity Flip Theme (Reel 10.0s - 10.5s)

/// Ultra-condensed high-fashion Didone display serif all-caps with soft vertical edge feathering,
/// alternating polarity cleanly between luminous icy-white and pure obsidian black on line transitions.
struct EditorialPolarityView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var isLockOverlay: Bool = false

    private var curLine: String {
        guard index >= 0, index < lines.count else { return "♪" }
        return lines[index].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var nextLine: String {
        guard index + 1 < lines.count else { return "" }
        return lines[index + 1].text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let words = curLine.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: words.count)
            let isDarkPolarity = (index % 2 != 0)
            let lightBackdrop = Color(red: 0.93, green: 0.96, blue: 1.0)
            let lightTextGrad = LinearGradient(
                colors: [Color.black, Color(white: 0.16), Color(red: 0.30, green: 0.36, blue: 0.48)],
                startPoint: .top,
                endPoint: .bottom
            )
            let darkTextGrad = LinearGradient(
                colors: [Color(red: 0.85, green: 0.91, blue: 1.0), Color.white, Color(red: 0.72, green: 0.82, blue: 0.98)],
                startPoint: .top,
                endPoint: .bottom
            )

            GeometryReader { geo in
                let sz = geo.size
                let minSide = min(sz.width, sz.height)
                let isCompact = minSide < 160
                let heroSize = max(18, min(116, min(sz.width * 0.13, sz.height * 0.19))) * CGFloat(s.scale)
                let inkCol: Color = isDarkPolarity ? .white : .black

                ZStack {
                    if !isLockOverlay {
                        ZStack {
                            isDarkPolarity ? Color.black : lightBackdrop
                            RadialGradient(
                                colors: [
                                    (isDarkPolarity ? Color(red: 0.10, green: 0.14, blue: 0.24) : .white).opacity(0.45),
                                    .clear
                                ],
                                center: UnitPoint(x: 0.5 + 0.06 * sin(t * 0.3), y: 0.5),
                                startRadius: 10,
                                endRadius: max(sz.width, sz.height) * 0.70
                            )
                        }
                    }

                    VStack(spacing: isCompact ? 3 : 20) {
                        if !isCompact {
                            HStack {
                                Text("EDITION // \(max(1, index + 1))")
                                Spacer()
                                Text((NowPlaying.shared.track?.artist ?? "VERSE").uppercased())
                            }
                            .font(.system(size: 10, weight: .semibold, design: .serif))
                            .tracking(2.5)
                            .foregroundStyle(inkCol.opacity(0.32))
                            .frame(width: sz.width * 0.84)
                        }

                        FlowLayout(spacing: isCompact ? 3 : 10) {
                            ForEach(0..<words.count, id: \.self) { wi in
                                let isLit = wi <= pacing.wordIndex
                                Text(words[wi].uppercased())
                                    .font(.system(size: heroSize, weight: .black, design: .serif))
                                    .tracking(isCompact ? -0.5 : -2.0)
                                    .foregroundStyle(isDarkPolarity ? darkTextGrad : lightTextGrad)
                                    .opacity(isLit ? 1.0 : 0.24)
                                    .scaleEffect(x: 0.72, y: 1.26)
                                    .shadow(
                                        color: (isDarkPolarity ? Color(red: 0.65, green: 0.82, blue: 1.0) : Color.black.opacity(0.18)).opacity(isLit ? 0.55 : 0.0),
                                        radius: isCompact ? 2 : 12
                                    )
                                    .animation(.easeOut(duration: 0.18), value: pacing.wordIndex)
                            }
                        }
                        .frame(maxWidth: sz.width * 0.90)
                        .id(index)
                        .transition(.opacity)

                        if !isCompact && !nextLine.isEmpty {
                            Text(nextLine.uppercased())
                                .font(.system(size: max(11, heroSize * 0.18), weight: .semibold, design: .serif))
                                .tracking(2.5)
                                .foregroundStyle(inkCol.opacity(0.32))
                                .lineLimit(1)
                        }
                    }
                    .frame(width: sz.width, height: sz.height)
                    .background {
                        if isLockOverlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill((isDarkPolarity ? Color.black : lightBackdrop).opacity(0.94))
                                .padding(.horizontal, sz.width * 0.06)
                                .padding(.vertical, sz.height * 0.22)
                                .shadow(color: .black.opacity(0.45), radius: 26)
                        }
                    }
                }
                .clipped()
            }
            .animation(.easeInOut(duration: 0.22), value: index)
        }
    }
}
