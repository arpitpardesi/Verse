import SwiftUI
import AppKit

enum ArtEffect: String, CaseIterable, Identifiable {
    case cinematic, aura, blur, full, kenburns, duotone, split
    var id: String { rawValue }
    var title: String {
        switch self {
        case .cinematic: return "Cinematic (Video Style)"
        case .aura: return "Atmospheric Aura"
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
