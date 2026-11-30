import SwiftUI
import AppKit

// MARK: - 1. Kinetic Neon Cascade Theme (3D Flowing Depth Stream)
// Matching Reel DgQ_t0Rs1yC: Words flow DOWN in animated 3D perspective with current word in front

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
        let w = curLine.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    // Line duration and normalized progress [0.0 ... 1.0]
    private var lineProgress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let curTime = lines[index].time
        let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + 3.5)
        let dur = max(0.8, nextTime - curTime)
        return min(1.0, max(0.0, (pos - curTime) / dur))
    }

    private var activeWordIndex: Int {
        let p = lineProgress
        let count = words.count
        guard count > 0 else { return 0 }
        let raw = Int(p * Double(count))
        return min(count - 1, max(0, raw))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let pulse = smp.active ? Double(smp.low) : 0.35
            let beatScale = 1.0 + 0.08 * pulse
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let centerY = h * 0.52

                ZStack {
                    // Floating ambient ember particles in the background
                    ForEach(0..<12, id: \.self) { i in
                        let seed = Double(i) * 137.5
                        let px = (sin(seed + t * 0.2) * 0.5 + 0.5) * w
                        let py = (1.0 - (t * 0.08 + Double(i) / 12.0).truncatingRemainder(dividingBy: 1.0)) * h
                        Circle()
                            .fill(accent.opacity(0.35 + 0.25 * sin(t + seed)))
                            .frame(width: 3.5 + 2.5 * sin(seed), height: 3.5 + 2.5 * sin(seed))
                            .blur(radius: 1.2)
                            .position(x: px, y: py)
                    }

                    // 3D Flowing Word Stream
                    // Words flow downward: earlier words are higher and receding into depth;
                    // the current word is in the front (giant, glowing, closest Z);
                    // succeeding words are below or waiting to cascade in.
                    VStack(spacing: 0) {
                        ForEach(0..<words.count, id: \.self) { i in
                            let delta = i - activeWordIndex
                            let isCurrent = (delta == 0)

                            // 3D Depth Parameters
                            let (yOffset, scale, opacity, blurRadius, zIndex, tiltAngle): (CGFloat, CGFloat, Double, CGFloat, Double, Double) = {
                                if delta == 0 {
                                    // Current word: foreground, giant, zero blur, forward 3D tilt
                                    return (CGFloat(0), 1.0 * beatScale, 1.0, CGFloat(0), 20.0, 4.0)
                                } else if delta < 0 {
                                    // Past words (flowed above): smaller, fading, receding into depth
                                    let dist = CGFloat(abs(delta))
                                    let y = -dist * 58.0
                                    let sc = max(0.45, 1.0 - dist * 0.22)
                                    let op = max(0.18, 0.70 - Double(dist) * 0.22)
                                    let bl = min(4.0, dist * 1.5)
                                    return (y, sc, op, bl, 10.0 - Double(dist), -8.0)
                                } else {
                                    // Future words (below): emerging into view
                                    let dist = CGFloat(delta)
                                    let y = dist * 52.0
                                    let sc = max(0.50, 1.0 - dist * 0.20)
                                    let op = max(0.20, 0.55 - Double(dist) * 0.18)
                                    let bl = min(3.0, dist * 1.2)
                                    return (y, sc, op, bl, 10.0 - Double(dist), 6.0)
                                }
                            }()

                            Text(words[i].lowercased())
                                .font(.system(size: (isCurrent ? 74 : 44) * CGFloat(s.scale), weight: isCurrent ? .black : .bold, design: .default))
                                .foregroundStyle(isCurrent ? Color.white : Color.white.opacity(opacity))
                                .shadow(color: Color.black.opacity(0.9), radius: 6, x: 0, y: 3)
                                .modifier(NeonGlowModifier(isCurrent: isCurrent, accent: accent, pulse: pulse))
                                .scaleEffect(scale)
                                .blur(radius: blurRadius)
                                .rotation3DEffect(.degrees(tiltAngle), axis: (x: 1, y: 0, z: 0), perspective: 0.8)
                                .offset(y: yOffset)
                                .zIndex(zIndex)
                                .animation(.spring(response: 0.42, dampingFraction: 0.76), value: activeWordIndex)
                        }
                    }
                    .position(x: w / 2, y: centerY)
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
                .shadow(color: accent.opacity(0.95), radius: 10 * (1.0 + 0.15 * pulse))
                .shadow(color: accent.opacity(0.85), radius: 26 * (1.0 + 0.20 * pulse))
                .shadow(color: accent.opacity(0.60), radius: 56 * (1.0 + 0.25 * pulse))
        } else {
            content
        }
    }
}

// MARK: - 2. Apple Maps Live Activity Card Theme (3D Satellite & Perimeter Glow)
// Matching Reel DgLVfpagGpC: 3D satellite imagery, glowing radar pin, and sleek glass card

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
            let smp = AudioReactor.shared.snapshot()
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let radarCycle = (t * 0.75).truncatingRemainder(dividingBy: 1.0)
            let radarScale1 = 1.0 + 1.8 * radarCycle
            let radarAlpha1 = max(0.0, 1.0 - radarCycle)
            let radarCycle2 = (t * 0.75 + 0.45).truncatingRemainder(dividingBy: 1.0)
            let radarScale2 = 1.0 + 1.8 * radarCycle2
            let radarAlpha2 = max(0.0, 1.0 - radarCycle2)

            ZStack {
                // Background Perimeter Ambient Glow
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .stroke(accent.opacity(0.35 + 0.20 * Double(smp.low)), lineWidth: 16)
                    .blur(radius: 28)
                    .frame(width: 440, height: 235)

                // Main Floating Apple Maps Glass Card
                VStack(spacing: 0) {
                    // Top Half: 3D Satellite Map Canvas with Isometric Buildings & Highway Arteries
                    ZStack {
                        Canvas { c, sz in
                            // Deep terrain satellite base
                            c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.08, green: 0.10, blue: 0.13)))

                            // Realistic Curved Waterway with deep navy gradient
                            var water = Path()
                            water.move(to: CGPoint(x: 0, y: sz.height * 0.75))
                            water.addCurve(
                                to: CGPoint(x: sz.width, y: sz.height * 0.20),
                                control1: CGPoint(x: sz.width * 0.32, y: sz.height * 0.95),
                                control2: CGPoint(x: sz.width * 0.68, y: sz.height * 0.05)
                            )
                            water.addLine(to: CGPoint(x: sz.width, y: sz.height))
                            water.addLine(to: CGPoint(x: 0, y: sz.height))
                            water.closeSubpath()
                            c.fill(water, with: .color(Color(red: 0.04, green: 0.14, blue: 0.28)))

                            // 3D Isometric Buildings (satellite perspective)
                            let buildings: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, d: CGFloat)] = [
                                (sz.width * 0.12, sz.height * 0.35, 34, 42, 14),
                                (sz.width * 0.25, sz.height * 0.22, 28, 36, 12),
                                (sz.width * 0.68, sz.height * 0.42, 38, 50, 16),
                                (sz.width * 0.82, sz.height * 0.30, 30, 38, 12),
                                (sz.width * 0.38, sz.height * 0.58, 42, 28, 10),
                            ]

                            for b in buildings {
                                // Front wall (dark shadow)
                                var front = Path()
                                front.addRect(CGRect(x: b.x, y: b.y, width: b.w, height: b.h))
                                c.fill(front, with: .color(Color(red: 0.13, green: 0.15, blue: 0.18)))

                                // Side wall (isometric depth)
                                var side = Path()
                                side.move(to: CGPoint(x: b.x + b.w, y: b.y))
                                side.addLine(to: CGPoint(x: b.x + b.w + b.d, y: b.y - b.d * 0.6))
                                side.addLine(to: CGPoint(x: b.x + b.w + b.d, y: b.y + b.h - b.d * 0.6))
                                side.addLine(to: CGPoint(x: b.x + b.w, y: b.y + b.h))
                                side.closeSubpath()
                                c.fill(side, with: .color(Color(red: 0.10, green: 0.11, blue: 0.14)))

                                // Roof (lit)
                                var roof = Path()
                                roof.move(to: CGPoint(x: b.x, y: b.y))
                                roof.addLine(to: CGPoint(x: b.x + b.d, y: b.y - b.d * 0.6))
                                roof.addLine(to: CGPoint(x: b.x + b.w + b.d, y: b.y - b.d * 0.6))
                                roof.addLine(to: CGPoint(x: b.x + b.w, y: b.y))
                                roof.closeSubpath()
                                c.fill(roof, with: .color(Color(red: 0.20, green: 0.23, blue: 0.28)))
                                c.stroke(roof, with: .color(Color.white.opacity(0.12)), lineWidth: 0.8)
                            }

                            // Glowing Curved Highway Arteries
                            var highway = Path()
                            highway.move(to: CGPoint(x: 0, y: sz.height * 0.45))
                            highway.addCurve(
                                to: CGPoint(x: sz.width, y: sz.height * 0.50),
                                control1: CGPoint(x: sz.width * 0.40, y: sz.height * 0.35),
                                control2: CGPoint(x: sz.width * 0.60, y: sz.height * 0.65)
                            )
                            c.stroke(highway, with: .color(Color.orange.opacity(0.70)), lineWidth: 3.5)

                            var secondary = Path()
                            secondary.move(to: CGPoint(x: sz.width * 0.30, y: 0))
                            secondary.addLine(to: CGPoint(x: sz.width * 0.70, y: sz.height))
                            c.stroke(secondary, with: .color(Color.yellow.opacity(0.45)), lineWidth: 2.2)

                            // Animated pulsing traffic dot along highway
                            let trafficProgress = (t * 0.25).truncatingRemainder(dividingBy: 1.0)
                            let dotX = sz.width * CGFloat(trafficProgress)
                            let dotY = sz.height * (0.45 + 0.05 * sin(trafficProgress * .pi * 2))
                            c.fill(Circle().path(in: CGRect(x: dotX - 2.5, y: dotY - 2.5, width: 5, height: 5)), with: .color(Color.white))
                        }

                        // Elevated 3D Purple Navigation Pin
                        ZStack {
                            // Ground shadow
                            Ellipse()
                                .fill(Color.black.opacity(0.6))
                                .frame(width: 22, height: 10)
                                .offset(y: 18)

                            // Double Concentric Sonar Waves
                            Circle()
                                .stroke(Color.purple.opacity(radarAlpha1 * 0.75), lineWidth: 2.0)
                                .frame(width: 38 * CGFloat(radarScale1), height: 38 * CGFloat(radarScale1))
                            Circle()
                                .stroke(Color.purple.opacity(radarAlpha2 * 0.75), lineWidth: 1.5)
                                .frame(width: 38 * CGFloat(radarScale2), height: 38 * CGFloat(radarScale2))

                            // 3D Pin Head (Apple Purple)
                            VStack(spacing: 0) {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.75, green: 0.30, blue: 1.0), Color(red: 0.50, green: 0.12, blue: 0.85)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 26, height: 26)
                                    .overlay(
                                        Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.2)
                                    )
                                    .overlay(
                                        Image(systemName: "location.fill")
                                            .font(.system(size: 11, weight: .black))
                                            .foregroundStyle(Color.white)
                                    )
                                    .shadow(color: Color.purple.opacity(0.9), radius: 10)
                            }
                        }

                        // Top Card Bar: Apple Maps Brand + LIVE pill
                        VStack {
                            HStack {
                                HStack(spacing: 5) {
                                    Image(systemName: "applelogo")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Maps")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(Color.white)
                                .shadow(color: Color.black.opacity(0.85), radius: 4)

                                Spacer()

                                HStack(spacing: 4) {
                                    Circle().fill(Color.green).frame(width: 5, height: 5)
                                    Text("LIVE")
                                        .font(.system(size: 9, weight: .black, design: .monospaced))
                                }
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3.5)
                                .background(Color.black.opacity(0.65), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 0.8))
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 12)

                            Spacer()
                        }
                    }
                    .frame(height: 122)
                    .clipped()

                    // Bottom Half: Live Lyrics, Navigation Route, Location, and Apple Pay Badge
                    VStack(alignment: .leading, spacing: 6) {
                        Text(curLine)
                            .font(.system(size: 22 * CGFloat(s.scale), weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                            .shadow(color: Color.black.opacity(0.9), radius: 4)
                            .id(index)
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))

                        HStack {
                            HStack(spacing: 6) {
                                Image(systemName: "location.north.fill")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundStyle(Color(red: 0.20, green: 0.80, blue: 1.0))
                                    .rotationEffect(.degrees(45))
                                Text(locationName)
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.80))
                            }

                            Spacer()

                            HStack(spacing: 3) {
                                Image(systemName: "applelogo")
                                Text("Pay")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.95), Color.white.opacity(0.65)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(red: 0.08, green: 0.09, blue: 0.11).opacity(0.96))
                }
                .frame(width: 420, height: 218)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.35), Color.white.opacity(0.08), Color.white.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.2
                        )
                )
                .shadow(color: Color.black.opacity(0.90), radius: 30, x: 0, y: 14)
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.80), value: index)
        }
    }
}

// MARK: - 3. Apple iMessage Chat Bubbles Theme (Authentic Curved Tails & Spring Physics)
// Matching Reel DgDc9LCgFDx: Authentic blue outgoing / dark slate incoming bubbles floating in space

struct IMessageLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    private var recentIndices: [Int] {
        guard index >= 0, !lines.isEmpty else { return [] }
        let start = max(0, index - 3)
        return Array(start...index)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()

            ZStack {
                // Subtle Ambient Perimeter Glow matching the song vibe
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(accent.opacity(0.20 + 0.15 * Double(smp.low)), lineWidth: 24)
                    .blur(radius: 40)
                    .padding(30)

                // Conversation Stream Floating in Dark Space
                VStack(spacing: 12) {
                    ForEach(recentIndices, id: \.self) { i in
                        let isCur = (i == index)
                        let isOutgoing = (i % 2 == 0)
                        let text = lines[i].text.trimmingCharacters(in: .whitespacesAndNewlines)

                        HStack {
                            if isOutgoing { Spacer(minLength: 60) }

                            Text(text)
                                .font(.system(size: (isCur ? 21 : 17) * CGFloat(s.scale), weight: isCur ? .medium : .regular, design: .default))
                                .foregroundStyle(Color.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 11)
                                .background(
                                    isOutgoing
                                        ? LinearGradient(
                                            colors: [Color(red: 0.08, green: 0.56, blue: 1.0), Color(red: 0.02, green: 0.46, blue: 0.98)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        : LinearGradient(
                                            colors: [Color(red: 0.18, green: 0.18, blue: 0.20), Color(red: 0.14, green: 0.14, blue: 0.16)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                                .clipShape(AppleBubbleShape(isOutgoing: isOutgoing))
                                .opacity(isCur ? 1.0 : 0.55)
                                .scaleEffect(isCur ? 1.0 : 0.96)
                                .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: 3)
                                .overlay(
                                    Group {
                                        if isCur && isOutgoing {
                                            AppleBubbleShape(isOutgoing: isOutgoing)
                                                .stroke(Color.white.opacity(0.25), lineWidth: 0.8)
                                        }
                                    }
                                )

                            if !isOutgoing { Spacer(minLength: 60) }
                        }
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.70).combined(with: .opacity).combined(with: .offset(y: 20)),
                            removal: .opacity
                        ))
                    }

                    // Authentic "Delivered" receipt
                    HStack {
                        Spacer()
                        Text("Delivered")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.45))
                            .padding(.trailing, 14)
                    }
                }
                .frame(maxWidth: 520)
                .padding(.horizontal, 32)
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.75), value: index)
        }
    }
}

// Shape with authentic Apple iMessage curved tail
struct AppleBubbleShape: Shape {
    let isOutgoing: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius: CGFloat = 18.0
        let tailWidth: CGFloat = 8.0

        if isOutgoing {
            // Outgoing: tail at bottom-right
            let bodyRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width - tailWidth, height: rect.height)
            path.addRoundedRect(in: bodyRect, cornerSize: CGSize(width: radius, height: radius))

            // Smooth curved tail
            var tail = Path()
            tail.move(to: CGPoint(x: bodyRect.maxX - 2, y: rect.maxY - 12))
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
            // Incoming: tail at bottom-left
            let bodyRect = CGRect(x: rect.minX + tailWidth, y: rect.minY, width: rect.width - tailWidth, height: rect.height)
            path.addRoundedRect(in: bodyRect, cornerSize: CGSize(width: radius, height: radius))

            var tail = Path()
            tail.move(to: CGPoint(x: bodyRect.minX + 2, y: rect.maxY - 12))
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

// MARK: - 4. 360° Radial Audio Corona / Celestial Orb Theme (Word-by-Word Kinetic Pop)
// Matching Reel DfygIWuPap3: Celestial planetary horizon, radial frequency corona, and kinetic word-by-word reveal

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

    private var words: [String] {
        let w = curLine.split(separator: " ").map(String.init)
        return w.isEmpty ? ["♪"] : w
    }

    private var lineProgress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let curTime = lines[index].time
        let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + 3.5)
        let dur = max(0.8, nextTime - curTime)
        return min(1.0, max(0.0, (pos - curTime) / dur))
    }

    private var activeWordIndex: Int {
        let p = lineProgress
        let count = words.count
        guard count > 0 else { return 0 }
        return min(count - 1, max(0, Int(p * Double(count))))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let spin = t * 25.0

            GeometryReader { geo in
                let sz = geo.size

                ZStack {
                    // Curved Celestial Planet Arc in Background (matching reel)
                    Canvas { c, canvasSize in
                        var planetArc = Path()
                        let arcCenter = CGPoint(x: canvasSize.width * 0.75, y: canvasSize.height * 1.35)
                        planetArc.addArc(center: arcCenter, radius: canvasSize.height * 0.95, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
                        c.stroke(
                            planetArc,
                            with: .linearGradient(
                                Gradient(colors: [Color.blue.opacity(0.35), Color.purple.opacity(0.20), .clear]),
                                startPoint: CGPoint(x: 0, y: 0),
                                endPoint: CGPoint(x: canvasSize.width, y: canvasSize.height)
                            ),
                            lineWidth: 3.0
                        )
                    }

                    HStack(alignment: .center, spacing: 36) {
                        // Left Side: Word-by-Word Animated Kinetic Typography
                        VStack(alignment: .leading, spacing: 14) {
                            // Render words flowing with word-by-word reveal
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                ForEach(0..<words.count, id: \.self) { i in
                                    let isPast = (i < activeWordIndex)
                                    let isCur = (i == activeWordIndex)
                                    let wordText = words[i].uppercased()

                                    Text(wordText)
                                        .font(.system(size: (isCur ? 44 : 36) * CGFloat(s.scale), weight: .black, design: .default))
                                        .foregroundStyle(
                                            isCur
                                                ? Color.white
                                                : (isPast ? Color.white.opacity(0.85) : Color.white.opacity(0.25))
                                        )
                                        .shadow(color: Color.black.opacity(0.85), radius: 6, x: 0, y: 2)
                                        .modifier(CoronaWordGlow(isCurrent: isCur, accent: accent, pulse: smp.active ? Double(smp.low) : 0.4))
                                        .scaleEffect(isCur ? 1.08 : 0.98)
                                        .animation(.spring(response: 0.32, dampingFraction: 0.72), value: activeWordIndex)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.52, alignment: .leading)
                        }
                        .padding(.leading, 48)

                        Spacer()

                        // Right Side: 360° Radial Audio Corona Visualizer
                        ZStack {
                            // 72 Radial Frequency Bars radiating 360°
                            Canvas { c, canvasSize in
                                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                                let innerR: CGFloat = 88.0
                                let barCount = 72

                                for i in 0..<barCount {
                                    let angleDeg = Double(i) * (360.0 / Double(barCount))
                                    let angleRad = angleDeg * .pi / 180.0

                                    let f = Double(i) / Double(barCount)
                                    let energy: Double = smp.active
                                        ? (f < 0.33 ? smp.low : (f < 0.66 ? smp.mid : smp.high))
                                        : 0.35 + 0.30 * sin(t * 3.0 + Double(i) * 0.4)

                                    let barHeight = CGFloat(8.0 + 36.0 * pow(energy, 1.2))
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
                                        lineWidth: 2.4
                                    )
                                }
                            }
                            .frame(width: 270, height: 270)

                            // Central Album Artwork Disc
                            ZStack {
                                if let art = NowPlaying.shared.artwork, NowPlaying.shared.artworkTrack == NowPlaying.shared.track {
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
                                }
                            }
                            .overlay(Circle().stroke(Color.white.opacity(0.85), lineWidth: 1.5))
                            .shadow(color: accent.opacity(0.85), radius: 24)
                            .shadow(color: Color.black.opacity(0.8), radius: 14)
                        }
                        .frame(maxWidth: sz.width * 0.44, alignment: .center)
                        .padding(.trailing, 48)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                .shadow(color: accent.opacity(0.95), radius: 16 * (1.0 + 0.2 * pulse))
                .shadow(color: accent.opacity(0.70), radius: 36 * (1.0 + 0.3 * pulse))
        } else {
            content
        }
    }
}

// MARK: - 5. Full-Screen Kinetic Poster Grid (Uses 100% of Screen Canvas)
// Dynamic artistic multi-angle layout filling the entire screen with kinetic typography and audio kick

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

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let pulse = smp.active ? Double(smp.low) : 0.35
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size

                ZStack {
                    // 1. Giant Watermark Typography drifting in background
                    Text(NowPlaying.shared.track?.artist.uppercased() ?? "VERSE")
                        .font(.system(size: min(sz.width, sz.height) * 0.30, weight: .black, design: .default))
                        .foregroundStyle(Color.white.opacity(0.04))
                        .rotationEffect(.degrees(-12))
                        .offset(x: sin(t * 0.15) * 40, y: cos(t * 0.15) * 20)

                    // 2. Full-Screen Typographic Composition
                    VStack(alignment: .leading, spacing: 0) {
                        // Top Bar: Track Meta & Audio Telemetry
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("NOW PLAYING //")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(accent)
                                Text(NowPlaying.shared.track?.title ?? "Track")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.85))
                            }

                            Spacer()

                            // Live Audio Equalizer Bars
                            HStack(spacing: 3) {
                                ForEach(0..<8, id: \.self) { bar in
                                    let energy: Double = smp.active
                                        ? (bar % 3 == 0 ? smp.low : (bar % 3 == 1 ? smp.mid : smp.high))
                                        : (0.3 + 0.3 * sin(t * 4.0 + Double(bar)))
                                    RoundedRectangle(cornerRadius: 1.5)
                                        .fill(accent)
                                        .frame(width: 3.5, height: CGFloat(6.0 + 20.0 * energy))
                                }
                            }
                        }
                        .padding(.horizontal, 48)
                        .padding(.top, 36)

                        Spacer()

                        // Center: Dynamic Multi-Line Kinetic Arrangement
                        VStack(alignment: .leading, spacing: 18) {
                            if !prevLine.isEmpty {
                                Text(prevLine)
                                    .font(.system(size: 26 * CGFloat(s.scale), weight: .bold, design: .default))
                                    .foregroundStyle(Color.white.opacity(0.30))
                                    .offset(x: 20)
                            }

                            // Current Line in Giant Heavyweight Neon
                            Text(curLine)
                                .font(.system(size: 58 * CGFloat(s.scale), weight: .black, design: .default))
                                .foregroundStyle(Color.white)
                                .shadow(color: Color.black.opacity(0.9), radius: 8, x: 0, y: 3)
                                .shadow(color: accent.opacity(0.90), radius: 24 * (1.0 + 0.2 * pulse))
                                .shadow(color: accent.opacity(0.60), radius: 50 * (1.0 + 0.3 * pulse))
                                .scaleEffect(1.0 + 0.05 * pulse)
                                .rotation3DEffect(.degrees(sin(t * 0.8) * 3), axis: (x: 0, y: 1, z: 0))
                                .id(index)
                                .transition(.asymmetric(
                                    insertion: .scale(scale: 0.92).combined(with: .opacity).combined(with: .offset(y: 20)),
                                    removal: .opacity.combined(with: .offset(y: -20))
                                ))

                            if !nextLine.isEmpty {
                                Text(nextLine)
                                    .font(.system(size: 28 * CGFloat(s.scale), weight: .bold, design: .default))
                                    .foregroundStyle(Color.white.opacity(0.40))
                                    .offset(x: 40)
                            }
                        }
                        .padding(.horizontal, 48)

                        Spacer()

                        // Bottom Bar: Technical Coordinate HUD
                        HStack {
                            Text("VERSE KINETIC GRID // 24-BIT 96KHZ")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.35))
                            Spacer()
                            Text("AUDIO-REACTIVE")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(accent)
                        }
                        .padding(.horizontal, 48)
                        .padding(.bottom, 36)
                    }
                }
            }
            .animation(.spring(response: 0.38, dampingFraction: 0.78), value: index)
        }
    }
}

// MARK: - 6. Zero-Gravity Word Physics Theme (Floating Word Bubbles across Full Screen)
// Words float organically like zero-gravity cosmic particles, with active word magnetizing to center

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

    private var lineProgress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let curTime = lines[index].time
        let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + 3.5)
        let dur = max(0.8, nextTime - curTime)
        return min(1.0, max(0.0, (pos - curTime) / dur))
    }

    private var activeWordIndex: Int {
        let p = lineProgress
        let count = words.count
        guard count > 0 else { return 0 }
        return min(count - 1, max(0, Int(p * Double(count))))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let pulse = smp.active ? Double(smp.low) : 0.35
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size

                ZStack {
                    // Floating Word Bubbles scattered organically across entire screen
                    ForEach(0..<words.count, id: \.self) { i in
                        let isCur = (i == activeWordIndex)
                        let seed = Double(i) * 117.3

                        // Zero-gravity organic floating trajectory
                        let floatX = sin(t * 0.4 + seed) * (sz.width * 0.28)
                        let floatY = cos(t * 0.35 + seed * 1.3) * (sz.height * 0.24)

                        // If current: magnetize toward center
                        let finalX = isCur ? (sz.width * 0.5 + floatX * 0.15) : (sz.width * 0.5 + floatX)
                        let finalY = isCur ? (sz.height * 0.5 + floatY * 0.15) : (sz.height * 0.5 + floatY)

                        Text(words[i])
                            .font(.system(size: (isCur ? 64 : 32) * CGFloat(s.scale), weight: isCur ? .black : .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, isCur ? 26 : 16)
                            .padding(.vertical, isCur ? 16 : 10)
                            .background(
                                isCur
                                    ? accent.opacity(0.40 + 0.20 * pulse)
                                    : Color.white.opacity(0.08),
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .stroke(isCur ? Color.white.opacity(0.85) : Color.white.opacity(0.18), lineWidth: isCur ? 2.0 : 1.0)
                            )
                            .shadow(color: isCur ? accent.opacity(0.9) : .clear, radius: 24)
                            .shadow(color: Color.black.opacity(0.6), radius: 10, y: 4)
                            .scaleEffect(isCur ? (1.15 + 0.10 * pulse) : 0.90)
                            .position(x: finalX, y: finalY)
                            .zIndex(isCur ? 20 : Double(i))
                            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: activeWordIndex)
                    }
                }
            }
        }
    }
}

// MARK: - 7. Hyperdrive 3D Warp Tunnel Theme (Sci-Fi Tunnel Perspective)
// Words and star streaks rush from deep infinite 3D perspective toward the viewer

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

    private var lineProgress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let curTime = lines[index].time
        let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : (curTime + 3.5)
        let dur = max(0.8, nextTime - curTime)
        return min(1.0, max(0.0, (pos - curTime) / dur))
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let smp = AudioReactor.shared.snapshot()
            let pulse = smp.active ? Double(smp.low) : 0.40
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)

                ZStack {
                    // 1. Radiating Hyperdrive Star Streaks
                    Canvas { c, canvasSize in
                        let cnt = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                        let streakCount = 48

                        for i in 0..<streakCount {
                            let angle = Double(i) * (360.0 / Double(streakCount)) * .pi / 180.0
                            let speed = 0.5 + Double(i % 5) * 0.15
                            let phase = (t * speed + Double(i) * 0.1).truncatingRemainder(dividingBy: 1.0)

                            let r0 = CGFloat(phase * 40.0)
                            let r1 = CGFloat(phase * (min(canvasSize.width, canvasSize.height) * 0.8))

                            let p0 = CGPoint(x: cnt.x + CGFloat(cos(angle)) * r0, y: cnt.y + CGFloat(sin(angle)) * r0)
                            let p1 = CGPoint(x: cnt.x + CGFloat(cos(angle)) * r1, y: cnt.y + CGFloat(sin(angle)) * r1)

                            var line = Path()
                            line.move(to: p0)
                            line.addLine(to: p1)

                            c.stroke(
                                line,
                                with: .color(accent.opacity(phase * (0.4 + 0.4 * pulse))),
                                lineWidth: CGFloat(0.8 + 2.5 * phase)
                            )
                        }
                    }

                    // 2. Lyrics Zooming Forward from Deep 3D Perspective
                    let zoomScale = CGFloat(0.35 + 0.85 * lineProgress)
                    let textAlpha = min(1.0, lineProgress * 3.0)

                    Text(curLine)
                        .font(.system(size: 60 * CGFloat(s.scale), weight: .black, design: .default))
                        .foregroundStyle(Color.white)
                        .shadow(color: Color.black.opacity(0.95), radius: 8, x: 0, y: 3)
                        .shadow(color: accent.opacity(0.95), radius: 28 * (1.0 + 0.25 * pulse))
                        .shadow(color: accent.opacity(0.60), radius: 60 * (1.0 + 0.35 * pulse))
                        .scaleEffect(zoomScale * (1.0 + 0.08 * pulse))
                        .opacity(textAlpha)
                        .rotation3DEffect(.degrees(Double(1.0 - lineProgress) * 15.0), axis: (x: 1, y: 0, z: 0))
                        .position(center)
                        .id(index)
                        .transition(.scale(scale: 0.2).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: index)
        }
    }
}
