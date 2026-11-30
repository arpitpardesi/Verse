import SwiftUI
import AppKit

enum ArtEffect: String, CaseIterable, Identifiable {
    case cinematic, aura, livingCanvas, liquidMesh, particleSwarm, prism, blur, full, kenburns, duotone, split
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cinematic: return "Cinematic (Video Style)"
        case .aura: return "Atmospheric Aura"
        case .livingCanvas: return "Living Canvas (Animated)"
        case .liquidMesh: return "Liquid Chroma Waves"
        case .particleSwarm: return "Celestial Particle Galaxy"
        case .prism: return "Prismatic Glass Refraction"
        case .blur: return "Soft Blur"
        case .full: return "Full Art"
        case .kenburns: return "Ken Burns Motion"
        case .duotone: return "Duotone"
        case .split: return "Split"
        }
    }
}

/// Used for previews when nothing is playing.
func placeholderArt(_ colors: [Color]) -> NSImage {
    let img = NSImage(size: NSSize(width: 300, height: 300))
    img.lockFocus()
    let c = colors.isEmpty ? [Color.purple, .blue, .pink] : colors
    NSGradient(colors: [NSColor(c[0]), NSColor(c[1 % c.count]), NSColor(c[2 % c.count])])?
        .draw(in: NSRect(x: 0, y: 0, width: 300, height: 300), angle: 45)
    img.unlockFocus()
    return img
}

/// Album art as a background layer, with selectable looks. Draw it over any theme background.
struct ArtBackground: View {
    let art: NSImage?
    let colors: [Color]
    let effect: String
    let dim: Double
    var animated = true

    var body: some View {
        GeometryReader { g in
            if let art { layer(art, g.size) }
        }
        .clipped()
        .allowsHitTesting(false)
    }

    func fill(_ art: NSImage, _ size: CGSize) -> some View {
        Image(nsImage: art).resizable().scaledToFill()
            .frame(width: size.width, height: size.height).clipped()
    }

    @ViewBuilder func layer(_ art: NSImage, _ size: CGSize) -> some View {
        let accent = colors.first ?? .pink
        let sec = colors.count > 1 ? colors[1] : .cyan
        let tri = colors.count > 2 ? colors[2] : .purple

        switch effect {
        case "cinematic":
            // Crisp, photographic high-contrast monochrome artwork with sweeping celestial light beam matching the video
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let driftX = sin(t * 0.08) * size.width * 0.016
                    let driftY = cos(t * 0.06) * size.height * 0.014
                    let pulse = 1.03 + 0.024 * sin(t * 0.18)
                    let beamShimmer = 0.58 + 0.22 * sin(t * 0.5)
                    let beamSway = sin(t * 0.25) * 18.0

                    ZStack {
                        Color.black

                        // 1. Crystal-clear, razor-sharp photographic album artwork (Zero blur, high definition silver gelatin)
                        fill(art, size)
                            .grayscale(0.88)
                            .contrast(1.25)
                            .brightness(-0.02)
                            .scaleEffect(pulse)
                            .offset(x: driftX, y: driftY)

                        // 2. Video-Matching Sweeping Celestial Light Beam
                        Canvas { c, sz in
                            let start = CGPoint(x: sz.width * 0.52 + beamSway, y: sz.height * 0.44 - beamSway * 0.5)
                            let end = CGPoint(x: sz.width * 0.88 + beamSway * 1.5, y: -sz.height * 0.08)
                            var beamPath = Path()
                            beamPath.move(to: start)
                            beamPath.addLine(to: end)

                            // Soft outer glow of the beam
                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 22))
                                l.stroke(
                                    beamPath,
                                    with: .linearGradient(
                                        Gradient(stops: [
                                            .init(color: .clear, location: 0.0),
                                            .init(color: Color.white.opacity(0.35 * beamShimmer), location: 0.30),
                                            .init(color: Color.white.opacity(0.70 * beamShimmer), location: 0.70),
                                            .init(color: Color.white.opacity(0.90 * beamShimmer), location: 1.0)
                                        ]),
                                        startPoint: start,
                                        endPoint: end
                                    ),
                                    lineWidth: 28
                                )
                            }

                            // Crisp radiant core of the beam
                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 6))
                                l.stroke(
                                    beamPath,
                                    with: .linearGradient(
                                        Gradient(stops: [
                                            .init(color: .clear, location: 0.0),
                                            .init(color: Color.white.opacity(0.55 * beamShimmer), location: 0.25),
                                            .init(color: Color.white.opacity(0.95 * beamShimmer), location: 0.75),
                                            .init(color: Color.white, location: 1.0)
                                        ]),
                                        startPoint: start,
                                        endPoint: end
                                    ),
                                    lineWidth: 10
                                )
                            }
                        }
                        .blendMode(.plusLighter)

                        // 3. Soft, clean perimeter vignette (preserves edge contrast)
                        RadialGradient(
                            stops: [
                                .init(color: .clear, location: 0.50),
                                .init(color: Color.black.opacity(0.32), location: 0.80),
                                .init(color: Color.black.opacity(0.72), location: 1.0)
                            ],
                            center: .center,
                            startRadius: size.width * 0.32,
                            endRadius: max(size.width, size.height) * 0.76
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black

                    fill(art, size)
                        .grayscale(0.88)
                        .contrast(1.25)
                        .brightness(-0.02)

                    Canvas { c, sz in
                        let start = CGPoint(x: sz.width * 0.52, y: sz.height * 0.44)
                        let end = CGPoint(x: sz.width * 0.88, y: -sz.height * 0.08)
                        var beamPath = Path()
                        beamPath.move(to: start)
                        beamPath.addLine(to: end)

                        c.drawLayer { l in
                            l.addFilter(.blur(radius: 20))
                            l.stroke(
                                beamPath,
                                with: .linearGradient(
                                    Gradient(stops: [
                                        .init(color: .clear, location: 0.0),
                                        .init(color: Color.white.opacity(0.35), location: 0.30),
                                        .init(color: Color.white.opacity(0.70), location: 0.70),
                                        .init(color: Color.white.opacity(0.90), location: 1.0)
                                    ]),
                                    startPoint: start,
                                    endPoint: end
                                ),
                                lineWidth: 24
                            )
                        }
                    }
                    .blendMode(.plusLighter)

                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.50),
                            .init(color: Color.black.opacity(0.32), location: 0.80),
                            .init(color: Color.black.opacity(0.72), location: 1.0)
                        ],
                        center: .center,
                        startRadius: size.width * 0.32,
                        endRadius: max(size.width, size.height) * 0.76
                    )
                }
            }

        case "livingCanvas":
            // Full-bleed edge-to-edge living album artwork brought dynamically to life with 2.5D cinematic camera drift,
            // audio-reactive zoom breathing, gyroscopic 3D perspective, volumetric celestial light rays, and cosmic stardust embers.
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let snap = AudioReactor.shared.snapshot()
                    let pulse = snap.active ? (snap.transient * 0.85 + snap.low * 0.45) : (0.5 + 0.5 * sin(t * 3.0))
                    let bump = CGFloat(min(0.06, 0.045 * pulse))

                    // 2.5D Cinematic camera coordinates
                    let panX = CGFloat(sin(t * 0.16)) * 28.0
                    let panY = CGFloat(cos(t * 0.12)) * 18.0
                    let camScale = 1.08 + 0.035 * CGFloat(sin(t * 0.22)) + bump * 1.8
                    let pitchDeg = sin(t * 0.18) * 3.2
                    let yawDeg = cos(t * 0.14) * 3.8

                    ZStack {
                        Color.black

                        // 1. Deep diffused atmospheric color halo
                        fill(art, size)
                            .blur(radius: 80)
                            .saturation(1.75)
                            .scaleEffect(1.25)
                            .opacity(0.65)

                        // 2. Full-Bleed 2.5D Living Album Artwork
                        fill(art, size)
                            .scaleEffect(camScale)
                            .offset(x: panX, y: panY)
                            .rotation3DEffect(
                                .degrees(pitchDeg),
                                axis: (x: 1.0, y: 0.0, z: 0.0),
                                perspective: 0.45
                            )
                            .rotation3DEffect(
                                .degrees(yawDeg),
                                axis: (x: 0.0, y: 1.0, z: 0.0),
                                perspective: 0.45
                            )
                            .contrast(1.08)
                            .saturation(1.10)

                        // 3. Volumetric Sweeping Starlight Ray (60 FPS shimmer cutting across highlights)
                        Canvas { c, sz in
                            let beamAngle = t * 0.20
                            let startX = sz.width * 0.48 + CGFloat(sin(beamAngle)) * sz.width * 0.22
                            let startY = sz.height * 0.40 - CGFloat(cos(beamAngle)) * sz.height * 0.15
                            let endX = sz.width * 0.90 + CGFloat(sin(beamAngle * 1.2)) * sz.width * 0.15
                            let endY = -sz.height * 0.10

                            var beam = Path()
                            beam.move(to: CGPoint(x: startX, y: startY))
                            beam.addLine(to: CGPoint(x: endX, y: endY))

                            let shimmer = 0.55 + 0.25 * sin(t * 0.7) + 0.20 * Double(pulse)
                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 26))
                                l.stroke(
                                    beam,
                                    with: .linearGradient(
                                        Gradient(stops: [
                                            .init(color: .clear, location: 0.0),
                                            .init(color: accent.opacity(0.35 * shimmer), location: 0.35),
                                            .init(color: Color.white.opacity(0.75 * shimmer), location: 0.75),
                                            .init(color: Color.white.opacity(0.95 * shimmer), location: 1.0)
                                        ]),
                                        startPoint: CGPoint(x: startX, y: startY),
                                        endPoint: CGPoint(x: endX, y: endY)
                                    ),
                                    lineWidth: 32
                                )
                            }
                        }
                        .blendMode(.plusLighter)

                        // 4. Expanding Acoustic Shockwave Ripples on beat
                        if pulse > 0.25 {
                            ForEach(0..<2, id: \.self) { ring in
                                let ringAge = (t * 1.1 + Double(ring) * 0.5).truncatingRemainder(dividingBy: 1.0)
                                let ringR = min(size.width, size.height) * 0.35 + CGFloat(ringAge) * (min(size.width, size.height) * 0.45)
                                Circle()
                                    .stroke(
                                        accent.opacity(max(0, 1.0 - ringAge) * 0.45),
                                        lineWidth: 1.8
                                    )
                                    .frame(width: ringR * 2, height: ringR * 2)
                                    .scaleEffect(1.0 + bump)
                            }
                        }

                        // 5. Floating Cosmic Stardust Embers Mapped to Album Palette
                        Canvas { c, sz in
                            for i in 0..<36 {
                                let id = Double(i)
                                let spd = 0.22 + 0.18 * Double((i * 13) % 10) / 10.0
                                let x = (sin(t * spd + id * 1.7) * 0.46 + 0.5) * sz.width
                                let y = (cos(t * spd * 0.8 + id * 2.3) * 0.44 + 0.5) * sz.height
                                let tw = 0.3 + 0.7 * (0.5 + 0.5 * sin(t * 2.5 + id))
                                let r = CGFloat(1.8 + 2.8 * tw)
                                let colr = colors.isEmpty ? Color.cyan : colors[i % colors.count]
                                c.fill(
                                    Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                    with: .color(colr.opacity(tw * 0.75))
                                )
                            }
                        }

                        // 6. Contrast-Preserving Deep Peripheral Vignette
                        RadialGradient(
                            stops: [
                                .init(color: .clear, location: 0.42),
                                .init(color: Color.black.opacity(dim * 0.55), location: 0.72),
                                .init(color: Color.black.opacity(min(1.0, dim * 1.4)), location: 1.0)
                            ],
                            center: .center,
                            startRadius: min(size.width, size.height) * 0.30,
                            endRadius: max(size.width, size.height) * 0.75
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size)
                        .scaleEffect(1.08)
                        .contrast(1.08)
                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.42),
                            .init(color: Color.black.opacity(dim * 0.55), location: 0.72),
                            .init(color: Color.black.opacity(min(1.0, dim * 1.4)), location: 1.0)
                        ],
                        center: .center,
                        startRadius: min(size.width, size.height) * 0.30,
                        endRadius: max(size.width, size.height) * 0.75
                    )
                }
            }

        case "liquidMesh":
            // Undulating turbulent 3D liquid fluid color mesh created from dominant artwork colors
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let snap = AudioReactor.shared.snapshot()
                    let pulse = snap.active ? (snap.transient * 0.8 + snap.low * 0.4) : (0.5 + 0.5 * sin(t * 2.5))

                    ZStack {
                        Color.black

                        // Liquid Chroma Wave Canvas
                        Canvas { c, sz in
                            let w = sz.width, h = sz.height
                            // Layer 1: Dominant Primary Swirl
                            var path1 = Path()
                            path1.move(to: CGPoint(x: 0, y: h))
                            var x: CGFloat = 0
                            while x <= w + 20 {
                                let u = Double(x) / Double(w)
                                let wave = sin(u * .pi * 3.0 + t * 0.75) * 0.6 + cos(u * .pi * 5.0 - t * 0.5) * 0.4
                                let y = h * 0.55 + CGFloat(wave) * (h * 0.22 + CGFloat(pulse) * 45)
                                path1.addLine(to: CGPoint(x: x, y: y))
                                x += 20
                            }
                            path1.addLine(to: CGPoint(x: w, y: h))
                            path1.closeSubpath()

                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 55))
                                l.fill(path1, with: .linearGradient(
                                    Gradient(colors: [accent.opacity(0.80), sec.opacity(0.40), Color.clear]),
                                    startPoint: CGPoint(x: 0, y: h * 0.4),
                                    endPoint: CGPoint(x: w, y: h)
                                ))
                            }

                            // Layer 2: Counter-Rotating Secondary Wave
                            var path2 = Path()
                            path2.move(to: CGPoint.zero)
                            x = 0
                            while x <= w + 20 {
                                let u = Double(x) / Double(w)
                                let wave = cos(u * .pi * 3.2 - t * 0.65) * 0.5 + sin(u * .pi * 6.0 + t * 0.8) * 0.5
                                let y = h * 0.45 + CGFloat(wave) * (h * 0.20 + CGFloat(pulse) * 40)
                                path2.addLine(to: CGPoint(x: x, y: y))
                                x += 20
                            }
                            path2.addLine(to: CGPoint(x: w, y: 0))
                            path2.closeSubpath()

                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 60))
                                l.fill(path2, with: .linearGradient(
                                    Gradient(colors: [tri.opacity(0.75), accent.opacity(0.35), Color.clear]),
                                    startPoint: CGPoint(x: w, y: 0),
                                    endPoint: CGPoint(x: 0, y: h * 0.6)
                                ))
                            }
                        }

                        // Saturated diffused artwork overlay
                        fill(art, size)
                            .blur(radius: 70)
                            .saturation(1.75)
                            .scaleEffect(1.15)
                            .opacity(0.55)

                        // Ambient light wash
                        RadialGradient(
                            colors: [accent.opacity(0.32 + 0.18 * pulse), .clear],
                            center: .center,
                            startRadius: 80,
                            endRadius: size.width * 0.65
                        )
                        .blendMode(.plusLighter)

                        // Vignette
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.7), Color.black.opacity(min(1.0, dim * 1.5))],
                            center: .center,
                            startRadius: size.width * 0.25,
                            endRadius: max(size.width, size.height) * 0.72
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).blur(radius: 70).saturation(1.75).scaleEffect(1.15).opacity(0.55)
                    RadialGradient(
                        colors: [accent.opacity(0.32), .clear],
                        center: .center,
                        startRadius: 80,
                        endRadius: size.width * 0.65
                    )
                    .blendMode(.plusLighter)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.7), Color.black.opacity(min(1.0, dim * 1.5))],
                        center: .center,
                        startRadius: size.width * 0.25,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        case "particleSwarm":
            // Swirling living celestial galaxy of 128 starlight particles mapped to album artwork colors
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let snap = AudioReactor.shared.snapshot()
                    let pulse = snap.active ? (snap.transient * 0.9 + snap.low * 0.45) : (0.5 + 0.5 * sin(t * 3.0))

                    ZStack {
                        Color.black

                        // Saturated core haze
                        fill(art, size)
                            .blur(radius: 80)
                            .saturation(1.6)
                            .opacity(0.40)
                            .scaleEffect(1.15)

                        Canvas { c, sz in
                            let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                            let maxR = min(sz.width, sz.height) * 0.48
                            let count = 128

                            for i in 0..<count {
                                let id = Double(i)
                                let u = id / Double(count)
                                let baseR = (0.12 + 0.88 * sqrt(u)) * maxR
                                let r = baseR + CGFloat(pulse) * 45.0 * CGFloat(1.0 - u)
                                let spd = (0.18 + 0.35 * (1.0 - u)) * (i % 2 == 0 ? 1.0 : -0.7)
                                let angle = id * 137.5 * .pi / 180.0 + t * spd

                                let pt = CGPoint(
                                    x: center.x + cos(angle) * r,
                                    y: center.y + sin(angle) * r * 0.78
                                )

                                let tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 2.8 + id * 1.9))
                                let ptSize: CGFloat = (i % 5 == 0) ? (3.5 + 2.5 * CGFloat(tw)) : (1.6 + 1.4 * CGFloat(tw))
                                let colr = colors.isEmpty ? Color.cyan : colors[i % colors.count]

                                c.fill(
                                    Path(ellipseIn: CGRect(x: pt.x - ptSize * 0.5, y: pt.y - ptSize * 0.5, width: ptSize, height: ptSize)),
                                    with: .color(colr.opacity(tw * 0.85))
                                )

                                if i % 8 == 0 {
                                    let flareLen = ptSize * 2.4
                                    var star = Path()
                                    star.move(to: CGPoint(x: pt.x - flareLen, y: pt.y)); star.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y))
                                    star.move(to: CGPoint(x: pt.x, y: pt.y - flareLen)); star.addLine(to: CGPoint(x: pt.x, y: pt.y + flareLen))
                                    c.stroke(star, with: .color(Color.white.opacity(tw * 0.75)), lineWidth: 1.0)
                                }
                            }
                        }

                        // Central gravitational bloom
                        RadialGradient(
                            colors: [accent.opacity(0.35 + 0.20 * pulse), .clear],
                            center: .center,
                            startRadius: 40,
                            endRadius: size.width * 0.55
                        )
                        .blendMode(.plusLighter)

                        // Vignette
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.5))],
                            center: .center,
                            startRadius: size.width * 0.25,
                            endRadius: max(size.width, size.height) * 0.72
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).blur(radius: 80).saturation(1.6).opacity(0.40).scaleEffect(1.15)
                    RadialGradient(
                        colors: [accent.opacity(0.35), .clear],
                        center: .center,
                        startRadius: 40,
                        endRadius: size.width * 0.55
                    )
                    .blendMode(.plusLighter)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.5))],
                        center: .center,
                        startRadius: size.width * 0.25,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        case "prism":
            // Prismatic glass refraction: chromatic aberration split layers, rotating diamond facets & rainbow specular sweeps
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let snap = AudioReactor.shared.snapshot()
                    let pulse = snap.active ? (snap.transient * 0.8 + snap.low * 0.4) : (0.5 + 0.5 * sin(t * 3.0))
                    let caX = CGFloat(sin(t * 0.4) * 6.0)
                    let caY = CGFloat(cos(t * 0.35) * 4.5)
                    let sweepAngle = (t * 24.0).truncatingRemainder(dividingBy: 360.0)

                    ZStack {
                        Color.black

                        // Chromatic aberration RGB split layers
                        fill(art, size)
                            .offset(x: -caX, y: -caY)
                            .colorMultiply(Color(red: 1.0, green: 0.25, blue: 0.25))
                            .opacity(0.45)
                            .blendMode(.screen)

                        fill(art, size)
                            .offset(x: caX, y: caY)
                            .colorMultiply(Color(red: 0.25, green: 0.40, blue: 1.0))
                            .opacity(0.45)
                            .blendMode(.screen)

                        // Central crisp artwork
                        fill(art, size)
                            .contrast(1.15)
                            .opacity(0.75)

                        // Prismatic Rainbow Specular Sweep
                        Canvas { c, sz in
                            let sweepCenter = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                            let sweepGrad = GraphicsContext.Shading.conicGradient(
                                Gradient(colors: [
                                    Color.red.opacity(0.18),
                                    Color.orange.opacity(0.25),
                                    Color.yellow.opacity(0.35),
                                    Color.green.opacity(0.30),
                                    Color.cyan.opacity(0.38),
                                    Color.blue.opacity(0.28),
                                    Color.purple.opacity(0.22),
                                    Color.red.opacity(0.18)
                                ]),
                                center: sweepCenter,
                                angle: .degrees(sweepAngle)
                            )
                            c.drawLayer { l in
                                l.addFilter(.blur(radius: 40))
                                l.fill(Path(CGRect(origin: .zero, size: sz)), with: sweepGrad)
                            }
                        }
                        .blendMode(.plusLighter)

                        // Crystalline facet highlights
                        Canvas { c, sz in
                            let fSize: CGFloat = min(sz.width, sz.height) * 0.28
                            let centers = [
                                CGPoint(x: sz.width * 0.35, y: sz.height * 0.40),
                                CGPoint(x: sz.width * 0.65, y: sz.height * 0.60),
                                CGPoint(x: sz.width * 0.50, y: sz.height * 0.50)
                            ]
                            for cpt in centers {
                                var diamond = Path()
                                diamond.move(to: CGPoint(x: cpt.x, y: cpt.y - fSize * 0.5))
                                diamond.addLine(to: CGPoint(x: cpt.x + fSize * 0.5, y: cpt.y))
                                diamond.addLine(to: CGPoint(x: cpt.x, y: cpt.y + fSize * 0.5))
                                diamond.addLine(to: CGPoint(x: cpt.x - fSize * 0.5, y: cpt.y))
                                diamond.closeSubpath()

                                c.stroke(diamond, with: .color(Color.white.opacity(0.12 + 0.08 * pulse)), lineWidth: 1.2)
                            }
                        }

                        // Vignette
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.70), Color.black.opacity(min(1.0, dim * 1.5))],
                            center: .center,
                            startRadius: size.width * 0.25,
                            endRadius: max(size.width, size.height) * 0.72
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).contrast(1.15).opacity(0.75)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.70), Color.black.opacity(min(1.0, dim * 1.5))],
                        center: .center,
                        startRadius: size.width * 0.25,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        case "blur":
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let waveX = sin(t * 0.22) * 20
                    let waveY = cos(t * 0.18) * 15
                    let scale = 1.15 + 0.04 * sin(t * 0.3)
                    ZStack {
                        Color.black
                        fill(art, size)
                            .blur(radius: 65)
                            .saturation(1.55)
                            .scaleEffect(scale)
                            .offset(x: waveX, y: waveY)
                        Color.black.opacity(dim)
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).blur(radius: 65).saturation(1.55).scaleEffect(1.15)
                    Color.black.opacity(dim)
                }
            }

        case "full":
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let scale = 1.02 + 0.02 * sin(t * 0.16)
                    let driftX = sin(t * 0.07) * 12
                    ZStack {
                        Color.black
                        fill(art, size)
                            .contrast(1.10)
                            .scaleEffect(scale)
                            .offset(x: driftX)
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.7), Color.black.opacity(min(1.0, dim * 1.4))],
                            center: .center,
                            startRadius: size.width * 0.28,
                            endRadius: max(size.width, size.height) * 0.72
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).contrast(1.10)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.7), Color.black.opacity(min(1.0, dim * 1.4))],
                        center: .center,
                        startRadius: size.width * 0.28,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        case "duotone":
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let scale = 1.03 + 0.02 * sin(t * 0.2)
                    ZStack {
                        Color.black
                        fill(art, size)
                            .saturation(0)
                            .contrast(1.30)
                            .colorMultiply(accent)
                            .scaleEffect(scale)
                        Color.black.opacity(dim * 0.75)
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim)],
                            center: .center,
                            startRadius: size.width * 0.3,
                            endRadius: max(size.width, size.height) * 0.7
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size).saturation(0).contrast(1.30).colorMultiply(accent)
                    Color.black.opacity(dim * 0.75)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim)],
                        center: .center,
                        startRadius: size.width * 0.3,
                        endRadius: max(size.width, size.height) * 0.7
                    )
                }
            }

        case "split":
            ZStack(alignment: .leading) {
                Color.black
                fill(art, CGSize(width: size.width * 0.65, height: size.height))
                    .mask(LinearGradient(colors: [.black, .black.opacity(0.8), .clear], startPoint: .leading, endPoint: .trailing))
                    .frame(width: size.width, alignment: .leading)
                Color.black.opacity(dim * 0.5)
            }

        case "kenburns":
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let scale = 1.09 + 0.07 * CGFloat(sin(t / 7.0))
                    let offsetX = CGFloat(sin(t / 10.0)) * size.width * 0.04
                    let offsetY = CGFloat(cos(t / 8.0)) * size.height * 0.04
                    ZStack {
                        Color.black
                        fill(art, size)
                            .scaleEffect(scale)
                            .offset(x: offsetX, y: offsetY)
                            .contrast(1.15)
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.5))],
                            center: .center,
                            startRadius: size.width * 0.3,
                            endRadius: max(size.width, size.height) * 0.72
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black
                    fill(art, size)
                        .scaleEffect(1.09)
                        .contrast(1.15)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.5))],
                        center: .center,
                        startRadius: size.width * 0.3,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        default: // aura - multi-layered chromatic breathing waves
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let driftX1 = sin(t * 0.20) * size.width * 0.04
                    let driftY1 = cos(t * 0.25) * size.height * 0.03
                    let driftX2 = cos(t * 0.16) * size.width * 0.035
                    let driftY2 = sin(t * 0.22) * size.height * 0.04
                    let pulse = 1.0 + 0.05 * sin(t * 0.45)

                    ZStack {
                        Color.black

                        // Primary color bloom
                        Circle()
                            .fill(accent.opacity(0.65))
                            .frame(width: size.width * 0.75, height: size.width * 0.75)
                            .blur(radius: 85)
                            .offset(x: driftX1 - size.width * 0.15, y: driftY1 - size.height * 0.10)
                            .scaleEffect(pulse)

                        // Secondary color bloom
                        Circle()
                            .fill(sec.opacity(0.55))
                            .frame(width: size.width * 0.70, height: size.width * 0.70)
                            .blur(radius: 90)
                            .offset(x: driftX2 + size.width * 0.18, y: driftY2 + size.height * 0.12)
                            .scaleEffect(1.0 + 0.04 * cos(t * 0.4))

                        // Tertiary deep color bloom
                        Circle()
                            .fill(tri.opacity(0.45))
                            .frame(width: size.width * 0.65, height: size.width * 0.65)
                            .blur(radius: 80)
                            .offset(x: -driftX2 * 0.8, y: -driftY1 * 0.8)

                        // Diffuse saturated color bloom from actual artwork
                        fill(art, size)
                            .blur(radius: 70)
                            .saturation(1.7)
                            .scaleEffect(1.22 * pulse)
                            .opacity(0.75)

                        // Sharp foreground art with soft atmospheric depth
                        fill(art, size)
                            .scaleEffect(1.04)
                            .contrast(1.12)
                            .shadow(color: Color.black.opacity(0.6), radius: 30)

                        // Ambient light wash
                        RadialGradient(
                            colors: [accent.opacity(0.28), .clear],
                            center: UnitPoint(x: 0.5 + 0.08 * sin(t * 0.3), y: 0.5 + 0.08 * cos(t * 0.35)),
                            startRadius: 50,
                            endRadius: size.width * 0.65
                        )
                        .blendMode(.plusLighter)

                        // Contrast Vignette
                        RadialGradient(
                            colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.6))],
                            center: .center,
                            startRadius: size.width * 0.25,
                            endRadius: max(size.width, size.height) * 0.68
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black

                    fill(art, size)
                        .blur(radius: 70)
                        .saturation(1.7)
                        .scaleEffect(1.22)
                        .opacity(0.75)

                    fill(art, size)
                        .scaleEffect(1.04)
                        .contrast(1.12)

                    RadialGradient(
                        colors: [accent.opacity(0.30), .clear],
                        center: UnitPoint(x: 0.5, y: 0.5),
                        startRadius: 50,
                        endRadius: size.width * 0.65
                    )
                    .blendMode(.plusLighter)

                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.75), Color.black.opacity(min(1.0, dim * 1.6))],
                        center: .center,
                        startRadius: size.width * 0.25,
                        endRadius: max(size.width, size.height) * 0.68
                    )
                }
            }
        }
    }
}
