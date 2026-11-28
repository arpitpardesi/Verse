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
        switch effect {
        case "cinematic":
            // The video's exact silver-monochrome high-contrast atmospheric treatment
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated)) { ctx in
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let driftX = sin(t * 0.18) * size.width * 0.02
                let driftY = cos(t * 0.14) * size.height * 0.015
                let pulse = 1.0 + 0.025 * sin(t * 0.35)

                ZStack {
                    Color.black

                    // High-contrast silver monochrome artwork
                    fill(art, size)
                        .grayscale(0.92)
                        .contrast(1.28)
                        .brightness(-0.06)
                        .scaleEffect(pulse)
                        .offset(x: driftX, y: driftY)
                        .blur(radius: 0.5)

                    // Atmospheric volumetric light mist breathing across artwork
                    Canvas { c, canvasSize in
                        let smoke = CGPoint(
                            x: canvasSize.width * (0.50 + 0.12 * sin(t * 0.25)),
                            y: canvasSize.height * (0.45 + 0.08 * cos(t * 0.35))
                        )
                        c.drawLayer { l in
                            l.addFilter(.blur(radius: 70))
                            l.fill(
                                Path(ellipseIn: CGRect(x: smoke.x - 240, y: smoke.y - 200, width: 480, height: 400)),
                                with: .radialGradient(
                                    Gradient(colors: [Color.white.opacity(0.18 + 0.06 * sin(t * 0.5)), Color.clear]),
                                    center: smoke,
                                    startRadius: 20,
                                    endRadius: 260
                                )
                            )
                        }
                    }
                    .blendMode(.plusLighter)

                    // Ethereal ambient illumination glow centered in upper quadrant
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.16 + 0.05 * sin(t * 0.4)),
                            Color.clear
                        ],
                        center: UnitPoint(x: 0.70, y: 0.20),
                        startRadius: 30,
                        endRadius: size.width * 0.65
                    )
                    .blendMode(.plusLighter)

                    // Subtle chromatic wash
                    LinearGradient(
                        colors: [
                            accent.opacity(0.10),
                            Color.clear,
                            accent.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .blendMode(.colorDodge)

                    // Deep cinematic edge vignette
                    RadialGradient(
                        colors: [
                            Color.clear,
                            Color.black.opacity(dim * 0.7),
                            Color.black.opacity(min(1.0, dim * 1.5))
                        ],
                        center: .center,
                        startRadius: size.width * 0.28,
                        endRadius: max(size.width, size.height) * 0.70
                    )
                }
            }

        case "blur":
            ZStack {
                Color.black
                fill(art, size).blur(radius: 55).saturation(1.4).scaleEffect(1.1)
                Color.black.opacity(dim)
            }

        case "full":
            ZStack {
                Color.black
                fill(art, size).contrast(1.08)
                RadialGradient(
                    colors: [Color.clear, Color.black.opacity(dim * 0.7), Color.black.opacity(min(1.0, dim * 1.4))],
                    center: .center,
                    startRadius: size.width * 0.28,
                    endRadius: max(size.width, size.height) * 0.72
                )
            }

        case "duotone":
            ZStack {
                Color.black
                fill(art, size).saturation(0).contrast(1.25).colorMultiply(accent)
                Color.black.opacity(dim * 0.8)
                RadialGradient(
                    colors: [Color.clear, Color.black.opacity(dim)],
                    center: .center,
                    startRadius: size.width * 0.3,
                    endRadius: max(size.width, size.height) * 0.7
                )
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
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated)) { ctx in
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let scale = 1.08 + 0.06 * CGFloat(sin(t / 8.0))
                let offsetX = CGFloat(sin(t / 11.0)) * size.width * 0.035
                let offsetY = CGFloat(cos(t / 9.0)) * size.height * 0.035
                ZStack {
                    Color.black
                    fill(art, size)
                        .scaleEffect(scale)
                        .offset(x: offsetX, y: offsetY)
                        .contrast(1.12)
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.8), Color.black.opacity(min(1.0, dim * 1.5))],
                        center: .center,
                        startRadius: size.width * 0.3,
                        endRadius: max(size.width, size.height) * 0.72
                    )
                }
            }

        default: // aura
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated)) { ctx in
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let driftX = sin(t * 0.2) * size.width * 0.03
                let driftY = cos(t * 0.25) * size.height * 0.03
                let pulse = 1.0 + 0.04 * sin(t * 0.5)

                ZStack {
                    Color.black

                    // Diffuse saturated color bloom behind art
                    fill(art, size)
                        .blur(radius: 65)
                        .saturation(1.6)
                        .scaleEffect(1.25 * pulse)
                        .offset(x: driftX, y: driftY)
                        .opacity(0.85)

                    // Crisp foreground art with soft edge vignette
                    fill(art, size)
                        .scaleEffect(1.04)
                        .contrast(1.1)

                    // Ambient color wash
                    RadialGradient(
                        colors: [accent.opacity(0.35), .clear],
                        center: UnitPoint(x: 0.5 + 0.1 * sin(t * 0.3), y: 0.5 + 0.1 * cos(t * 0.4)),
                        startRadius: 40,
                        endRadius: size.width * 0.65
                    )
                    .blendMode(.plusLighter)

                    // Vignette
                    RadialGradient(
                        colors: [Color.clear, Color.black.opacity(dim * 0.8), Color.black.opacity(min(1.0, dim * 1.6))],
                        center: .center,
                        startRadius: size.width * 0.25,
                        endRadius: max(size.width, size.height) * 0.68
                    )
                }
            }
        }
    }
}
