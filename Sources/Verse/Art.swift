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
            // Crisp, photographic high-contrast monochrome artwork matching the video exactly
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    let driftX = sin(t * 0.12) * size.width * 0.012
                    let driftY = cos(t * 0.10) * size.height * 0.010
                    let pulse = 1.0 + 0.018 * sin(t * 0.25)

                    ZStack {
                        Color.black

                        // 1. Crystal-clear, razor-sharp photographic album artwork (Zero blur, high definition)
                        fill(art, size)
                            .grayscale(0.85)
                            .contrast(1.22)
                            .brightness(-0.02)
                            .scaleEffect(pulse)
                            .offset(x: driftX, y: driftY)

                        // 2. Soft, clean perimeter vignette (only gently shades the far outer bezel)
                        RadialGradient(
                            stops: [
                                .init(color: .clear, location: 0.55),
                                .init(color: Color.black.opacity(0.30), location: 0.82),
                                .init(color: Color.black.opacity(0.68), location: 1.0)
                            ],
                            center: .center,
                            startRadius: size.width * 0.35,
                            endRadius: max(size.width, size.height) * 0.75
                        )
                    }
                }
            } else {
                ZStack {
                    Color.black

                    fill(art, size)
                        .grayscale(0.85)
                        .contrast(1.22)
                        .brightness(-0.02)

                    RadialGradient(
                        stops: [
                            .init(color: .clear, location: 0.55),
                            .init(color: Color.black.opacity(0.30), location: 0.82),
                            .init(color: Color.black.opacity(0.68), location: 1.0)
                        ],
                        center: .center,
                        startRadius: size.width * 0.35,
                        endRadius: max(size.width, size.height) * 0.75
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
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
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
            } else {
                ZStack {
                    Color.black
                    fill(art, size)
                        .scaleEffect(1.08)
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
            if animated {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval)) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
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
            } else {
                ZStack {
                    Color.black

                    fill(art, size)
                        .blur(radius: 65)
                        .saturation(1.6)
                        .scaleEffect(1.25)
                        .opacity(0.85)

                    fill(art, size)
                        .scaleEffect(1.04)
                        .contrast(1.1)

                    RadialGradient(
                        colors: [accent.opacity(0.35), .clear],
                        center: UnitPoint(x: 0.5, y: 0.5),
                        startRadius: 40,
                        endRadius: size.width * 0.65
                    )
                    .blendMode(.plusLighter)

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
