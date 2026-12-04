import SwiftUI

/// Text whose colour "fills" left-to-right as the line is sung.
struct FillText: View {
    let text: String
    let p: Double
    let on: Color
    let off: Color
    var body: some View {
        Text(text).foregroundStyle(LinearGradient(
            stops: [.init(color: on, location: p), .init(color: off, location: min(1, p + 0.001))],
            startPoint: .leading, endPoint: .trailing))
    }
}

struct StarField: View {
    var tint: Color = .purple
    var secondary: Color = .blue
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, size in
                let bgRect = CGRect(origin: .zero, size: size)
                let spaceGrad = Gradient(stops: [
                    .init(color: Color(red: 0.03, green: 0.04, blue: 0.10), location: 0),
                    .init(color: Color(red: 0.015, green: 0.015, blue: 0.05), location: 0.65),
                    .init(color: Color(red: 0.008, green: 0.008, blue: 0.025), location: 1.0)
                ])
                c.fill(Path(bgRect), with: .linearGradient(spaceGrad, startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))

                let neb1X = size.width * (0.35 + 0.16 * sin(t * 0.14))
                let neb1Y = size.height * (0.45 + 0.14 * cos(t * 0.11))
                let r1 = max(size.width, size.height) * (0.46 + 0.06 * lv.low)
                c.fill(Path(ellipseIn: CGRect(x: neb1X - r1, y: neb1Y - r1, width: r1 * 2, height: r1 * 2)),
                       with: .radialGradient(Gradient(colors: [tint.opacity(0.20 + 0.08 * lv.low), .clear]),
                                             center: CGPoint(x: neb1X, y: neb1Y), startRadius: 0, endRadius: r1))

                let neb2X = size.width * (0.68 + 0.14 * cos(t * 0.16))
                let neb2Y = size.height * (0.58 + 0.12 * sin(t * 0.13))
                let r2 = max(size.width, size.height) * (0.42 + 0.05 * lv.mid)
                c.fill(Path(ellipseIn: CGRect(x: neb2X - r2, y: neb2Y - r2, width: r2 * 2, height: r2 * 2)),
                       with: .radialGradient(Gradient(colors: [secondary.opacity(0.16 + 0.06 * lv.mid), .clear]),
                                             center: CGPoint(x: neb2X, y: neb2Y), startRadius: 0, endRadius: r2))

                for i in 0..<120 {
                    let driftSpeed = (i % 3 == 0) ? 0.004 : ((i % 3 == 1) ? 0.002 : 0.001)
                    let a = (Double((i * 7919) % 1000) / 1000.0 + (animated ? t * driftSpeed : 0)).truncatingRemainder(dividingBy: 1.0)
                    let b = Double((i * 104729) % 997) / 997.0
                    let speed = 0.6 + 1.4 * Double((i * 31) % 100) / 100.0
                    let phase = Double((i * 53) % 100) / 100.0 * .pi * 2
                    let tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * speed + phase))

                    let tier = i % 10
                    let r: CGFloat
                    let starColor: Color
                    if tier == 0 {
                        r = 2.4 + CGFloat(lv.high * 0.8)
                        starColor = (i % 3 == 0 ? tint : Color.white)
                        let center = CGPoint(x: a * size.width, y: b * size.height)
                        let glowR = r * 3.6 * CGFloat(tw)
                        c.fill(Path(ellipseIn: CGRect(x: center.x - glowR, y: center.y - glowR, width: glowR * 2, height: glowR * 2)),
                               with: .radialGradient(Gradient(colors: [starColor.opacity(0.38 * tw), .clear]),
                                                     center: center, startRadius: 0, endRadius: glowR))
                    } else if tier < 4 {
                        r = 1.6
                        starColor = (i % 4 == 0 ? secondary : Color.white)
                    } else {
                        r = 0.95
                        starColor = Color(white: 0.92)
                    }

                    let rect = CGRect(x: a * size.width - r, y: b * size.height - r, width: r * 2, height: r * 2)
                    c.fill(Path(ellipseIn: rect), with: .color(starColor.opacity(tw)))
                }

                let meteorCycle = t.truncatingRemainder(dividingBy: 9.0)
                if animated && meteorCycle < 0.85 {
                    let mp = meteorCycle / 0.85
                    let lane = Int(t / 9.0) % 3
                    let startYFrac = 0.08 + Double(lane) * 0.14
                    let sx = size.width * 0.12 + (size.width * 0.76) * CGFloat(mp)
                    let sy = size.height * CGFloat(startYFrac) + (size.height * 0.36) * CGFloat(mp)
                    let trailLen: CGFloat = 95.0
                    let tailX = sx - trailLen * 0.85
                    let tailY = sy - trailLen * 0.53
                    var meteorPath = Path()
                    meteorPath.move(to: CGPoint(x: tailX, y: tailY))
                    meteorPath.addLine(to: CGPoint(x: sx, y: sy))
                    c.stroke(meteorPath,
                             with: .linearGradient(Gradient(colors: [.clear, Color.white.opacity(Double(1.0 - mp * 0.4))]),
                                                   startPoint: CGPoint(x: tailX, y: tailY),
                                                   endPoint: CGPoint(x: sx, y: sy)),
                             lineWidth: 1.6)
                    c.fill(Path(ellipseIn: CGRect(x: sx - 2.2, y: sy - 2.2, width: 4.4, height: 4.4)),
                           with: .color(Color.white.opacity(Double(1.0 - mp * 0.5))))
                }
            }
        }
    }
}

struct CyberpunkBackground: View {
    var animated: Bool = true
    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.032, green: 0.038, blue: 0.058)))

                let grid: CGFloat = max(28, min(48, sz.width * 0.04))
                let scrollX = CGFloat((t * 18).truncatingRemainder(dividingBy: Double(grid)))
                let scrollY = CGFloat((t * 18).truncatingRemainder(dividingBy: Double(grid)))
                var x: CGFloat = scrollX
                while x <= sz.width {
                    var p = Path(); p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: sz.height))
                    c.stroke(p, with: .color(Color(red: 0.0, green: 0.9, blue: 1.0).opacity(0.05 + 0.04 * lv.mid)), lineWidth: 1)
                    x += grid
                }
                var y: CGFloat = scrollY
                while y <= sz.height {
                    var p = Path(); p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: sz.width, y: y))
                    c.stroke(p, with: .color(Color(red: 0.0, green: 0.9, blue: 1.0).opacity(0.05 + 0.04 * lv.mid)), lineWidth: 1)
                    y += grid
                }

                let scanY = (t * 95).truncatingRemainder(dividingBy: max(1, Double(sz.height)))
                var scanPath = Path()
                scanPath.move(to: CGPoint(x: 0, y: scanY))
                scanPath.addLine(to: CGPoint(x: sz.width, y: scanY))
                c.stroke(scanPath, with: .color(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.24 + 0.18 * lv.low)), lineWidth: 2.0)

                let bLen: CGFloat = min(24, min(sz.width, sz.height) * 0.14)
                let pad: CGFloat = min(18, min(sz.width, sz.height) * 0.08)
                for pt in [CGPoint(x: pad, y: pad), CGPoint(x: sz.width - pad, y: pad), CGPoint(x: pad, y: sz.height - pad), CGPoint(x: sz.width - pad, y: sz.height - pad)] {
                    var b = Path()
                    let dx: CGFloat = pt.x < sz.width * 0.5 ? bLen : -bLen
                    let dy: CGFloat = pt.y < sz.height * 0.5 ? bLen : -bLen
                    b.move(to: CGPoint(x: pt.x, y: pt.y + dy))
                    b.addLine(to: pt)
                    b.addLine(to: CGPoint(x: pt.x + dx, y: pt.y))
                    c.stroke(b, with: .color(Color(red: 1.0, green: 0.0, blue: 0.42).opacity(0.65)), lineWidth: 1.6)
                }
            }
        }
    }
}

struct QuantumBackground: View {
    var tint: Color = .purple
    var secondary: Color = .blue
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.02, green: 0.025, blue: 0.05)))

                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let baseR = min(sz.width, sz.height) * (0.44 + 0.04 * CGFloat(lv.low))

                for i in 0..<4 {
                    let angle = t * (0.32 + Double(i) * 0.14) * (i % 2 == 0 ? 1 : -1)
                    let scaleX = 1.15 - Double(i) * 0.16
                    let scaleY = 0.34 + Double(i) * 0.15

                    c.drawLayer { l in
                        l.translateBy(x: center.x, y: center.y)
                        l.rotate(by: .radians(angle + Double(i) * .pi / 4))
                        let rect = CGRect(x: -baseR * scaleX, y: -baseR * scaleY, width: baseR * 2 * scaleX, height: baseR * 2 * scaleY)
                        let ringColor = (i == 0 ? tint : (i == 1 ? secondary : (i == 2 ? Color.cyan : Color.white))).opacity(0.28 + 0.15 * lv.mid)
                        l.stroke(Path(ellipseIn: rect), with: .color(ringColor), lineWidth: 1.3)

                        let pAngle = t * (1.8 + Double(i) * 0.4) + Double(i) * 1.6
                        let px = cos(pAngle) * baseR * scaleX
                        let py = sin(pAngle) * baseR * scaleY
                        l.fill(Path(ellipseIn: CGRect(x: px - 3.5, y: py - 3.5, width: 7, height: 7)), with: .color(Color.white.opacity(0.9)))
                    }
                }
            }
        }
    }
}

struct PrismBackground: View {
    var tint: Color = .purple
    var secondary: Color = .blue
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.035, green: 0.035, blue: 0.05)))

                let center = CGPoint(x: sz.width * (0.5 + 0.08 * sin(t * 0.3)), y: sz.height * (0.5 + 0.06 * cos(t * 0.25)))
                let rays = 10
                for i in 0..<rays {
                    let a = t * 0.16 + Double(i) * (.pi * 2 / Double(rays))
                    let hue = (Double(i) / Double(rays) + t * 0.03).truncatingRemainder(dividingBy: 1.0)
                    let col = Color(hue: hue, saturation: 0.85, brightness: 0.95).opacity(0.11 + 0.08 * lv.high)
                    let r: CGFloat = max(sz.width, sz.height) * 0.95
                    var p = Path()
                    p.move(to: center)
                    p.addLine(to: CGPoint(x: center.x + cos(a - 0.15) * r, y: center.y + sin(a - 0.15) * r))
                    p.addLine(to: CGPoint(x: center.x + cos(a + 0.15) * r, y: center.y + sin(a + 0.15) * r))
                    p.closeSubpath()
                    c.fill(p, with: .color(col))
                }
            }
        }
    }
}

struct AuroraBackground: View {
    var c0: Color
    var c1: Color
    var c2: Color
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.015, green: 0.025, blue: 0.055)))

                let auroraCols = [
                    Color(red: 0.1, green: 0.95, blue: 0.62),
                    Color(red: 0.2, green: 0.65, blue: 1.0),
                    Color(red: 0.72, green: 0.32, blue: 0.95)
                ]

                for j in 0..<3 {
                    let jd = Double(j)
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: sz.height))
                    var x: CGFloat = 0
                    let step = max(8, sz.width / 60)
                    while x <= sz.width + step {
                        let ph = Double(x) / max(80, sz.width * 0.16) + t * (0.40 + jd * 0.20) + jd * 1.5
                        let wave = sin(ph) * 0.50 + cos(ph * 0.65) * 0.35
                        let amp = sz.height * (0.10 + 0.05 * lv.low)
                        let y = sz.height * (0.28 + CGFloat(jd) * 0.18) + CGFloat(wave) * amp
                        path.addLine(to: CGPoint(x: x, y: y))
                        x += step
                    }
                    path.addLine(to: CGPoint(x: sz.width, y: sz.height))
                    path.closeSubpath()

                    let col = auroraCols[j % auroraCols.count]
                    c.fill(path, with: .linearGradient(
                        Gradient(colors: [col.opacity(0.28 + 0.12 * lv.mid), col.opacity(0.06), .clear]),
                        startPoint: CGPoint(x: 0, y: sz.height * 0.20),
                        endPoint: CGPoint(x: 0, y: sz.height)
                    ))
                }
            }
        }
    }
}

struct MatrixBackground: View {
    var animated: Bool = true
    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.01, green: 0.02, blue: 0.015)))
                let cols = max(14, min(64, Int(sz.width / 26)))
                let colW = sz.width / CGFloat(cols)
                let glyphs = ["ｦ", "ｱ", "ｳ", "ｴ", "ｵ", "ｶ", "ｷ", "ｹ", "ｺ", "ｻ", "ｼ", "ｽ", "ｾ", "ｿ", "ﾀ", "ﾂ", "ﾃ", "ﾅ", "ﾆ", "ﾇ", "ﾈ", "ﾊ", "ﾋ", "ﾎ", "ﾏ", "ﾐ", "ﾑ", "ﾒ", "ﾓ", "ﾔ", "ﾕ", "ﾗ", "ﾘ", "ﾜ", "0", "1", "2", "3", "7", "8", "9", "X", "Z"]
                let stepY = max(12.0, min(20.0, Double(sz.height) * 0.03))
                for i in 0..<cols {
                    let speed = 75.0 + Double((i * 19) % 70)
                    let dropY = (t * speed + Double(i * 97)).truncatingRemainder(dividingBy: Double(sz.height + 240)) - 100
                    let x = CGFloat(i) * colW + colW * 0.5
                    for g in 0..<14 {
                        let gy = dropY - Double(g) * stepY
                        if gy > 0 && gy < Double(sz.height) {
                            let charIdx = (i * 7 + g + Int(t * 4)) % glyphs.count
                            let char = glyphs[charIdx]
                            let op = max(0.05, 1.0 - Double(g) / 14.0)
                            let isHead = (g == 0)
                            let font = Font.system(size: max(8, min(13, colW * 0.48)), weight: isHead ? .bold : .regular, design: .monospaced)
                            let col = isHead ? Color.white : Color(red: 0.0, green: 0.95, blue: 0.35).opacity(op * 0.85)
                            c.draw(Text(char).font(font).foregroundStyle(col), at: CGPoint(x: x, y: gy))
                        }
                    }
                }
            }
        }
    }
}

struct HorizonBackground: View {
    var animated: Bool = true
    var tint: Color = .cyan

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.02, green: 0.03, blue: 0.07),
                        Color(red: 0.01, green: 0.02, blue: 0.05),
                        Color(red: 0.04, green: 0.02, blue: 0.08)
                    ]),
                    startPoint: CGPoint(x: sz.width * 0.5, y: 0),
                    endPoint: CGPoint(x: sz.width * 0.5, y: sz.height)
                ))

                let midY = sz.height * 0.50

                c.drawLayer { l in
                    l.addFilter(.blur(radius: 40))
                    let horizonRect = CGRect(x: 0, y: midY - sz.height * 0.08, width: sz.width, height: sz.height * 0.16)
                    l.fill(Path(horizonRect), with: .radialGradient(
                        Gradient(colors: [tint.opacity(0.45 + 0.25 * lv.low), Color.blue.opacity(0.20), .clear]),
                        center: CGPoint(x: sz.width * 0.5, y: midY),
                        startRadius: 0,
                        endRadius: sz.width * 0.52
                    ))
                }

                let ribbons: [(freq: Double, speed: Double, amp: Double, col: Color, width: Double)] = [
                    (freq: 0.007, speed: 0.90, amp: 28.0 + 18.0 * lv.low, col: tint.opacity(0.75), width: 2.5),
                    (freq: 0.012, speed: -0.70, amp: 18.0 + 14.0 * lv.mid, col: Color.white.opacity(0.85), width: 1.5),
                    (freq: 0.005, speed: 0.50, amp: 35.0 + 20.0 * lv.high, col: Color.purple.opacity(0.60), width: 3.0)
                ]

                for r in ribbons {
                    var path = Path()
                    var x: CGFloat = 0
                    let step: CGFloat = max(6, sz.width / 80)
                    let startY = midY + CGFloat(sin(t * r.speed)) * 10
                    path.move(to: CGPoint(x: 0, y: startY))

                    while x <= sz.width + step {
                        let y = midY + CGFloat(sin(Double(x) * r.freq + t * r.speed)) * CGFloat(r.amp)
                                      + CGFloat(cos(Double(x) * r.freq * 0.5 + t * 0.3)) * 8
                        path.addLine(to: CGPoint(x: x, y: y))
                        x += step
                    }

                    c.drawLayer { l in
                        l.addFilter(.blur(radius: 4))
                        l.stroke(path, with: .color(r.col), lineWidth: CGFloat(r.width * 2.2))
                    }
                    c.stroke(path, with: .color(r.col), lineWidth: CGFloat(r.width))
                }

                for i in 0..<42 {
                    let fi = Double(i)
                    let px = (fi * 137.5 + t * 14.0).truncatingRemainder(dividingBy: max(1, Double(sz.width)))
                    let pyOffset = sin(fi * 2.4 + t * 0.7) * Double(sz.height * 0.36)
                    let py = Double(midY) + pyOffset
                    let pSize = 1.0 + 2.0 * abs(sin(fi + t * 1.5))
                    let pAlpha = 0.3 + 0.55 * abs(cos(fi * 3.1 + t))
                    c.fill(Path(ellipseIn: CGRect(x: px, y: py, width: pSize, height: pSize)),
                           with: .color(Color.white.opacity(pAlpha)))
                }
            }
        }
    }
}

struct SpotlightBackground: View {
    var tint: Color = .purple
    var animated: Bool = true
    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.025, green: 0.025, blue: 0.035)))

                for beam in 0..<2 {
                    let dir: Double = beam == 0 ? 1.0 : -1.0
                    let originX = sz.width * (beam == 0 ? 0.35 : 0.65)
                    let sway = sin(t * 0.55 * dir + Double(beam) * 1.2) * sz.width * 0.24
                    let topOrigin = CGPoint(x: originX, y: -20)
                    let bottomCenter = CGPoint(x: sz.width * 0.5 + CGFloat(sway), y: sz.height * 0.88)
                    let bottomW: CGFloat = sz.width * (0.42 + 0.08 * CGFloat(lv.low))

                    var cone = Path()
                    cone.move(to: topOrigin)
                    cone.addLine(to: CGPoint(x: bottomCenter.x - bottomW * 0.5, y: bottomCenter.y))
                    cone.addLine(to: CGPoint(x: bottomCenter.x + bottomW * 0.5, y: bottomCenter.y))
                    cone.closeSubpath()

                    let beamCol = beam == 0 ? tint : Color.white
                    c.fill(cone, with: .linearGradient(
                        Gradient(colors: [Color.white.opacity(0.18 + 0.12 * lv.low), beamCol.opacity(0.14), .clear]),
                        startPoint: topOrigin, endPoint: bottomCenter
                    ))

                    let floorR = CGRect(x: bottomCenter.x - bottomW * 0.5, y: bottomCenter.y - 25, width: bottomW, height: 50)
                    c.fill(Path(ellipseIn: floorR), with: .radialGradient(
                        Gradient(colors: [Color.white.opacity(0.24 + 0.12 * lv.low), beamCol.opacity(0.14), .clear]),
                        center: bottomCenter, startRadius: 0, endRadius: bottomW * 0.5
                    ))
                }
            }
        }
    }
}

struct DiscBackground: View {
    var animated: Bool = true
    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            Canvas { c, sz in
                c.fill(Path(CGRect(origin: .zero, size: sz)), with: .color(Color(red: 0.035, green: 0.035, blue: 0.05)))
                let center = CGPoint(x: sz.width / 2, y: sz.height / 2)
                let maxR = max(sz.width, sz.height) * 0.75

                let rays = 14
                for i in 0..<rays {
                    let a = t * 0.30 + Double(i) * (.pi * 2 / Double(rays))
                    let hue = (Double(i) / Double(rays) + t * 0.06).truncatingRemainder(dividingBy: 1.0)
                    let col = Color(hue: hue, saturation: 0.80, brightness: 0.95).opacity(0.09 + 0.07 * lv.high)
                    var wedge = Path()
                    wedge.move(to: center)
                    wedge.addLine(to: CGPoint(x: center.x + cos(a) * maxR, y: center.y + sin(a) * maxR))
                    wedge.addLine(to: CGPoint(x: center.x + cos(a + 0.22) * maxR, y: center.y + sin(a + 0.22) * maxR))
                    wedge.closeSubpath()
                    c.fill(wedge, with: .color(col))
                }
            }
        }
    }
}

struct ThemeBackground: View {
    let theme: LyricTheme
    let setting: String
    let colors: [Color]
    let art: NSImage?
    var animated = true

    var body: some View {
        switch setting {
        case "black" where theme != .stars: Color.black
        case "glass": ZStack { Color.black.opacity(0.35); Rectangle().fill(.ultraThinMaterial) }
        case "cover" where art != nil:
            GeometryReader { g in
                ZStack {
                    Image(nsImage: art!).resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).blur(radius: 50).saturation(1.3)
                    Color.black.opacity(0.45)
                }.clipped()
            }
        default: auto
        }
    }

    @ViewBuilder var auto: some View {
        let c0 = colors.first ?? .purple
        let c1 = colors.count > 1 ? colors[1] : .blue
        let c2 = colors.count > 2 ? colors[2] : .pink
        switch theme {
        case .bigWord: ZStack { Color.black; c0.opacity(0.18) }
        case .jumble: LinearGradient(colors: [Color(white: 0.04), c1.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .metric: Color(white: 0.06)
        case .wave: LinearGradient(colors: [c1.opacity(0.6), c0.opacity(0.25), .black], startPoint: .top, endPoint: .bottom)
        case .pop: ZStack { Color(white: 0.07); c2.opacity(0.18) }
        case .echo: RadialGradient(colors: [c0.opacity(0.45), .black], center: .center, startRadius: 0, endRadius: 420)
        case .cinema: Color.black
        case .liquid: Color.black
        case .synthwave: Color.black
        case .vinyl: LinearGradient(colors: [c0.opacity(0.45), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .glitch: Color(white: 0.04)
        case .orbit: RadialGradient(colors: [c1.opacity(0.4), .black], center: .center, startRadius: 0, endRadius: 460)
        case .bigWords: LinearGradient(colors: [.black, Color(white: 0.12)], startPoint: .top, endPoint: .bottom)
        case .karaoke: LinearGradient(colors: [c0.opacity(0.9), c2.opacity(0.7), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .neon, .terminal: Color.black
        case .minimal: ZStack { Color.black.opacity(0.35); Rectangle().fill(.ultraThinMaterial) }
        case .lens: LinearGradient(colors: [c1.opacity(0.55), .black], startPoint: .top, endPoint: .bottom)
        case .typewriter: Color(white: 0.08)
        case .poster: ZStack { Color.black; c0.opacity(0.3) }
        case .stars: StarField(tint: c0, secondary: c1, animated: animated)
        case .cyberpunk: CyberpunkBackground(animated: animated)
        case .quantum: QuantumBackground(tint: c0, secondary: c1, animated: animated)
        case .whisper:
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.06)
                RadialGradient(colors: [c0.opacity(0.12), .clear], center: .center, startRadius: 0, endRadius: 500)
            }
        case .zen:
            ZStack {
                Color(red: 0.06, green: 0.065, blue: 0.075)
                LinearGradient(colors: [Color.white.opacity(0.02), Color.clear], startPoint: .top, endPoint: .bottom)
            }
        case .prism: PrismBackground(tint: c0, secondary: c1, animated: animated)
        case .aurora: AuroraBackground(c0: c0, c1: c1, c2: c2, animated: animated)
        case .cassette:
            LinearGradient(colors: [Color(red: 0.08, green: 0.07, blue: 0.06), Color(red: 0.03, green: 0.03, blue: 0.03)], startPoint: .top, endPoint: .bottom)
        case .spotlight:
            SpotlightBackground(tint: c0, animated: animated)
        case .magazine:
            ZStack {
                Color(red: 0.06, green: 0.06, blue: 0.065)
                LinearGradient(colors: [Color.white.opacity(0.04), Color.clear], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        case .ipod:
            LinearGradient(colors: [Color(white: 0.16), Color(white: 0.08)], startPoint: .top, endPoint: .bottom)
        case .matrix:
            MatrixBackground(animated: animated)
        case .horizon:
            HorizonBackground(animated: animated, tint: c0)
        case .disc:
            DiscBackground(animated: animated)
        case .cotodama:
            CotodamaEngineBackground(tint: c0, secondary: c1, animated: animated)
        case .cotodamaVisualizer:
            CotodamaGeometricVisualizer(tint: c0, secondary: c1, animated: animated, standalone: true)
        case .cotodamaCanvas:
            CotodamaCanvasBackground(tint: c0, animated: animated)
        case .cotodamaFlow:
            CotodamaFlowBackground(c0: c0, c1: c1, animated: animated)
        case .cotodamaBeat:
            CotodamaBeatBackground(tint: c0, animated: animated)
        case .kineticNeon:
            LinearGradient(colors: [c0.opacity(0.85), c1.opacity(0.40), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .appleMaps, .imessage:
            Color.black
        case .audioCorona, .kineticGrid, .zeroGravity:
            ZStack {
                Color.black
                RadialGradient(colors: [c0.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 600)
            }
        case .hyperTunnel:
            ZStack {
                Color.black
                RadialGradient(colors: [c0.opacity(0.45), c1.opacity(0.20), .black], center: .center, startRadius: 0, endRadius: 750)
            }
        case .newspaper:
            Color(red: 0.945, green: 0.922, blue: 0.875)
        case .bookHighlight:
            Color(red: 0.785, green: 0.865, blue: 0.995)
        case .acidPop:
            Color(red: 0.83, green: 0.95, blue: 0.26)
        case .watermarkEcho:
            Color(red: 0.92, green: 0.96, blue: 1.0)
        case .editorialFlip:
            Color(red: 0.93, green: 0.96, blue: 1.0)
        case .cotodamaBox:
            CotodamaBoxBackground(tint: c0, animated: animated)
        case .aura where !animated:
            GeometryReader { geo in
                let r = max(geo.size.width, geo.size.height) * 0.45
                ZStack {
                    Color.black
                    Circle().fill(c0.opacity(0.75)).frame(width: r, height: r).offset(x: -r * 0.3, y: -r * 0.1)
                    Circle().fill(c1.opacity(0.70)).frame(width: r, height: r).offset(x: r * 0.3, y: r * 0.15)
                }.blur(radius: r * 0.25)
            }
        case .aura:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = ctx.date.timeIntervalSinceReferenceDate / 3.5
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let diam = max(w, h) * CGFloat(0.48 + 0.08 * lv.low)
                    ZStack {
                        Color.black
                        ForEach(0..<3, id: \.self) { i in
                            Circle().fill(i == 0 ? c0 : (i == 1 ? c1 : c2))
                                .frame(width: diam, height: diam)
                                .offset(x: CGFloat(sin(t + Double(i) * 2.1)) * w * 0.24, y: CGFloat(cos(t * 0.85 + Double(i) * 1.4)) * h * 0.20)
                        }
                    }
                    .frame(width: w, height: h)
                    .blur(radius: max(24, min(110, min(w, h) * 0.18)))
                }
            }
        }
    }
}

struct SyncedLyrics: View {
    let theme: LyricTheme
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let s: LStyle
    var animated = true
    var isLockOverlay = false

    func text(_ i: Int) -> String {
        guard i >= 0, i < lines.count else { return "" }
        return s.t(lines[i].text)
    }
    var cur: String { index < 0 ? "♪" : text(index) }
    var glitchAge: Double {
        guard index >= 0, index < lines.count else { return 9 }
        return max(0, pos - lines[index].time)
    }
    var progress: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let start = lines[index].time
        let end = index + 1 < lines.count ? lines[index + 1].time : start + 5
        return min(1, max(0, (pos - start) / max(0.5, min(end - start, 8) * 0.9)))
    }

    /// Words of the last three lines become stars, spread over the whole screen with a
    /// low-discrepancy sequence so they never clump and stay put as the lines scroll.
    func starToks(_ wi: Int) -> [Constellation.Tok] {
        var out: [Constellation.Tok] = []
        guard index >= 0, index < lines.count else { return out }
        let spread = 0.6 + 0.4 * s.scatter
        for L in max(0, index - 2)...index {
            for (k, w) in wordsOf(lines[L].text).enumerated() {
                if L == index && k > wi { break }
                let n = Double(L * 16 + k + 1)
                let rx = (0.5 + n * 0.7548776662466927).truncatingRemainder(dividingBy: 1)
                let ry = (0.5 + n * 0.5698402909980532).truncatingRemainder(dividingBy: 1)
                out.append(Constellation.Tok(id: L * 1000 + k, text: w,
                                             x: 0.08 + 0.84 * (0.5 + (rx - 0.5) * spread),
                                             y: 0.10 + 0.80 * (0.5 + (ry - 0.5) * spread),
                                             d: (jit(L + 5, k + 9) + 1) / 2, age: index - L,
                                             current: L == index && k == wi))
            }
        }
        return out
    }

    func wordsOf(_ t: String) -> [String] { t.split(separator: " ").map(String.init) }
    /// Deterministic pseudo-random value in -1...1.
    func jit(_ a: Int, _ b: Int) -> Double {
        let x = sin(Double(a) * 12.9898 + Double(b) * 78.233) * 43758.5453
        return (x - x.rounded(.down)) * 2 - 1
    }
    var lineDur: Double {
        guard index >= 0, index < lines.count else { return 0 }
        let st = lines[index].time
        return (index + 1 < lines.count ? lines[index + 1].time : st + 5) - st
    }
    func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 10, weight: .semibold, design: .monospaced)).opacity(0.5)
            Text(value).font(.system(size: 22 * CGFloat(s.scale), weight: .bold, design: .monospaced))
        }
    }

    var body: some View {
        switch theme {
        case .bigWords:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let heroSize = max(16, min(88, min(sz.width * 0.11, sz.height * 0.16))) * CGFloat(s.scale)
                    ZStack {
                        // Subtle floating embers & breathing aura across whole screen
                        Canvas { c, csz in
                            let cx = csz.width * 0.5
                            let cy = csz.height * 0.5
                            let r = max(csz.width, csz.height) * CGFloat(0.45 + 0.08 * pulse)
                            c.fill(
                                Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)),
                                with: .radialGradient(Gradient(colors: [s.accent.opacity(0.16 + 0.12 * pulse), .clear]), center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: r)
                            )
                            for i in 0..<24 {
                                let px = (Double((i * 4919) % 1000) / 1000.0) * csz.width
                                let py = (1.0 - (t * 0.05 + Double(i) / 24.0).truncatingRemainder(dividingBy: 1.0)) * csz.height
                                c.fill(Path(ellipseIn: CGRect(x: px - 1.5, y: py - 1.5, width: 3, height: 3)), with: .color(Color.white.opacity(0.25)))
                            }
                        }

                        VStack(spacing: max(6, sz.height * 0.03)) {
                            if sz.height > 150 && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.34), .medium))
                                    .foregroundStyle(Color.white.opacity(0.26))
                                    .lineLimit(1)
                            }

                            ZStack {
                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .black))
                                    .foregroundStyle(s.accent.opacity(0.42))
                                    .blur(radius: 28)

                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .black))
                                    .multilineTextAlignment(s.align)
                                    .minimumScaleFactor(0.3)
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [Color.white, Color.white.opacity(0.90), s.accent.opacity(0.95)],
                                            startPoint: UnitPoint(x: 0.2 + 0.25 * sin(t * 0.6), y: 0),
                                            endPoint: UnitPoint(x: 0.8 - 0.25 * sin(t * 0.6), y: 1)
                                        )
                                    )
                                    .shadow(color: Color.black.opacity(0.9), radius: 8, x: 0, y: 3)
                                    .shadow(color: s.accent.opacity(0.70), radius: 18)
                                    .id(index)
                                    .transition(.asymmetric(
                                        insertion: .scale(scale: 0.88).combined(with: .opacity).combined(with: .offset(y: 16)),
                                        removal: .scale(scale: 1.05).combined(with: .opacity).combined(with: .offset(y: -16))
                                    ))
                            }
                            .frame(maxWidth: sz.width * 0.88)

                            if sz.height > 150 && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.34), .medium))
                                    .foregroundStyle(Color.white.opacity(0.26))
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.76), value: index)
            }

        case .karaoke:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let curWords = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let activeSize = max(13, min(48, sz.height * 0.062)) * CGFloat(s.scale)
                    let sideSize = max(10, min(28, sz.height * 0.036)) * CGFloat(s.scale)

                    ZStack {
                        // Stage spotlight glow sweeping along progress
                        Ellipse()
                            .fill(s.accent.opacity(0.16 + 0.14 * lv.low))
                            .frame(width: sz.width * 0.85, height: sz.height * 0.22)
                            .blur(radius: 55)
                            .offset(x: CGFloat((pacing.spokenProgress - 0.5) * sz.width * 0.3))

                        VStack(alignment: .leading, spacing: isCompact ? 4 : max(14, sz.height * 0.028)) {
                            ForEach(-2...2, id: \.self) { d in
                                let i = index + d
                                let lineText = (i >= 0 && i < lines.count) ? text(i) : ""
                                let isCur = (d == 0)

                                if !lineText.isEmpty && (!isCompact || abs(d) <= 1) {
                                    if isCur {
                                        VStack(alignment: .leading, spacing: isCompact ? 2 : 8) {
                                            HStack(spacing: isCompact ? 5 : 12) {
                                                Circle()
                                                    .fill(s.accent)
                                                    .frame(width: isCompact ? 5 : 10, height: isCompact ? 5 : 10)
                                                    .scaleEffect(1.0 + 0.35 * lv.transient)
                                                    .shadow(color: s.accent, radius: 8)

                                                FlowLayout(spacing: isCompact ? 4 : 10) {
                                                    ForEach(0..<curWords.count, id: \.self) { wi in
                                                        let lit = wi <= pacing.wordIndex
                                                        let curW = wi == pacing.wordIndex
                                                        Text(curWords[wi])
                                                            .font(verseFont(s.font, activeSize, .bold))
                                                            .foregroundStyle(lit ? Color.white : Color.white.opacity(0.32))
                                                            .shadow(color: curW ? s.accent.opacity(0.9) : (lit ? s.accent.opacity(0.4) : .clear), radius: curW ? 14 : 5)
                                                            .scaleEffect(curW ? 1.06 : 1.0)
                                                    }
                                                }
                                            }
                                            if !isCompact {
                                                GeometryReader { barGeo in
                                                    ZStack(alignment: .leading) {
                                                        Capsule().fill(Color.white.opacity(0.12))
                                                        Capsule()
                                                            .fill(LinearGradient(colors: [s.accent, .white], startPoint: .leading, endPoint: .trailing))
                                                            .frame(width: barGeo.size.width * CGFloat(pacing.spokenProgress))
                                                            .shadow(color: s.accent, radius: 6)
                                                    }
                                                }
                                                .frame(height: 3)
                                            }
                                        }
                                    } else {
                                        Text(lineText)
                                            .font(verseFont(s.font, sideSize, .medium))
                                            .foregroundStyle(Color.white.opacity(max(0.14, 0.42 - Double(abs(d)) * 0.14)))
                                            .offset(y: CGFloat(sin(t * 0.8 + Double(d)) * 2))
                                            .lineLimit(2)
                                    }
                                }
                            }
                        }
                        .frame(width: sz.width * 0.86, alignment: .leading)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .animation(.spring(response: 0.40, dampingFraction: 0.78), value: index)
            }

        case .neon:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let flicker = 0.88 + 0.12 * sin(t * 28.0) * cos(t * 7.0)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(14, min(68, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    ZStack {
                        // Subtle tubular perimeter neon wash spanning whole viewport
                        RoundedRectangle(cornerRadius: isCompact ? 10 : 28, style: .continuous)
                            .stroke(s.accent.opacity(0.24 * flicker + 0.18 * pulse), lineWidth: isCompact ? 2 : 4)
                            .blur(radius: isCompact ? 3 : 12)
                            .padding(isCompact ? 6 : 26)

                        VStack(spacing: isCompact ? 4 : max(14, sz.height * 0.035)) {
                            if !isCompact {
                                HStack(spacing: 6) {
                                    Circle().fill(Color.red).frame(width: 8, height: 8)
                                        .shadow(color: .red, radius: 5 * flicker)
                                    Text("LIVE ON AIR").font(.system(size: 10, weight: .black, design: .monospaced))
                                        .foregroundStyle(Color.red)
                                }
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(Color.black.opacity(0.65), in: Capsule())
                                .overlay(Capsule().stroke(Color.red.opacity(0.55 * flicker), lineWidth: 1.2))
                                .shadow(color: Color.red.opacity(0.35 * flicker), radius: 8)

                                if !text(index - 1).isEmpty && index > 0 {
                                    Text(text(index - 1))
                                        .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                        .foregroundStyle(s.accent.opacity(0.30))
                                        .lineLimit(1)
                                }
                            }

                            ZStack {
                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .heavy))
                                    .foregroundStyle(s.accent)
                                    .blur(radius: isCompact ? 6 : 24)
                                    .opacity(flicker)
                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .heavy))
                                    .foregroundStyle(s.accent)
                                    .blur(radius: isCompact ? 2 : 8)
                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .heavy))
                                    .foregroundStyle(Color.white)
                                    .shadow(color: s.accent, radius: 3)
                            }
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.35)
                            .frame(maxWidth: sz.width * 0.88)
                            .id(index)
                            .transition(.scale(scale: 0.95).combined(with: .opacity))

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(s.accent.opacity(0.30))
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.32, dampingFraction: 0.78), value: index)
            }

        case .terminal:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let cursorVisible = (Int(t * 2.8) % 2 == 0)
                let charsPerSec = 28.0
                let elapsed = (index >= 0 && index < lines.count) ? max(0, pos - lines[index].time) : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let curFontSize = max(11, min(38, sz.height * 0.048)) * CGFloat(s.scale)
                    let oldFontSize = max(9, min(24, sz.height * 0.030)) * CGFloat(s.scale)

                    ZStack {
                        // Full-screen CRT horizontal scanline sweep
                        Canvas { c, csz in
                            var y: CGFloat = 0
                            while y < csz.height {
                                c.fill(Path(CGRect(x: 0, y: y, width: csz.width, height: 1)), with: .color(Color.black.opacity(0.18)))
                                y += 4
                            }
                            let beamY = CGFloat((t * 110).truncatingRemainder(dividingBy: max(1, Double(csz.height))))
                            c.fill(Path(CGRect(x: 0, y: beamY, width: csz.width, height: 3)), with: .color(Color(red: 0.0, green: 1.0, blue: 0.4).opacity(0.08)))
                        }

                        VStack(alignment: .leading, spacing: isCompact ? 4 : max(12, sz.height * 0.024)) {
                            if !isCompact {
                                HStack {
                                    Text("● ● ●").font(.system(size: 10)).foregroundStyle(Color.white.opacity(0.35))
                                    Spacer()
                                    Text("[ VERSE.TERMINAL // UTF-8 // LIVE AUDIO ]")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 0.35).opacity(0.65))
                                }
                                .padding(.top, max(28, sz.height * 0.06))
                            }

                            Spacer(minLength: 0)

                            if index >= 0 {
                                let startLine = max(0, index - (isCompact ? 1 : 4))
                                ForEach(Array(startLine...index), id: \.self) { i in
                                    let isCurrent = (i == index)
                                    let fullLine = text(i).lowercased()
                                    let shownStr: String = {
                                        if !isCurrent { return fullLine }
                                        let count = min(fullLine.count, max(1, Int(elapsed * charsPerSec) + 2))
                                        return String(fullLine.prefix(count))
                                    }()

                                    HStack(alignment: .top, spacing: 8) {
                                        Text(">")
                                            .font(.system(size: isCurrent ? curFontSize : oldFontSize, weight: .bold, design: .monospaced))
                                            .foregroundStyle(isCurrent ? Color(red: 0.0, green: 1.0, blue: 0.4) : Color(red: 0.0, green: 0.8, blue: 0.3).opacity(0.35))

                                        Text(shownStr + (isCurrent && cursorVisible ? " █" : ""))
                                            .font(.system(size: isCurrent ? curFontSize : oldFontSize, weight: isCurrent ? .bold : .medium, design: .monospaced))
                                            .foregroundStyle(isCurrent ? Color.white : Color(red: 0.0, green: 0.9, blue: 0.35).opacity(0.45))
                                            .shadow(color: isCurrent ? Color(red: 0.0, green: 1.0, blue: 0.35).opacity(0.85) : .clear, radius: 12)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .opacity(isCurrent ? 1.0 : max(0.25, 0.72 - Double(index - i) * 0.14))
                                }
                            } else {
                                Text("> awaiting signal\(cursorVisible ? " █" : "")")
                                    .font(.system(size: curFontSize, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(red: 0.0, green: 1.0, blue: 0.4))
                            }

                            Spacer(minLength: 0)

                            if !isCompact {
                                // Live phosphor audio waveform bars spanning full terminal width
                                HStack(spacing: 4) {
                                    ForEach(0..<32, id: \.self) { i in
                                        let band = i < 10 ? lv.low : (i < 22 ? lv.mid : lv.high)
                                        let val = min(1.0, band * 0.75 + 0.25 * abs(sin(t * 6.0 + Double(i) * 0.4)))
                                        RoundedRectangle(cornerRadius: 1)
                                            .fill(Color(red: 0.0, green: 1.0, blue: 0.4).opacity(0.55))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: max(2, CGFloat(val) * 24))
                                    }
                                }
                                .frame(height: 26, alignment: .bottom)
                                .padding(.bottom, max(20, sz.height * 0.05))
                            }
                        }
                        .padding(.horizontal, isCompact ? 8 : sz.width * 0.06)
                        .frame(width: sz.width, height: sz.height, alignment: .leading)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: index)
            }

        case .aura:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let pulse = lv.low
                let curWords = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(14, min(64, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    ZStack {
                        Canvas { c, csz in
                            let cnt = CGPoint(x: csz.width / 2, y: csz.height / 2)
                            for i in 0..<3 {
                                let angle = t * 0.45 + Double(i) * 2.1
                                let rad = max(csz.width, csz.height) * 0.32
                                let bx = cnt.x + CGFloat(cos(angle)) * csz.width * 0.22
                                let by = cnt.y + CGFloat(sin(angle * 1.2)) * csz.height * 0.18
                                let r = rad * CGFloat(1.0 + 0.22 * pulse)
                                c.fill(
                                    Path(ellipseIn: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2)),
                                    with: .radialGradient(
                                        Gradient(colors: [s.c(i).opacity(0.50), .clear]),
                                        center: CGPoint(x: bx, y: by),
                                        startRadius: 0,
                                        endRadius: r
                                    )
                                )
                            }
                        }
                        .blur(radius: isCompact ? 12 : 48)

                        VStack(spacing: isCompact ? 4 : max(16, sz.height * 0.04)) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color.white.opacity(0.28))
                                    .blur(radius: 1.0)
                                    .lineLimit(1)
                            }

                            FlowLayout(spacing: isCompact ? 4 : 14) {
                                ForEach(0..<curWords.count, id: \.self) { wi in
                                    let isLit = wi <= pacing.wordIndex
                                    let isCurW = wi == pacing.wordIndex
                                    Text(s.upper ? curWords[wi].uppercased() : curWords[wi])
                                        .font(verseFont(s.font, heroSize, .bold))
                                        .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.45))
                                        .shadow(color: Color.black.opacity(0.85), radius: 6, x: 0, y: 2)
                                        .shadow(color: isCurW ? s.accent.opacity(0.90) : s.accent.opacity(0.45), radius: isCurW ? 26 : 12)
                                        .scaleEffect(isCurW ? 1.05 : 1.0)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.88)
                            .id(index)
                            .transition(.scale(scale: 0.94).combined(with: .opacity))

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color.white.opacity(0.28))
                                    .blur(radius: 1.0)
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.40, dampingFraction: 0.78), value: index)
            }

        case .minimal:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let curSize = max(12, min(46, sz.height * 0.056)) * CGFloat(s.scale)
                    let sideSize = max(9, min(28, sz.height * 0.032)) * CGFloat(s.scale)

                    ZStack {
                        // Ultra-subtle breathing atmospheric sweep across whole canvas
                        RadialGradient(
                            colors: [s.accent.opacity(0.10 + 0.08 * pulse), .clear],
                            center: UnitPoint(x: 0.5 + 0.18 * sin(t * 0.25), y: 0.5 + 0.12 * cos(t * 0.2)),
                            startRadius: 10,
                            endRadius: max(sz.width, sz.height) * 0.65
                        )

                        VStack(alignment: .leading, spacing: isCompact ? 4 : max(16, sz.height * 0.035)) {
                            ForEach(-2...2, id: \.self) { d in
                                let i = index + d
                                let isCur = d == 0
                                let lineStr = (i >= 0 && i < lines.count) ? text(i) : ""
                                if !lineStr.isEmpty && (!isCompact || abs(d) <= 1) {
                                    HStack(spacing: isCompact ? 6 : 16) {
                                        Circle()
                                            .fill(isCur ? s.accent : Color.clear)
                                            .frame(width: isCur ? ((isCompact ? 5 : 9) + 4 * CGFloat(pulse)) : 6, height: isCur ? ((isCompact ? 5 : 9) + 4 * CGFloat(pulse)) : 6)
                                            .shadow(color: isCur ? s.accent.opacity(0.9) : .clear, radius: 10)

                                        Text(lineStr)
                                            .font(verseFont(s.font, isCur ? curSize : sideSize, isCur ? .bold : .medium))
                                            .foregroundStyle(isCur ? Color.white : Color.white.opacity(max(0.14, 0.45 - Double(abs(d)) * 0.14)))
                                            .shadow(color: isCur ? s.accent.opacity(0.55) : .clear, radius: 14)
                                            .blur(radius: isCur ? 0 : CGFloat(abs(d)) * 1.1)
                                            .scaleEffect(isCur ? 1.02 : 0.98, anchor: .leading)
                                            .lineLimit(2)
                                    }
                                    .offset(x: isCur ? (isCompact ? 4 : 18) : 0, y: CGFloat(sin(t * 0.7 + Double(d)) * 2.5))
                                }
                            }
                        }
                        .frame(width: sz.width * 0.86, alignment: .leading)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: index)
            }

        case .lens:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let curSize = max(13, min(52, sz.height * 0.062)) * CGFloat(s.scale)
                    let sideSize = max(9, min(28, sz.height * 0.032)) * CGFloat(s.scale)

                    ZStack {
                        // Animated Optical Depth-of-Field Bokeh Orbs & Camera Aperture Ring
                        Canvas { c, csz in
                            for i in 0..<18 {
                                let seed = Double(i) * 137.5
                                let bx = (sin(t * 0.18 + seed) * 0.44 + 0.5) * csz.width
                                let by = (cos(t * 0.14 + seed * 1.3) * 0.42 + 0.5) * csz.height
                                let br = min(csz.width, csz.height) * CGFloat(0.05 + Double(i % 5) * 0.022) * CGFloat(1.0 + 0.15 * pulse)
                                let col = (i % 2 == 0 ? s.accent : s.c(1)).opacity(0.09 + 0.06 * lv.mid)
                                c.fill(Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)), with: .color(col))
                                c.stroke(Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)), with: .color(Color.white.opacity(0.06)), lineWidth: 1)
                            }
                            let ringR = min(csz.width, csz.height) * CGFloat(0.32 + 0.02 * pulse)
                            let cnt = CGPoint(x: csz.width / 2, y: csz.height / 2)
                            c.stroke(Path(ellipseIn: CGRect(x: cnt.x - ringR, y: cnt.y - ringR, width: ringR * 2, height: ringR * 2)),
                                     with: .color(Color.white.opacity(0.10)), lineWidth: 1)
                        }

                        VStack(spacing: isCompact ? 3 : max(14, sz.height * 0.028)) {
                            ForEach(-3...3, id: \.self) { d in
                                let i = index + d
                                let lineStr = (i >= 0 && i < lines.count) ? text(i) : ""
                                let isCur = (d == 0)
                                let dist = abs(d)
                                if !lineStr.isEmpty && (!isCompact || dist <= 1) {
                                    Text(lineStr)
                                        .font(verseFont(s.font, isCur ? curSize : sideSize, isCur ? .bold : .medium))
                                        .foregroundStyle(isCur ? Color.white : Color.white.opacity(max(0.10, 0.55 - Double(dist) * 0.16)))
                                        .blur(radius: isCur ? 0 : CGFloat(dist) * (isCompact ? 1.0 : 2.6))
                                        .scaleEffect(isCur ? 1.05 : max(0.76, 1.0 - CGFloat(dist) * 0.08))
                                        .shadow(color: isCur ? s.accent.opacity(0.85) : .clear, radius: 18)
                                }
                            }
                        }
                        .multilineTextAlignment(.center)
                        .frame(width: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .animation(.spring(response: 0.40, dampingFraction: 0.78), value: index)
            }

        case .stars:
            let starLeadTime: Double = 0.45
            let starPos = pos + starLeadTime
            let starIdx = lineIndex(lines, starPos)
            Constellation(lines: lines, index: starIdx, pos: starPos, s: s, animated: animated)

        case .typewriter:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let cursorOn = Int(t * 3.0) % 2 == 0
                let full = cur
                let elapsed = (index >= 0 && index < lines.count) ? max(0, pos - lines[index].time) : 0
                let typeSpeed = max(14.0, Double(full.count) / 1.8)
                let shownCount = min(full.count, max(1, Int(elapsed * typeSpeed) + 1))

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(13, min(46, sz.height * 0.056)) * CGFloat(s.scale)
                    let pastSize = max(10, heroSize * 0.56)

                    ZStack {
                        // Animated manuscript vignette + horizontal carriage ruler ticks
                        RadialGradient(
                            colors: [s.accent.opacity(0.10 + 0.06 * lv.low), .clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: max(sz.width, sz.height) * 0.68
                        )
                        if !isCompact {
                            Canvas { c, csz in
                                let ruleY = csz.height * 0.88
                                var line = Path()
                                line.move(to: CGPoint(x: csz.width * 0.06, y: ruleY))
                                line.addLine(to: CGPoint(x: csz.width * 0.94, y: ruleY))
                                c.stroke(line, with: .color(Color.white.opacity(0.12)), lineWidth: 1)

                                let carriageX = csz.width * 0.06 + (csz.width * 0.88) * CGFloat(Double(shownCount) / Double(max(1, full.count)))
                                c.fill(Path(ellipseIn: CGRect(x: carriageX - 3.5, y: ruleY - 3.5, width: 7, height: 7)), with: .color(s.accent))

                                let driftOffset = CGFloat((t * 14).truncatingRemainder(dividingBy: 24.0))
                                var tx = csz.width * 0.06 + driftOffset
                                while tx < csz.width * 0.94 {
                                    var tick = Path()
                                    tick.move(to: CGPoint(x: tx, y: ruleY - 4))
                                    tick.addLine(to: CGPoint(x: tx, y: ruleY + 4))
                                    c.stroke(tick, with: .color(Color.white.opacity(0.15)), lineWidth: 1)
                                    tx += 24
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: isCompact ? 4 : max(14, sz.height * 0.03)) {
                            if !isCompact {
                                ForEach(Array(max(0, index - 3)..<max(0, index)), id: \.self) { i in
                                    Text(text(i))
                                        .font(verseFont("serif", pastSize, .regular))
                                        .foregroundStyle(Color.white.opacity(max(0.16, 0.45 - Double(index - i) * 0.11)))
                                        .lineLimit(1)
                                }
                            }

                            Text(String(full.prefix(shownCount)) + (cursorOn ? "▍" : ""))
                                .font(verseFont("serif", heroSize, .semibold))
                                .foregroundStyle(Color.white)
                                .shadow(color: s.accent.opacity(0.45 + 0.25 * lv.low), radius: 14)
                                .frame(maxWidth: sz.width * 0.86, alignment: .leading)

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont("serif", pastSize * 0.9, .light))
                                    .foregroundStyle(Color.white.opacity(0.20))
                                    .lineLimit(1)
                                    .padding(.top, 4)
                            }
                        }
                        .frame(width: sz.width * 0.86, alignment: .leading)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.80), value: index)
            }

        case .poster:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let curWords = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(16, min(86, min(sz.width * 0.10, sz.height * 0.14))) * CGFloat(s.scale)

                    ZStack {
                        // Brutalist animated kinetic blocks pulsing on bass
                        Canvas { c, csz in
                            let barW = csz.width * (0.18 + 0.08 * lv.low)
                            c.fill(
                                Path(CGRect(x: csz.width - barW, y: 0, width: barW, height: csz.height)),
                                with: .linearGradient(Gradient(colors: [s.accent.opacity(0.18 + 0.14 * lv.low), .clear]), startPoint: CGPoint(x: csz.width, y: 0), endPoint: CGPoint(x: csz.width - barW, y: 0))
                            )
                        }

                        VStack(alignment: .leading, spacing: isCompact ? 3 : max(14, sz.height * 0.03)) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1).uppercased())
                                    .font(verseFont(s.font, max(12, heroSize * 0.28), .bold))
                                    .foregroundStyle(Color.white.opacity(0.32))
                                    .lineLimit(1)
                            }

                            FlowLayout(spacing: isCompact ? 4 : 14) {
                                ForEach(0..<curWords.count, id: \.self) { wi in
                                    let isLit = wi <= pacing.wordIndex
                                    let isCurW = wi == pacing.wordIndex
                                    Text(curWords[wi].uppercased())
                                        .font(verseFont(s.font, heroSize, .black))
                                        .foregroundStyle(isCurW ? s.accent : (isLit ? Color.white : Color.white.opacity(0.32)))
                                        .scaleEffect(isCurW ? 1.04 : 1.0)
                                        .shadow(color: isCurW ? s.accent.opacity(0.75) : .clear, radius: 16)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.90, alignment: .leading)
                            .id(index)
                            .transition(.opacity.combined(with: .offset(y: 14)))

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1).uppercased())
                                    .font(verseFont(s.font, max(12, heroSize * 0.28), .bold))
                                    .foregroundStyle(Color.white.opacity(0.32))
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width * 0.90, alignment: .leading)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5 + CGFloat(sin(t * 0.9) * 3))
                    }
                }
                .animation(.spring(response: 0.34, dampingFraction: 0.78), value: index)
            }

        case .bigWord:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let ws = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: ws.count)
                let wi = pacing.wordIndex
                let key = index * 1000 + wi
                let rot = jit(index, wi) * 14 * s.lean
                let dxFrac = jit(wi, index + 5) * 0.26 * s.scatter
                let dyFrac = jit(index + 9, wi) * 0.22 * s.scatter

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let wordSize = max(18, min(148, min(sz.width * 0.19, sz.height * 0.26))) * CGFloat(s.scale)
                    let center = CGPoint(x: sz.width * (0.5 + dxFrac), y: sz.height * (0.5 + dyFrac))

                    ZStack {
                        // Ambient breathing glow + rising particles across full screen
                        Canvas { c, csz in
                            let bgR = max(csz.width, csz.height) * CGFloat(0.45 + 0.08 * lv.low)
                            c.fill(
                                Path(ellipseIn: CGRect(x: center.x - bgR, y: center.y - bgR, width: bgR * 2, height: bgR * 2)),
                                with: .radialGradient(Gradient(colors: [s.accent.opacity(0.16 + 0.10 * lv.low), .clear]), center: center, startRadius: 0, endRadius: bgR)
                            )
                            for pIdx in 0..<18 {
                                let px = Double((pIdx * 7919) % 1000) / 1000.0 * Double(csz.width)
                                let py = (1.0 - (t * 0.04 + Double(pIdx) / 18.0).truncatingRemainder(dividingBy: 1.0)) * Double(csz.height)
                                c.fill(Path(ellipseIn: CGRect(x: px - 1.5, y: py - 1.5, width: 3, height: 3)), with: .color(Color.white.opacity(0.24)))
                            }
                        }

                        // Expanding pulse rings anchored around popping word
                        let ringR = wordSize * CGFloat(0.75 + pacing.wordFraction * 0.95)
                        Circle()
                            .stroke(s.accent.opacity(max(0, 1.0 - pacing.wordFraction) * 0.45), lineWidth: isCompact ? 1.5 : 3.0)
                            .frame(width: ringR * 2, height: ringR * 2)
                            .position(center)

                        // Ghost echo of previous word
                        if wi > 0 && wi - 1 < ws.count && !isCompact {
                            Text(s.upper ? ws[wi - 1].uppercased() : ws[wi - 1])
                                .font(verseFont(s.font, wordSize * 0.65, .black))
                                .foregroundStyle(Color.white.opacity(0.08))
                                .blur(radius: 4)
                                .position(x: sz.width * (0.5 - dxFrac * 0.7), y: sz.height * (0.5 - dyFrac * 0.7))
                        }

                        Text(ws.isEmpty ? "♪" : (s.upper ? ws[wi].uppercased() : ws[wi]))
                            .font(verseFont(s.font, wordSize, .black))
                            .minimumScaleFactor(0.25)
                            .lineLimit(1)
                            .foregroundStyle(wi % 2 == 0 ? Color.white : s.accent)
                            .shadow(color: s.accent.opacity(0.85), radius: isCompact ? 6 : 26)
                            .shadow(color: Color.black.opacity(0.8), radius: 8)
                            .rotationEffect(.degrees(rot + sin(t * 2.0) * 1.5))
                            .frame(maxWidth: sz.width * 0.85)
                            .position(center)
                            .id(key)
                            .transition(.scale(scale: 0.55).combined(with: .opacity))

                        if !isCompact {
                            Text(text(index))
                                .font(verseFont(s.font, max(13, min(18, sz.height * 0.024)), .medium))
                                .foregroundStyle(Color.white.opacity(0.42))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: sz.width * 0.82)
                                .position(x: sz.width * 0.5, y: sz.height * 0.88)
                        }
                    }
                }
                .animation(.spring(response: 0.24, dampingFraction: 0.68), value: key)
            }

        case .jumble:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let ws = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: ws.count)
                let wi = pacing.wordIndex

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let minSide = min(sz.width, sz.height)
                    let pts: [CGPoint] = {
                        var raw: [CGPoint] = []
                        let minX = sz.width * 0.12
                        let maxX = sz.width * 0.88
                        let minY = sz.height * 0.16
                        let maxY = sz.height * 0.84
                        for i in 0..<ws.count {
                            let u = Double(i) / Double(max(1, ws.count - 1))
                            let baseX = sz.width * (0.14 + 0.72 * u) + CGFloat(jit(index, i + 30) * sz.width * 0.08 * s.scatter)
                            let waveY = sin(u * .pi * 2.2 + Double(index % 4)) * 0.28 + jit(index, i + 60) * 0.22 * s.scatter
                            let driftY = CGFloat(sin(t * 1.1 + Double(i) * 1.4) * (isCompact ? 2 : 9))
                            raw.append(CGPoint(x: min(maxX, max(minX, baseX)), y: min(maxY, max(minY, sz.height * (0.5 + waveY) + driftY))))
                        }
                        let sepX = max(36.0, sz.width * 0.16)
                        let sepY = max(22.0, sz.height * 0.15)
                        for _ in 0..<8 {
                            for a in 0..<raw.count {
                                var fx: CGFloat = 0
                                var fy: CGFloat = 0
                                for b in 0..<raw.count where a != b {
                                    let dx = raw[a].x - raw[b].x
                                    let dy = raw[a].y - raw[b].y
                                    let nx = dx / sepX
                                    let ny = dy / sepY
                                    let d = sqrt(nx * nx + ny * ny)
                                    if d < 1.0 && d > 0.001 {
                                        let ov = 1.0 - d
                                        fx += (nx / d) * ov * sepX * 0.45
                                        fy += (ny / d) * ov * sepY * 0.45
                                    }
                                }
                                raw[a].x = min(maxX, max(minX, raw[a].x + fx))
                                raw[a].y = min(maxY, max(minY, raw[a].y + fy))
                            }
                        }
                        return raw
                    }()

                    ZStack {
                        Canvas { c, csz in
                            let cx = csz.width * 0.5
                            let cy = csz.height * 0.5
                            let glowR = max(csz.width, csz.height) * CGFloat(0.45 + 0.08 * lv.low)
                            c.fill(Path(ellipseIn: CGRect(x: cx - glowR, y: cy - glowR, width: glowR * 2, height: glowR * 2)),
                                   with: .radialGradient(Gradient(colors: [s.accent.opacity(0.12 + 0.08 * lv.low), .clear]), center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: glowR))
                            if pts.count > 1 {
                                for i in 0..<(pts.count - 1) {
                                    var link = Path()
                                    link.move(to: pts[i])
                                    link.addLine(to: pts[i + 1])
                                    let isHot = (i == wi || i + 1 == wi)
                                    c.stroke(link, with: .color(isHot ? s.accent.opacity(0.42) : Color.white.opacity(0.10)), lineWidth: isHot ? 1.5 : 0.8)
                                }
                            }
                        }

                        ForEach(0..<ws.count, id: \.self) { i in
                            let pt = i < pts.count ? pts[i] : CGPoint(x: sz.width / 2, y: sz.height / 2)
                            let size = max(10, min(64, minSide * (0.055 + 0.032 * (jit(index, i + 7) + 1) * 0.5))) * CGFloat(s.scale)
                            let rot = jit(index, i) * 16 * s.lean
                            let lit = i <= wi
                            let isCurW = i == wi

                            Text(s.upper ? ws[i].uppercased() : ws[i])
                                .font(verseFont(s.font, size, .black))
                                .foregroundStyle(isCurW ? Color.white : (lit ? s.accent : Color.white.opacity(0.32)))
                                .shadow(color: isCurW ? s.accent.opacity(0.95) : Color.black.opacity(0.7), radius: isCurW ? 20 : 6)
                                .scaleEffect(isCurW ? 1.14 : (lit ? 1.0 : 0.85))
                                .rotationEffect(.degrees(rot))
                                .position(pt)
                                .zIndex(isCurW ? 20 : Double(i))
                                .animation(.spring(response: 0.28, dampingFraction: 0.70), value: wi)
                        }
                    }
                    .id(index)
                    .transition(.opacity)
                }
                .animation(.easeInOut(duration: 0.3), value: index)
            }

        case .metric:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let total = lines.count
                let nextIn = index + 1 < total ? String(format: "%.1fs", max(0, lines[index + 1].time - pos)) : "—"
                let wps = index >= 0 ? Double(wordsOf(cur).count) / max(0.1, lineDur) : 0
                let curWords = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(13, min(58, sz.height * 0.072)) * CGFloat(s.scale)

                    ZStack {
                        // Full-screen telemetry grid lines & live waveform trace
                        Canvas { c, csz in
                            let grid: CGFloat = max(40, csz.width * 0.08)
                            var gx: CGFloat = 0
                            while gx <= csz.width {
                                var p = Path(); p.move(to: CGPoint(x: gx, y: 0)); p.addLine(to: CGPoint(x: gx, y: csz.height))
                                c.stroke(p, with: .color(Color.white.opacity(0.035)), lineWidth: 1)
                                gx += grid
                            }
                            var wave = Path()
                            var wx: CGFloat = 0
                            let wStep = max(6, csz.width / 70)
                            let baseY = csz.height * 0.5
                            wave.move(to: CGPoint(x: 0, y: baseY))
                            while wx <= csz.width + wStep {
                                let amp = csz.height * (0.04 + 0.06 * lv.low)
                                let wy = baseY + CGFloat(sin(Double(wx) * 0.015 + t * 2.4) * cos(Double(wx) * 0.008 - t * 1.1)) * amp
                                wave.addLine(to: CGPoint(x: wx, y: wy))
                                wx += wStep
                            }
                            c.stroke(wave, with: .color(s.accent.opacity(0.14 + 0.10 * lv.mid)), lineWidth: 1.5)
                        }

                        VStack(alignment: .leading, spacing: isCompact ? 4 : max(16, sz.height * 0.032)) {
                            if !isCompact {
                                HStack(spacing: max(20, sz.width * 0.04)) {
                                    metric("LINE", "\(max(index + 1, 0))/\(total)")
                                    metric("TIME", fmtTime(pos))
                                    metric("W/S", String(format: "%.1f", wps))
                                    metric("NEXT", nextIn)
                                    Spacer()
                                    metric("ENERGY", String(format: "%.0f%%", lv.level * 100))
                                }
                                .padding(.top, max(24, sz.height * 0.05))
                            }

                            Spacer(minLength: 0)

                            FlowLayout(spacing: isCompact ? 4 : 12) {
                                ForEach(0..<curWords.count, id: \.self) { wi in
                                    let isLit = wi <= pacing.wordIndex
                                    Text(curWords[wi])
                                        .font(verseFont(s.font, heroSize, .heavy))
                                        .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.32))
                                        .shadow(color: wi == pacing.wordIndex ? s.accent.opacity(0.8) : .clear, radius: 12)
                                }
                            }
                            .id(index)
                            .transition(.opacity)

                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Rectangle().fill(Color.white.opacity(0.15))
                                    Rectangle().fill(s.accent).frame(width: g.size.width * pacing.spokenProgress)
                                        .shadow(color: s.accent, radius: 6)
                                }
                            }
                            .frame(height: isCompact ? 2 : 4)

                            if !isCompact {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color.white.opacity(0.35))
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 0)

                            if !isCompact {
                                // Live 28-band Audio Mastering Analyzer across full width
                                HStack(alignment: .bottom, spacing: 4) {
                                    ForEach(0..<28, id: \.self) { bar in
                                        let band = bar < 9 ? lv.low : (bar < 19 ? lv.mid : lv.high)
                                        let e = min(1.0, band * 0.72 + 0.28 * abs(sin(t * 5.2 + Double(bar) * 0.45)))
                                        RoundedRectangle(cornerRadius: 1.5)
                                            .fill(LinearGradient(colors: [s.accent, .white], startPoint: .bottom, endPoint: .top))
                                            .frame(maxWidth: .infinity)
                                            .frame(height: max(3, CGFloat(e) * 32))
                                    }
                                }
                                .frame(height: 34, alignment: .bottom)
                                .padding(.bottom, max(20, sz.height * 0.04))
                            }
                        }
                        .padding(.horizontal, isCompact ? 8 : sz.width * 0.06)
                        .frame(width: sz.width, height: sz.height, alignment: .leading)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: index)
            }

        case .wave:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let ws = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: ws.count)
                let wi = pacing.wordIndex

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let wordSize = max(13, min(64, min(sz.width * 0.08, sz.height * 0.12))) * CGFloat(s.scale)

                    ZStack {
                        WaveBackdrop(colors: s.colors, t: t, energy: lv.low)

                        FlowLayout(spacing: isCompact ? 5 : 18) {
                            ForEach(Array(ws.enumerated()), id: \.offset) { i, w in
                                let bobPhase = t * 2.8 + Double(i) * 0.85
                                let bobAmp = (isCompact ? 4.0 : 16.0) * (0.45 + s.scatter)
                                let bob = CGFloat(sin(bobPhase) * bobAmp)
                                let lit = i <= wi
                                let curW = i == wi
                                Text(s.upper ? w.uppercased() : w)
                                    .font(verseFont(s.font, wordSize, .heavy))
                                    .foregroundStyle(lit ? Color.white : Color.white.opacity(0.38))
                                    .shadow(color: curW ? s.accent.opacity(0.95) : (lit ? s.accent.opacity(0.55) : .clear), radius: curW ? 18 : 8)
                                    .scaleEffect(curW ? 1.12 : 1.0)
                                    .offset(y: bob)
                            }
                        }
                        .frame(width: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.45)
                        .animation(.spring(response: 0.25, dampingFraction: 0.72), value: wi)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .pop:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let ws = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: ws.count)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let wordSize = max(12, min(52, min(sz.width * 0.068, sz.height * 0.10))) * CGFloat(s.scale)

                    ZStack {
                        // Animated floating multi-color bokeh orbs across whole screen
                        Canvas { c, csz in
                            for b in 0..<8 {
                                let bx = (sin(t * 0.25 + Double(b) * 1.7) * 0.42 + 0.5) * csz.width
                                let by = (cos(t * 0.20 + Double(b) * 2.1) * 0.40 + 0.5) * csz.height
                                let br = min(csz.width, csz.height) * CGFloat(0.18 + 0.04 * lv.low)
                                c.fill(
                                    Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)),
                                    with: .radialGradient(Gradient(colors: [s.c(b).opacity(0.16 + 0.08 * lv.low), .clear]), center: CGPoint(x: bx, y: by), startRadius: 0, endRadius: br)
                                )
                            }
                        }

                        FlowLayout(spacing: isCompact ? 4 : 16) {
                            ForEach(Array(ws.enumerated()), id: \.offset) { i, w in
                                let wp = pacing.spokenProgress * Double(ws.count) - Double(i)
                                let on = wp > 0
                                let isCurW = (i == pacing.wordIndex)
                                let burst = CGFloat(min(max(wp, 0), 1))
                                let pill: Color = on ? s.c(i) : Color.white.opacity(0.08)
                                let textColor: Color = on ? Color.white : Color.white.opacity(0.35)
                                let popScale: CGFloat = isCurW ? (1.08 + 0.14 * (1 - burst)) : (on ? 1.0 : 0.92)
                                let outline: Double = on ? 0 : 0.22
                                let swayY = CGFloat(sin(t * 2.2 + Double(i) * 0.9) * (isCompact ? 1 : 4))

                                Text(s.upper ? w.uppercased() : w)
                                    .font(verseFont(s.font, wordSize, .black))
                                    .foregroundStyle(textColor)
                                    .padding(.horizontal, isCompact ? 6 : 22)
                                    .padding(.vertical, isCompact ? 3 : 10)
                                    .background(pill, in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(outline), lineWidth: 1))
                                    .background {
                                        if on && wp < 1.2 {
                                            Capsule()
                                                .stroke(s.c(i).opacity(Double(max(0, 1.0 - burst * 0.85))), lineWidth: isCompact ? 1.5 : 3.5)
                                                .scaleEffect(1.0 + burst * 0.75)
                                        }
                                    }
                                    .scaleEffect(popScale)
                                    .offset(y: swayY)
                                    .shadow(color: on ? s.c(i).opacity(0.65) : .clear, radius: isCompact ? 5 : 16)
                            }
                        }
                        .frame(width: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .id(index)
                .animation(.spring(response: 0.28, dampingFraction: 0.68), value: pacing.wordIndex)
            }

        case .echo:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let heroSize = max(15, min(72, min(sz.width * 0.088, sz.height * 0.13))) * CGFloat(s.scale)
                    let breathe = 0.08 + 0.05 * sin(t * 2.2)

                    ZStack {
                        Canvas { c, csz in
                            let ctr = CGPoint(x: csz.width / 2, y: csz.height / 2)
                            let maxR = max(csz.width, csz.height) * 0.65
                            for k in 0..<8 {
                                let maxD = max(1.0, Double(maxR))
                                let travel = t * 65 + Double(k) * maxD / 8
                                let r = CGFloat(travel.truncatingRemainder(dividingBy: maxD))
                                let a = max(0, 1.0 - Double(r / maxR))
                                c.stroke(Path(ellipseIn: CGRect(x: ctr.x - r, y: ctr.y - r * 0.58, width: 2 * r, height: 1.16 * r)),
                                         with: .color(s.c(k).opacity((0.35 + 0.25 * lv.low) * a)), lineWidth: 1.8)
                            }
                        }
                        ZStack {
                            ForEach(0..<4, id: \.self) { i in
                                let layer = 3 - i
                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .black))
                                    .multilineTextAlignment(s.align)
                                    .minimumScaleFactor(0.3)
                                    .foregroundStyle(layer == 0 ? Color.white : s.c(layer).opacity(max(0.15, 0.58 - 0.14 * Double(layer))))
                                    .scaleEffect(1 + CGFloat(breathe) * CGFloat(layer))
                                    .blur(radius: CGFloat(layer) * 1.4)
                            }
                        }
                        .frame(maxWidth: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                        .id(index)
                        .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.35), value: index)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .cinema:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { g in
                    let sz = g.size
                    let isCompact = sz.height < 150
                    let bar = sz.height * 0.11
                    let heroSize = max(12, min(42, sz.height * 0.050)) * CGFloat(s.scale)

                    ZStack {
                        LinearGradient(colors: [s.c(0).opacity(0.24 + 0.12 * lv.low), .clear, s.c(2).opacity(0.20 + 0.10 * lv.mid)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                        RadialGradient(colors: [.clear, Color.black.opacity(0.68)], center: .center,
                                       startRadius: sz.width * 0.25, endRadius: sz.width * 0.78)

                        // Animated Anamorphic Projector Lens Shimmer & Bokeh
                        Canvas { c, csz in
                            let flareY = csz.height * 0.44 + CGFloat(sin(t * 0.5) * 18)
                            let flareGrad = Gradient(colors: [.clear, s.accent.opacity(0.16 + 0.12 * lv.low), Color.white.opacity(0.22), s.accent.opacity(0.16), .clear])
                            c.fill(
                                Path(CGRect(x: 0, y: flareY - 10, width: csz.width, height: 20)),
                                with: .linearGradient(flareGrad, startPoint: CGPoint(x: 0, y: flareY), endPoint: CGPoint(x: csz.width, y: flareY))
                            )
                            for i in 0..<12 {
                                let bx = (sin(t * 0.15 + Double(i) * 1.9) * 0.42 + 0.5) * csz.width
                                let by = (cos(t * 0.12 + Double(i) * 2.3) * 0.30 + 0.45) * csz.height
                                let br = CGFloat(12 + (i % 4) * 10)
                                c.fill(Path(ellipseIn: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2)),
                                       with: .color(s.c(i).opacity(0.06)))
                            }
                        }

                        VStack(spacing: 0) {
                            Color.black.frame(height: bar)
                                .overlay {
                                    if !isCompact {
                                        HStack { Text("VERSE ANAMORPHIC 2.39:1").tracking(4); Spacer(); Text(fmtTime(pos)) }
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(Color.white.opacity(0.50)).padding(.horizontal, sz.width * 0.05)
                                    }
                                }
                            Spacer()
                            Color.black.frame(height: bar)
                                .overlay {
                                    if !isCompact {
                                        HStack { Text("SCENE \(max(index + 1, 0)) / \(lines.count)"); Spacer(); Text(String(format: "%.0f%%", progress * 100)) }
                                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(Color.white.opacity(0.50)).padding(.horizontal, sz.width * 0.05)
                                    }
                                }
                        }

                        VStack(spacing: isCompact ? 3 : 12) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(12, heroSize * 0.52), .regular).italic())
                                    .foregroundStyle(Color.white.opacity(0.38))
                                    .lineLimit(1)
                            }
                            Text(cur)
                                .font(verseFont(s.font, heroSize, .semibold).italic())
                                .foregroundStyle(Color.white)
                                .shadow(color: .black, radius: 6, y: 2)
                                .shadow(color: s.accent.opacity(0.45), radius: 14)
                        }
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.4)
                        .frame(maxWidth: sz.width * 0.86)
                        .position(x: sz.width / 2, y: sz.height * 0.72)
                        .id(index)
                        .transition(.opacity)
                    }
                    .animation(.easeInOut(duration: 0.3), value: index)
                }
            }

        case .liquid:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let sway = 0.5 * sin(t * 0.8)
                let fillGrad = LinearGradient(colors: [s.c(0), Color.white, s.c(1), s.c(2)],
                                              startPoint: UnitPoint(x: 0.5 + sway, y: 0),
                                              endPoint: UnitPoint(x: 0.5 - sway, y: 1))
                GeometryReader { geo in
                    let sz = geo.size
                    let heroSize = max(16, min(80, min(sz.width * 0.095, sz.height * 0.14))) * CGFloat(s.scale)

                    ZStack {
                        Canvas { c, csz in
                            for j in 0..<4 {
                                let jd = Double(j)
                                let ph = t * (0.30 + jd * 0.12) + jd * 1.9
                                let fx = 0.5 + 0.34 * CGFloat(sin(ph))
                                let fy = 0.5 + 0.30 * CGFloat(cos(ph * 1.25))
                                let ctr = CGPoint(x: csz.width * fx, y: csz.height * fy)
                                let r = max(csz.width, csz.height) * CGFloat(0.42 + 0.08 * lv.low)
                                c.fill(Path(ellipseIn: CGRect(x: ctr.x - r, y: ctr.y - r, width: 2 * r, height: 2 * r)),
                                       with: .radialGradient(Gradient(colors: [s.c(j).opacity(0.68), .clear]),
                                                             center: ctr, startRadius: 0, endRadius: r))
                            }
                        }
                        Text(cur)
                            .font(verseFont(s.font, heroSize, .black))
                            .multilineTextAlignment(s.align)
                            .minimumScaleFactor(0.3)
                            .frame(maxWidth: sz.width * 0.88)
                            .foregroundStyle(fillGrad)
                            .shadow(color: Color.black.opacity(0.5), radius: 12)
                            .offset(y: CGFloat(sin(t * 1.4) * (sz.height < 150 ? 2 : 6)))
                            .position(x: sz.width * 0.5, y: sz.height * 0.5)
                            .id(index)
                            .transition(.opacity)
                    }
                    .animation(.easeInOut(duration: 0.4), value: index)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .synthwave:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(14, min(62, min(sz.width * 0.075, sz.height * 0.11))) * CGFloat(s.scale)

                    ZStack {
                        Canvas { c, csz in
                            let hz = csz.height * 0.62
                            c.fill(Path(CGRect(x: 0, y: 0, width: csz.width, height: hz)),
                                   with: .linearGradient(Gradient(colors: [Color(red: 0.06, green: 0, blue: 0.18), Color(red: 0.82, green: 0.16, blue: 0.55)]),
                                                         startPoint: .zero, endPoint: CGPoint(x: 0, y: hz)))

                            // Twinkling retro grid stars
                            for st in 0..<28 {
                                let sx = Double((st * 7919) % 1000) / 1000.0 * Double(csz.width)
                                let sy = Double((st * 104729) % 1000) / 1000.0 * Double(hz * 0.78)
                                let tw = 0.3 + 0.7 * abs(sin(t * 2.0 + Double(st)))
                                c.fill(Path(ellipseIn: CGRect(x: sx, y: sy, width: 2, height: 2)), with: .color(Color.white.opacity(tw)))
                            }

                            // Pulsing Retro Sun with horizontal scanline cutouts
                            let sr = csz.height * CGFloat(0.24 + 0.025 * lv.low)
                            let sc = CGPoint(x: csz.width / 2, y: hz - sr * 0.25)
                            c.drawLayer { l in
                                l.clip(to: Path(CGRect(x: 0, y: 0, width: csz.width, height: hz)))
                                l.fill(Path(ellipseIn: CGRect(x: sc.x - sr, y: sc.y - sr, width: 2 * sr, height: 2 * sr)),
                                       with: .linearGradient(Gradient(colors: [Color.yellow, Color.orange, Color(red: 1, green: 0.2, blue: 0.55)]),
                                                             startPoint: CGPoint(x: 0, y: sc.y - sr), endPoint: CGPoint(x: 0, y: sc.y + sr)))
                                // Horizontal scanline slices on bottom half of sun
                                for cut in 0..<5 {
                                    let cy = sc.y + CGFloat(cut) * (sr * 0.17)
                                    let ch = max(2, sr * 0.055 * CGFloat(cut + 1) * 0.45)
                                    l.fill(Path(CGRect(x: sc.x - sr, y: cy, width: sr * 2, height: ch)), with: .color(Color(red: 0.55, green: 0.08, blue: 0.36).opacity(0.85)))
                                }
                            }

                            // Wireframe Mountain Horizon Silhouette
                            var mt = Path()
                            mt.move(to: CGPoint(x: 0, y: hz))
                            let peaks = 8
                            for p in 0...peaks {
                                let px = csz.width * CGFloat(p) / CGFloat(peaks)
                                let py = (p == 0 || p == peaks) ? hz : hz - csz.height * CGFloat(0.05 + 0.07 * abs(sin(Double(p) * 1.7 + 0.4)))
                                mt.addLine(to: CGPoint(x: px, y: py))
                            }
                            mt.closeSubpath()
                            c.fill(mt, with: .color(Color(red: 0.04, green: 0.01, blue: 0.12)))
                            c.stroke(mt, with: .color(Color(red: 0.2, green: 0.9, blue: 1).opacity(0.65)), lineWidth: 1.5)

                            // Scrolling 3D Cyber Grid
                            c.fill(Path(CGRect(x: 0, y: hz, width: csz.width, height: csz.height - hz)),
                                   with: .color(Color(red: 0.04, green: 0, blue: 0.11)))
                            let gridCol = Color(red: 0.2, green: 0.95, blue: 1)
                            let shift = (t * 0.75).truncatingRemainder(dividingBy: 1)
                            for i in 0..<12 {
                                let f = (Double(i) + shift) / 12
                                let y = hz + (csz.height - hz) * CGFloat(f * f)
                                var p = Path()
                                p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: csz.width, y: y))
                                c.stroke(p, with: .color(gridCol.opacity(0.2 + 0.65 * f)), lineWidth: 1.1)
                            }
                            for i in -10...10 {
                                var p = Path()
                                p.move(to: CGPoint(x: csz.width / 2, y: hz))
                                p.addLine(to: CGPoint(x: csz.width / 2 + CGFloat(i) * csz.width * 0.13, y: csz.height))
                                c.stroke(p, with: .color(gridCol.opacity(0.5)), lineWidth: 1)
                            }
                        }

                        Text(cur)
                            .font(verseFont(s.font, heroSize, .heavy).italic())
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.3)
                            .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.45, blue: 0.85), Color.white, Color(red: 0.35, green: 0.95, blue: 1)],
                                                            startPoint: .top, endPoint: .bottom))
                            .shadow(color: Color.black.opacity(0.8), radius: 6, y: 2)
                            .shadow(color: Color(red: 1, green: 0.2, blue: 0.6).opacity(0.85), radius: 18)
                            .frame(maxWidth: sz.width * 0.86)
                            .position(x: sz.width * 0.5, y: isCompact ? sz.height * 0.42 : sz.height * 0.40)
                            .id(index)
                            .transition(.opacity)
                    }
                    .animation(.easeInOut(duration: 0.3), value: index)
                }
            }

        case .vinyl:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let platterSize = isCompact ? min(sz.width * 0.36, sz.height * 0.72) : min(sz.width * 0.42, sz.height * 0.62)
                    let heroSize = max(12, min(52, sz.height * 0.058)) * CGFloat(s.scale)

                    HStack(spacing: isCompact ? 8 : sz.width * 0.05) {
                        ZStack {
                            Circle()
                                .fill(s.accent.opacity(0.24 + 0.20 * lv.low))
                                .frame(width: platterSize * 1.15, height: platterSize * 1.15)
                                .blur(radius: isCompact ? 10 : 42)
                                .scaleEffect(1.0 + 0.04 * lv.low)

                            RecordView(size: platterSize, animated: animated)
                                .shadow(color: .black.opacity(0.55), radius: isCompact ? 6 : 24, y: isCompact ? 2 : 10)
                        }

                        VStack(alignment: .leading, spacing: isCompact ? 2 : 14) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.40), .medium))
                                    .foregroundStyle(Color.white.opacity(0.35))
                                    .lineLimit(1)
                            }

                            Text(cur)
                                .font(verseFont(s.font, heroSize, .heavy))
                                .foregroundStyle(Color.white)
                                .shadow(color: s.accent.opacity(0.6), radius: 14)
                                .minimumScaleFactor(0.4)
                                .id(index)
                                .transition(.opacity)

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.40), .medium))
                                    .foregroundStyle(Color.white.opacity(0.35))
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal, isCompact ? 8 : sz.width * 0.06)
                    .frame(width: sz.width, height: sz.height)
                }
                .animation(.easeInOut(duration: 0.3), value: index)
            }

        case .glitch:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let decay = max(0, 1 - glitchAge / 0.45)
                let spreadK = 0.4 + s.scatter
                let d = CGFloat(12.0 * decay * spreadK)
                let jy = CGFloat(cos(t * 53.0)) * d * 0.35

                GeometryReader { geo in
                    let sz = geo.size
                    let heroSize = max(16, min(74, min(sz.width * 0.088, sz.height * 0.13))) * CGFloat(s.scale)

                    ZStack {
                        // Horizontal Glitch Tear Slices across full screen
                        Canvas { c, csz in
                            var y: CGFloat = 0
                            while y < csz.height {
                                c.fill(Path(CGRect(x: 0, y: y, width: csz.width, height: 1)), with: .color(Color.black.opacity(0.24)))
                                y += 4
                            }
                            if lv.transient > 0.35 || decay > 0.2 {
                                for sIdx in 0..<5 {
                                    let sy = (sin(t * 25.0 + Double(sIdx) * 3.1) * 0.5 + 0.5) * csz.height
                                    let sh = CGFloat(2 + (sIdx % 3) * 2)
                                    let sx = CGFloat(cos(t * 31.0 + Double(sIdx)) * 30)
                                    c.fill(Path(CGRect(x: sx, y: sy, width: csz.width * 0.45, height: sh)),
                                           with: .color((sIdx % 2 == 0 ? Color.cyan : Color.red).opacity(0.28)))
                                }
                            }
                        }
                        .allowsHitTesting(false)

                        ZStack {
                            Text(cur).foregroundStyle(Color.red.opacity(0.85)).offset(x: d, y: jy).blendMode(.screen)
                            Text(cur).foregroundStyle(Color.cyan.opacity(0.85)).offset(x: -d, y: -jy).blendMode(.screen)
                            Text(cur).foregroundStyle(Color.white)
                        }
                        .font(verseFont(s.font, heroSize, .black))
                        .multilineTextAlignment(s.align)
                        .minimumScaleFactor(0.3)
                        .frame(maxWidth: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
            }

        case .orbit:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let ws = wordsOf(cur)
                let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: ws.count)
                let wi = pacing.wordIndex
                let smoothWi = Double(wi) + pacing.wordFraction

                GeometryReader { g in
                    let sz = g.size
                    let n = max(ws.count, 1)
                    let orbW = sz.width * 0.78
                    let orbH = sz.height * 0.38
                    let heroSize = max(12, min(52, min(sz.width * 0.068, sz.height * 0.095))) * CGFloat(s.scale)

                    ZStack {
                        Ellipse()
                            .stroke(Color.white.opacity(0.12 + 0.10 * lv.mid), lineWidth: 1.2)
                            .frame(width: orbW, height: orbH)
                            .position(x: sz.width / 2, y: sz.height * 0.52)

                        Ellipse()
                            .stroke(s.accent.opacity(0.14 + 0.14 * lv.low), lineWidth: 1.0)
                            .frame(width: orbW * 0.88, height: orbH * 0.88)
                            .rotationEffect(.degrees(sin(t * 0.4) * 8))
                            .position(x: sz.width / 2, y: sz.height * 0.52)

                        ForEach(Array(ws.enumerated()), id: \.offset) { i, w in
                            let step = 2 * Double.pi / Double(n)
                            let a = Double.pi / 2 + (Double(i) - smoothWi) * step
                            let depth = (sin(a) + 1) / 2
                            let ox = CGFloat(cos(a)) * orbW * 0.5
                            let oy = CGFloat(sin(a)) * orbH * 0.5 + CGFloat(sin(t * 1.5 + Double(i)) * 4)
                            let isCurW = (i == wi)

                            Text(s.upper ? w.uppercased() : w)
                                .font(verseFont(s.font, heroSize, .heavy))
                                .foregroundStyle(isCurW ? Color.white : Color.white.opacity(0.85))
                                .shadow(color: isCurW ? s.accent.opacity(0.95) : .clear, radius: 18)
                                .scaleEffect((0.52 + 0.62 * CGFloat(depth)) * (isCurW ? 1.06 : 1.0))
                                .opacity(0.22 + 0.78 * depth)
                                .blur(radius: isCurW ? 0 : CGFloat((1 - depth) * 2.2))
                                .position(x: sz.width / 2 + ox, y: sz.height * 0.52 + oy)
                                .zIndex(depth)
                        }
                    }
                }
                .id(index)
            }

        case .cyberpunk:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(14, min(68, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    VStack(spacing: isCompact ? 4 : max(14, sz.height * 0.032)) {
                        if !isCompact {
                            HStack(spacing: 10) {
                                Text("[ SYS // 0\(max(index + 1, 1)) ]").font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 1.0))
                                Rectangle().fill(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.45)).frame(height: 1)
                                Text("\(fmtTime(pos))").font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.42))
                            }
                            .frame(width: sz.width * 0.88)

                            if !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.35))
                                    .lineLimit(1)
                            }
                        }

                        HStack(spacing: isCompact ? 4 : 16) {
                            Text("«")
                                .font(.system(size: max(12, heroSize * 0.65), weight: .black, design: .monospaced))
                                .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.42))
                                .rotationEffect(.degrees(sin(t * 3.0) * 8.0))

                            ZStack {
                                Text(cur)
                                    .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.78))
                                    .offset(x: isCompact ? -1.5 : -3.0, y: 1)
                                    .blur(radius: isCompact ? 0.5 : 1.8)

                                Text(cur)
                                    .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.42).opacity(0.78))
                                    .offset(x: isCompact ? 1.5 : 3.0, y: -1)
                                    .blur(radius: isCompact ? 0.5 : 1.8)

                                Text(cur)
                                    .foregroundStyle(Color.white)
                                    .shadow(color: Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.85), radius: 14)
                            }
                            .font(verseFont(s.font, heroSize, .black))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.35)

                            Text("»")
                                .font(.system(size: max(12, heroSize * 0.65), weight: .black, design: .monospaced))
                                .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 1.0))
                                .rotationEffect(.degrees(-sin(t * 3.0) * 8.0))
                        }
                        .frame(maxWidth: sz.width * 0.90)
                        .id(index)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))

                        if !isCompact {
                            GeometryReader { bg in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.1)).frame(height: 3)
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color(red: 0.0, green: 0.95, blue: 1.0), Color(red: 1.0, green: 0.0, blue: 0.42)], startPoint: .leading, endPoint: .trailing))
                                        .frame(width: bg.size.width * CGFloat(progress), height: 3)
                                        .shadow(color: Color(red: 0.0, green: 0.95, blue: 1.0), radius: 6)
                                }
                            }
                            .frame(height: 3)
                            .frame(width: sz.width * 0.72)

                            if !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color(red: 0.0, green: 0.95, blue: 1.0).opacity(0.35))
                                    .lineLimit(1)
                            }
                        }
                    }
                    .frame(width: sz.width, height: sz.height)
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: index)
            }

        case .quantum:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(14, min(68, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    ZStack {
                        Canvas { c, csz in
                            let cnt = CGPoint(x: csz.width / 2, y: csz.height / 2)
                            let rX: CGFloat = csz.width * 0.40 * CGFloat(1.0 + 0.04 * pulse)
                            let rY: CGFloat = csz.height * 0.24 * CGFloat(1.0 + 0.04 * pulse)

                            for o in 0..<3 {
                                let sign: Double = o % 2 == 0 ? 1 : -1
                                let tilt = sign * (24.0 + Double(o) * 18.0) + sign * t * (14.0 + Double(o) * 4.0)
                                let col = o == 0 ? s.accent : (o == 1 ? Color.cyan : s.c(1))

                                var orbit = Path()
                                orbit.addEllipse(in: CGRect(x: -rX, y: -rY, width: rX * 2, height: rY * 2))
                                c.drawLayer { l in
                                    l.translateBy(x: cnt.x, y: cnt.y)
                                    l.rotate(by: .degrees(tilt))
                                    l.stroke(orbit, with: .color(col.opacity(0.40 + 0.18 * lv.mid)), lineWidth: isCompact ? 1 : 1.6)

                                    let a = sign * t * (2.6 + Double(o) * 0.7)
                                    let ex = cos(a) * Double(rX)
                                    let ey = sin(a) * Double(rY)
                                    let er: CGFloat = isCompact ? 2.5 : 4.5
                                    l.fill(Path(ellipseIn: CGRect(x: CGFloat(ex) - er, y: CGFloat(ey) - er, width: er * 2, height: er * 2)), with: .color(o == 0 ? Color.white : col))
                                }
                            }
                        }

                        VStack(spacing: isCompact ? 4 : max(14, sz.height * 0.04)) {
                            if !isCompact {
                                HStack {
                                    Text("ψ [QUANTUM STATE 0\(max(index + 1, 1))]")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(s.accent.opacity(0.88))
                                    Spacer()
                                    Text("ENERGY: \(String(format: "%.2f", 4.2 + lv.low * 3.5 + sin(t * 2.0) * 0.8)) eV")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.cyan)
                                }
                                .frame(width: sz.width * 0.86)
                                .padding(.top, max(24, sz.height * 0.05))
                            }

                            Spacer(minLength: 0)

                            Text(cur)
                                .font(verseFont(s.font, heroSize, .heavy))
                                .foregroundStyle(Color.white)
                                .shadow(color: s.accent.opacity(0.95), radius: 24)
                                .shadow(color: Color.cyan.opacity(0.7), radius: 10)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.35)
                                .frame(maxWidth: sz.width * 0.88)
                                .id(index)
                                .transition(.scale(scale: 0.90).combined(with: .opacity))

                            Spacer(minLength: 0)

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.35), .medium))
                                    .foregroundStyle(s.accent.opacity(0.40))
                                    .lineLimit(1)
                                    .padding(.bottom, max(24, sz.height * 0.05))
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: index)
            }

        case .whisper:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let curSize = max(13, min(54, sz.height * 0.064)) * CGFloat(s.scale)
                    let sideSize = max(9, min(30, sz.height * 0.034)) * CGFloat(s.scale)

                    ZStack {
                        // Billowing misty dust motes drifting upward across screen
                        Canvas { c, csz in
                            for i in 0..<20 {
                                let x = (sin(Double(i) * 2.1 + t * 0.25) * 0.45 + 0.5) * csz.width
                                let y = (1.0 - (t * 0.035 + Double(i) / 20.0).truncatingRemainder(dividingBy: 1.0)) * csz.height
                                let r = CGFloat(2 + (i % 3))
                                c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                       with: .color(Color.white.opacity(0.14 + 0.08 * lv.mid)))
                            }
                        }

                        VStack(spacing: isCompact ? 4 : max(16, sz.height * 0.035)) {
                            ForEach(-2...2, id: \.self) { offset in
                                let i = index + offset
                                let lineStr = (i >= 0 && i < lines.count) ? text(i) : ""
                                let isCurrent = offset == 0
                                let dist = abs(offset)
                                let driftY = sin(t * 0.9 + Double(offset) * 1.5) * (isCurrent ? 3.0 : 5.5)

                                if !lineStr.isEmpty && (!isCompact || dist <= 1) {
                                    Text(lineStr)
                                        .font(verseFont(s.font, isCurrent ? curSize : sideSize, isCurrent ? .semibold : .regular))
                                        .foregroundStyle(isCurrent ? Color.white : Color.white.opacity(max(0.10, 0.38 - Double(dist) * 0.12)))
                                        .blur(radius: isCurrent ? 0 : CGFloat(dist) * (isCompact ? 1.2 : 3.2))
                                        .scaleEffect(isCurrent ? 1.0 : (1.0 - CGFloat(dist) * 0.05))
                                        .offset(y: CGFloat(driftY))
                                        .multilineTextAlignment(.center)
                                }
                            }
                        }
                        .frame(width: sz.width * 0.88)
                        .position(x: sz.width * 0.5, y: sz.height * 0.5)
                    }
                }
                .animation(.spring(response: 0.45, dampingFraction: 0.80), value: index)
            }

        case .zen:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let dropPulse = 0.5 + 0.5 * sin(t * 2.0)

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(13, min(56, sz.height * 0.064)) * CGFloat(s.scale)

                    ZStack {
                        // Full-screen expanding Zen pond water ripples
                        Canvas { c, csz in
                            let cx = csz.width * 0.22
                            let cy = csz.height * 0.5
                            let maxR = max(csz.width, csz.height) * 0.65
                            for rIdx in 0..<4 {
                                let phase = (t * 0.22 + Double(rIdx) * 0.25).truncatingRemainder(dividingBy: 1.0)
                                let rad = max(10, CGFloat(phase) * maxR)
                                let alpha = (1.0 - phase) * (0.20 + 0.12 * lv.low)
                                c.stroke(Path(ellipseIn: CGRect(x: cx - rad, y: cy - rad, width: rad * 2, height: rad * 2)),
                                         with: .color(s.accent.opacity(alpha)), lineWidth: 1.4)
                            }
                        }

                        HStack(spacing: isCompact ? 10 : sz.width * 0.04) {
                            VStack(spacing: 0) {
                                Circle()
                                    .fill(s.accent.opacity(0.88))
                                    .frame(width: (isCompact ? 5 : 9) + 3 * CGFloat(dropPulse), height: (isCompact ? 5 : 9) + 3 * CGFloat(dropPulse))
                                    .shadow(color: s.accent.opacity(0.85), radius: 10)

                                Rectangle()
                                    .fill(LinearGradient(colors: [s.accent.opacity(0.80), s.accent.opacity(0.18), .clear], startPoint: .top, endPoint: .bottom))
                                    .frame(width: isCompact ? 1.0 : 2.0, height: sz.height * 0.52)
                            }

                            VStack(alignment: .leading, spacing: isCompact ? 3 : max(14, sz.height * 0.03)) {
                                if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                    Text(text(index - 1))
                                        .font(verseFont(s.font, max(13, heroSize * 0.40), .light))
                                        .foregroundStyle(Color.white.opacity(0.32))
                                        .lineLimit(1)
                                }

                                Text(cur)
                                    .font(verseFont(s.font, heroSize, .light))
                                    .foregroundStyle(Color.white)
                                    .lineSpacing(6)
                                    .minimumScaleFactor(0.4)
                                    .shadow(color: Color.black.opacity(0.8), radius: 5)
                                    .id(index)
                                    .transition(.opacity.combined(with: .offset(x: 8)))

                                if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                    Text(text(index + 1))
                                        .font(verseFont(s.font, max(13, heroSize * 0.40), .light))
                                        .foregroundStyle(Color.white.opacity(0.32))
                                        .lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.horizontal, isCompact ? 10 : sz.width * 0.08)
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: index)
            }

        case .prism:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let split: CGFloat = 3.5

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(15, min(72, min(sz.width * 0.088, sz.height * 0.13))) * CGFloat(s.scale)

                    ZStack {
                        // Rotating Diamond Glass Facets across whole screen
                        Canvas { c, csz in
                            let cnt = CGPoint(x: csz.width / 2, y: csz.height / 2)
                            let rad = min(csz.width, csz.height) * 0.42
                            for f in 0..<3 {
                                let a = t * (0.20 + Double(f) * 0.12) * (f % 2 == 0 ? 1 : -1)
                                let scale = 1.0 - CGFloat(f) * 0.22
                                let r = rad * scale
                                c.drawLayer { l in
                                    l.translateBy(x: cnt.x, y: cnt.y)
                                    l.rotate(by: .radians(a))
                                    var d = Path()
                                    d.move(to: CGPoint(x: 0, y: -r))
                                    d.addLine(to: CGPoint(x: r * 1.15, y: 0))
                                    d.addLine(to: CGPoint(x: 0, y: r))
                                    d.addLine(to: CGPoint(x: -r * 1.15, y: 0))
                                    d.closeSubpath()
                                    l.stroke(d, with: .color(Color.white.opacity(0.10 + 0.10 * lv.high)), lineWidth: 1.2)
                                }
                            }
                        }

                        VStack(spacing: isCompact ? 4 : max(16, sz.height * 0.04)) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .semibold))
                                    .foregroundStyle(Color.white.opacity(0.28))
                                    .lineLimit(1)
                            }

                            ZStack {
                                Text(cur)
                                    .foregroundStyle(Color.red)
                                    .offset(x: isCompact ? -1.5 : -split, y: CGFloat(sin(t * 2.0) * 1.5))
                                    .blendMode(.screen)

                                Text(cur)
                                    .foregroundStyle(Color.cyan)
                                    .offset(x: isCompact ? 1.5 : split, y: CGFloat(-sin(t * 2.0) * 1.5))
                                    .blendMode(.screen)

                                Text(cur)
                                    .foregroundStyle(Color.white)
                            }
                            .font(verseFont(s.font, heroSize, .heavy))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.35)
                            .frame(maxWidth: sz.width * 0.88)
                            .id(index)
                            .transition(.scale(scale: 0.94).combined(with: .opacity))

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .semibold))
                                    .foregroundStyle(Color.white.opacity(0.28))
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: index)
            }

        case .aurora:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let shift = sin(t * 0.8) * 0.35

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(15, min(68, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    VStack(spacing: isCompact ? 4 : max(18, sz.height * 0.04)) {
                        if !isCompact && !text(index - 1).isEmpty && index > 0 {
                            Text(text(index - 1))
                                .font(verseFont(s.font, max(13, heroSize * 0.36), .medium).italic())
                                .foregroundStyle(Color(red: 0.2, green: 0.95, blue: 0.7).opacity(0.32))
                                .lineLimit(1)
                        }

                        Text(cur)
                            .font(verseFont(s.font, heroSize, .bold).italic())
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color(red: 0.2, green: 1.0, blue: 0.72), Color(red: 0.3, green: 0.72, blue: 1.0), Color(red: 0.82, green: 0.42, blue: 1.0)],
                                    startPoint: UnitPoint(x: 0.2 + shift, y: 0),
                                    endPoint: UnitPoint(x: 0.8 - shift, y: 1)
                                )
                            )
                            .shadow(color: Color(red: 0.2, green: 0.92, blue: 0.72).opacity(0.75), radius: 22)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.35)
                            .frame(maxWidth: sz.width * 0.88)
                            .offset(y: CGFloat(sin(t * 1.1) * (isCompact ? 1.5 : 4)))
                            .id(index)
                            .transition(.scale(scale: 0.95).combined(with: .opacity))

                        if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                            Text(text(index + 1))
                                .font(verseFont(s.font, max(13, heroSize * 0.36), .medium).italic())
                                .foregroundStyle(Color(red: 0.3, green: 0.72, blue: 1.0).opacity(0.32))
                                .lineLimit(1)
                        }
                    }
                    .frame(width: sz.width, height: sz.height)
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.80), value: index)
            }

        case .cassette:
            CassetteTapeView(title: cur, artist: text(index + 1), progress: progress, accent: s.accent, animated: animated)
                .id(index)
                .transition(.scale(scale: 0.95).combined(with: .opacity))

        case .spotlight:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let pulse = lv.low
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(15, min(68, min(sz.width * 0.085, sz.height * 0.12))) * CGFloat(s.scale)

                    ZStack {
                        Canvas { c, canvasSize in
                            let sway = sin(t * 0.45) * canvasSize.width * 0.16
                            let topCenter = CGPoint(x: canvasSize.width / 2, y: 0)
                            let bottomW = canvasSize.width * 0.62
                            let b0 = CGPoint(x: canvasSize.width / 2 + sway - bottomW / 2, y: canvasSize.height)
                            let b1 = CGPoint(x: canvasSize.width / 2 + sway + bottomW / 2, y: canvasSize.height)

                            var cone = Path()
                            cone.move(to: topCenter)
                            cone.addLine(to: b0)
                            cone.addLine(to: b1)
                            cone.closeSubpath()

                            c.fill(
                                cone,
                                with: .linearGradient(
                                    Gradient(colors: [s.accent.opacity(0.36 + 0.14 * pulse), s.accent.opacity(0.08), .clear]),
                                    startPoint: topCenter,
                                    endPoint: CGPoint(x: canvasSize.width / 2 + sway, y: canvasSize.height)
                                )
                            )

                            let poolRect = CGRect(x: canvasSize.width * 0.25 + sway * 0.6, y: canvasSize.height * 0.74, width: canvasSize.width * 0.50, height: canvasSize.height * 0.26)
                            c.fill(Path(ellipseIn: poolRect), with: .radialGradient(
                                Gradient(colors: [s.accent.opacity(0.28 + 0.14 * pulse), .clear]),
                                center: CGPoint(x: canvasSize.width / 2 + sway * 0.6, y: canvasSize.height * 0.85),
                                startRadius: 0,
                                endRadius: canvasSize.width * 0.25
                            ))

                            // Floating illuminated dust motes dancing inside cone
                            for m in 0..<20 {
                                let mx = (sin(Double(m) * 1.9 + t * 0.35) * 0.34 + 0.5) * canvasSize.width
                                let my = (cos(Double(m) * 2.4 + t * 0.25) * 0.42 + 0.5) * canvasSize.height
                                c.fill(Path(ellipseIn: CGRect(x: mx - 1.5, y: my - 1.5, width: 3, height: 3)), with: .color(Color.white.opacity(0.30)))
                            }
                        }

                        VStack(spacing: isCompact ? 4 : max(16, sz.height * 0.04)) {
                            if !isCompact && !text(index - 1).isEmpty && index > 0 {
                                Text(text(index - 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color.white.opacity(0.32))
                                    .lineLimit(1)
                            }

                            Text(cur)
                                .font(verseFont(s.font, heroSize, .black))
                                .foregroundStyle(Color.white)
                                .shadow(color: Color.black.opacity(0.9), radius: 8, x: 0, y: 3)
                                .shadow(color: s.accent.opacity(0.95), radius: 26)
                                .shadow(color: .white.opacity(0.9), radius: 8)
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.35)
                                .frame(maxWidth: sz.width * 0.88)
                                .id(index)
                                .transition(.scale(scale: 0.92).combined(with: .opacity))

                            if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                                Text(text(index + 1))
                                    .font(verseFont(s.font, max(13, heroSize * 0.36), .medium))
                                    .foregroundStyle(Color.white.opacity(0.32))
                                    .lineLimit(1)
                            }
                        }
                        .frame(width: sz.width, height: sz.height)
                    }
                }
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: index)
            }

        case .magazine:
            EditorialMagazineView(cur: cur, prev: text(index - 1), next: text(index + 1), lineNum: index + 1, total: lines.count, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .ipod:
            IPodClassicView(cur: cur, next: text(index + 1), pos: pos, dur: lineDur, progress: progress, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .matrix:
            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
                let cursorOn = (Int(t * 2.8) % 2 == 0)
                let glyphs = ["ｦ", "ｱ", "ｳ", "ｴ", "ｵ", "ｶ", "ｷ", "ｹ", "ｺ", "0", "1", "7", "9", "X", "Z"]
                let elapsed = (index >= 0 && index < lines.count) ? max(0, pos - lines[index].time) : 0
                let decodeProgress = min(1.0, elapsed / 0.55)
                let decodedCur: String = {
                    if !animated || decodeProgress >= 1.0 { return cur }
                    let chars = Array(cur)
                    let locked = Int(Double(chars.count) * decodeProgress)
                    return String(chars.enumerated().map { idx, ch in
                        if ch == " " || idx < locked { return ch }
                        let gi = (idx * 7 + Int(t * 22)) % glyphs.count
                        return Character(glyphs[gi])
                    })
                }()

                GeometryReader { geo in
                    let sz = geo.size
                    let isCompact = sz.height < 150
                    let heroSize = max(13, min(56, sz.height * 0.068)) * CGFloat(s.scale)

                    VStack(alignment: .leading, spacing: isCompact ? 4 : max(16, sz.height * 0.036)) {
                        if !isCompact && !text(index - 1).isEmpty && index > 0 {
                            Text(text(index - 1))
                                .font(.system(size: max(12, heroSize * 0.36), weight: .medium, design: .monospaced))
                                .foregroundStyle(Color(red: 0.0, green: 0.9, blue: 0.3).opacity(0.38))
                                .lineLimit(1)
                        }

                        HStack(alignment: .top, spacing: isCompact ? 4 : 12) {
                            Text(">")
                                .font(.system(size: heroSize * 0.85, weight: .black, design: .monospaced))
                                .foregroundStyle(Color(red: 0.0, green: 1.0, blue: 0.4))
                                .shadow(color: Color(red: 0.0, green: 1.0, blue: 0.4), radius: 8)

                            Text(decodedCur + (cursorOn ? " █" : ""))
                                .font(.system(size: heroSize, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white)
                                .shadow(color: Color(red: 0.0, green: 1.0, blue: 0.35), radius: 18 * (1.0 + 0.2 * lv.low))
                                .multilineTextAlignment(.leading)
                                .minimumScaleFactor(0.35)
                        }
                        .frame(maxWidth: sz.width * 0.88, alignment: .leading)
                        .id(index)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.94).combined(with: .opacity).combined(with: .offset(x: -10)),
                            removal: .opacity
                        ))

                        if !isCompact && !text(index + 1).isEmpty && index + 1 < lines.count {
                            Text(text(index + 1))
                                .font(.system(size: max(12, heroSize * 0.36), weight: .medium, design: .monospaced))
                                .foregroundStyle(Color(red: 0.0, green: 0.9, blue: 0.3).opacity(0.38))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, isCompact ? 10 : sz.width * 0.06)
                    .frame(width: sz.width, height: sz.height, alignment: .leading)
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.78), value: index)
            }

        case .horizon:
            HorizonThemeView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .disc:
            CompactDiscView(cur: cur, next: text(index + 1), index: index + 1, total: lines.count, progress: progress, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.scale(scale: 0.94).combined(with: .opacity))

        case .cotodama:
            CotodamaEngineView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .cotodamaVisualizer:
            CotodamaVisualizerThemeView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .cotodamaCanvas:
            let p = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: wordsOf(cur).count).spokenProgress
            CotodamaCanvasView(cur: cur, next: text(index + 1), index: index, progress: p, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.96)),
                    removal: .opacity.combined(with: .scale(scale: 1.02))
                ))

        case .cotodamaFlow:
            let p = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: wordsOf(cur).count).spokenProgress
            CotodamaFlowView(cur: cur, prev: text(index - 1), next: text(index + 1), index: index, progress: p, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .cotodamaBeat:
            let p = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: wordsOf(cur).count).spokenProgress
            CotodamaBeatView(cur: cur, next: text(index + 1), index: index, progress: p, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.scale(scale: 1.04).combined(with: .opacity))

        case .cotodamaBox:
            let p = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: wordsOf(cur).count).spokenProgress
            CotodamaBoxView(cur: cur, next: text(index + 1), index: index, progress: p, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .kineticNeon:
            KineticNeonCascadeView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .appleMaps:
            AppleMapsCardView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.scale(scale: 0.94).combined(with: .opacity))

        case .imessage:
            IMessageLyricsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .audioCorona:
            AudioCoronaOrbView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .kineticGrid:
            KineticPosterGridView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .zeroGravity:
            ZeroGravityWordsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .hyperTunnel:
            HyperdriveTunnelView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s)
                .id(index)
                .transition(.opacity)

        case .newspaper:
            NewspaperLyricsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s, isLockOverlay: isLockOverlay)
                .id(index)
                .transition(.opacity)

        case .bookHighlight:
            BookHighlightLyricsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s, isLockOverlay: isLockOverlay)
                .id(index)
                .transition(.opacity)

        case .acidPop:
            AcidPopLyricsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s, isLockOverlay: isLockOverlay)
                .id(index)
                .transition(.opacity)

        case .watermarkEcho:
            WatermarkEchoLyricsView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s, isLockOverlay: isLockOverlay)
                .id(index)
                .transition(.opacity)

        case .editorialFlip:
            EditorialPolarityView(lines: lines, index: index, pos: pos, accent: s.accent, animated: animated, s: s, isLockOverlay: isLockOverlay)
                .id(index)
                .transition(.opacity)
        }
    }
}

struct CassetteTapeView: View {
    let title: String
    let artist: String
    let progress: Double
    let accent: Color
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let spin = animated && NowPlaying.shared.isPlaying ? t * 140.0 : 0.0

            GeometryReader { geo in
                let sz = geo.size
                let isCompact = sz.height < 150
                let deckW = isCompact ? sz.width * 0.88 : min(sz.width * 0.62, sz.height * 1.10)
                let deckH = deckW * 0.58
                let reelR = deckH * 0.28

                ZStack {
                    // Audio-reactive glow halo behind full cassette deck
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(accent.opacity(0.16 + 0.16 * lv.low))
                        .frame(width: deckW * 1.08, height: deckH * 1.12)
                        .blur(radius: isCompact ? 8 : 44)
                        .scaleEffect(1.0 + 0.03 * lv.low)

                    VStack(spacing: isCompact ? 4 : max(14, sz.height * 0.03)) {
                        ZStack {
                            RoundedRectangle(cornerRadius: deckH * 0.08, style: .continuous)
                                .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.07)], startPoint: .top, endPoint: .bottom))
                                .overlay(RoundedRectangle(cornerRadius: deckH * 0.08, style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1.5))
                                .frame(width: deckW, height: deckH)
                                .shadow(color: .black.opacity(0.65), radius: isCompact ? 6 : 28, y: isCompact ? 2 : 12)

                            VStack(spacing: deckH * 0.05) {
                                // Mixtape Sticker Label
                                VStack(spacing: 3) {
                                    if !isCompact {
                                        HStack {
                                            Text("SIDE A").font(.system(size: max(8, deckH * 0.04), weight: .black, design: .monospaced))
                                                .foregroundStyle(Color.black.opacity(0.6))
                                            Spacer()
                                            Text("C-90 CHROME BIAS").font(.system(size: max(8, deckH * 0.036), weight: .bold, design: .monospaced))
                                                .foregroundStyle(Color.black.opacity(0.5))
                                        }
                                    }
                                    Text(title)
                                        .font(.system(size: max(10, deckH * 0.105), weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(white: 0.1))
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, deckW * 0.04)
                                .padding(.vertical, deckH * 0.04)
                                .frame(width: deckW * 0.86)
                                .background(Color(white: 0.93), in: RoundedRectangle(cornerRadius: deckH * 0.04, style: .continuous))

                                // Center Window with Proportional Reels & Stereo VU Bars
                                ZStack {
                                    RoundedRectangle(cornerRadius: deckH * 0.05, style: .continuous)
                                        .fill(Color.black.opacity(0.88))
                                        .overlay(RoundedRectangle(cornerRadius: deckH * 0.05, style: .continuous).stroke(Color.white.opacity(0.16), lineWidth: 1))
                                        .frame(width: deckW * 0.78, height: deckH * 0.44)

                                    HStack(spacing: deckW * 0.08) {
                                        // Left Reel
                                        ZStack {
                                            Circle().fill(Color(red: 0.35, green: 0.18, blue: 0.12))
                                                .frame(width: reelR * CGFloat(1.3 - 0.42 * progress), height: reelR * CGFloat(1.3 - 0.42 * progress))
                                            Circle().fill(Color.white).frame(width: reelR * 0.62, height: reelR * 0.62)
                                            ForEach(0..<6, id: \.self) { i in
                                                Rectangle().fill(Color.black).frame(width: max(1.5, reelR * 0.08), height: reelR * 0.20)
                                                    .offset(y: -reelR * 0.24)
                                                    .rotationEffect(.degrees(Double(i) * 60))
                                            }
                                        }
                                        .rotationEffect(.degrees(spin))

                                        // Live VU Meter & Counter
                                        if !isCompact {
                                            VStack(spacing: 4) {
                                                HStack(alignment: .bottom, spacing: 2.5) {
                                                    ForEach(0..<5, id: \.self) { b in
                                                        let e = min(1.0, (b % 2 == 0 ? lv.low : lv.mid) * 0.8 + 0.2 * abs(sin(t * 7 + Double(b))))
                                                        RoundedRectangle(cornerRadius: 1).fill(accent)
                                                            .frame(width: max(2, deckW * 0.01), height: max(3, deckH * 0.14 * CGFloat(e)))
                                                    }
                                                }
                                                .frame(height: deckH * 0.15, alignment: .bottom)
                                                Text(String(format: "%03d", Int(progress * 100)))
                                                    .font(.system(size: max(9, deckH * 0.055), weight: .bold, design: .monospaced))
                                                    .foregroundStyle(accent)
                                            }
                                        }

                                        // Right Reel
                                        ZStack {
                                            Circle().fill(Color(red: 0.35, green: 0.18, blue: 0.12))
                                                .frame(width: reelR * CGFloat(0.88 + 0.42 * progress), height: reelR * CGFloat(0.88 + 0.42 * progress))
                                            Circle().fill(Color.white).frame(width: reelR * 0.62, height: reelR * 0.62)
                                            ForEach(0..<6, id: \.self) { i in
                                                Rectangle().fill(Color.black).frame(width: max(1.5, reelR * 0.08), height: reelR * 0.20)
                                                    .offset(y: -reelR * 0.24)
                                                    .rotationEffect(.degrees(Double(i) * 60))
                                            }
                                        }
                                        .rotationEffect(.degrees(spin))
                                    }
                                }
                            }
                        }

                        if !isCompact {
                            VStack(spacing: 6) {
                                Text(title)
                                    .font(.system(size: max(18, min(38, sz.height * 0.044)), weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .shadow(color: accent.opacity(0.65), radius: 12)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .frame(maxWidth: sz.width * 0.86)

                                if !artist.isEmpty {
                                    Text(artist)
                                        .font(.system(size: max(13, min(22, sz.height * 0.026)), weight: .medium, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.45))
                                        .lineLimit(1)
                                        .frame(maxWidth: sz.width * 0.86)
                                }
                            }
                        }
                    }
                    .frame(width: sz.width, height: sz.height)
                }
            }
        }
    }
}

struct EditorialMagazineView: View {
    let cur: String
    let prev: String
    let next: String
    let lineNum: Int
    let total: Int
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let sz = geo.size
                let isCompact = sz.height < 150
                let heroSize = max(12, min(52, min(sz.width * 0.055, sz.height * 0.088))) * CGFloat(s.scale)
                let dropSize = heroSize * 1.85

                ZStack {
                    // Ambient animated warm reading light sweeping across editorial spread
                    RadialGradient(
                        colors: [accent.opacity(0.10 + 0.06 * lv.low), .clear],
                        center: UnitPoint(x: 0.35 + 0.22 * sin(t * 0.28), y: 0.45 + 0.14 * cos(t * 0.22)),
                        startRadius: 20,
                        endRadius: max(sz.width, sz.height) * 0.72
                    )

                    VStack(alignment: .leading, spacing: isCompact ? 4 : max(14, sz.height * 0.03)) {
                    if !isCompact {
                        HStack {
                            Text("THE LYRIC REVIEW").font(.system(size: max(11, sz.height * 0.020), weight: .black, design: .serif)).tracking(3)
                            Spacer()
                            Text("VOL. \(max(1, lineNum)) // \(total)").font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(accent)
                        }
                        .padding(.bottom, 8)
                        .overlay(Rectangle().fill(Color.white.opacity(0.22)).frame(height: 1), alignment: .bottom)
                    }

                    HStack(alignment: .top, spacing: isCompact ? 8 : sz.width * 0.04) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top, spacing: isCompact ? 3 : 10) {
                                if let firstChar = cur.first {
                                    Text(String(firstChar))
                                        .font(.system(size: dropSize, weight: .bold, design: .serif))
                                        .foregroundStyle(accent)
                                        .shadow(color: accent.opacity(0.6), radius: isCompact ? 3 : 14 * (1.0 + 0.3 * lv.low))
                                        .lineLimit(1)
                                    Text(String(cur.dropFirst()))
                                        .font(verseFont(s.font, heroSize, .bold))
                                        .foregroundStyle(Color.white)
                                        .minimumScaleFactor(0.4)
                                } else {
                                    Text(cur).font(verseFont(s.font, heroSize, .bold))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if !isCompact {
                            Rectangle().fill(Color.white.opacity(0.14)).frame(width: 1, height: sz.height * 0.44)

                            VStack(alignment: .leading, spacing: 16) {
                                Text("COMING UP:").font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                Text(next.isEmpty ? "—" : next)
                                    .font(verseFont(s.font, max(14, heroSize * 0.46), .medium))
                                    .foregroundStyle(Color.white.opacity(0.62))
                                    .lineLimit(4)

                                Spacer()

                                // Animated Audio Barcode Equalizer
                                HStack(alignment: .bottom, spacing: 2.5) {
                                    ForEach(0..<22, id: \.self) { k in
                                        let band = k < 7 ? lv.low : (k < 15 ? lv.mid : lv.high)
                                        let bh = max(8, CGFloat(band * 24 + abs(sin(t * 5.0 + Double(k))) * 14))
                                        Rectangle().fill(k % 3 == 0 ? accent.opacity(0.85) : Color.white.opacity(0.35))
                                            .frame(width: CGFloat(k % 2 == 0 ? 3.5 : 2.0), height: bh)
                                    }
                                }
                                .frame(height: 38, alignment: .bottom)
                            }
                            .frame(width: min(260, sz.width * 0.28), alignment: .leading)
                        }
                    }
                    .frame(maxWidth: sz.width * 0.90)
                }
                .padding(.horizontal, isCompact ? 10 : sz.width * 0.06)
                .frame(width: sz.width, height: sz.height)
                }
            }
        }
    }
}

struct IPodClassicView: View {
    let cur: String
    let next: String
    let pos: Double
    let dur: Double
    let progress: Double
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let sheenX = CGFloat((t * 0.35).truncatingRemainder(dividingBy: 2.0) - 0.5)

            GeometryReader { geo in
                let sz = geo.size
                let isCompact = sz.height < 150
                let lcdW = isCompact ? sz.width * 0.84 : min(sz.width * 0.72, sz.height * 1.15)
                let lcdH = isCompact ? sz.height * 0.60 : lcdW * 0.58
                let wheelDiam = isCompact ? sz.height * 0.24 : min(sz.height * 0.24, 150)

                ZStack {
                    RadialGradient(
                        colors: [s.accent.opacity(0.16 + 0.10 * lv.low), .clear],
                        center: UnitPoint(x: 0.5 + 0.12 * sin(t * 0.3), y: 0.45),
                        startRadius: 20,
                        endRadius: max(sz.width, sz.height) * 0.68
                    )

                    VStack(spacing: isCompact ? 4 : sz.height * 0.03) {
                    // Crisp Scaled iPod LCD Screen
                    VStack(spacing: 0) {
                        if !isCompact {
                            HStack {
                                Image(systemName: NowPlaying.shared.isPlaying ? "play.fill" : "pause.fill").font(.system(size: 10))
                                Spacer()
                                Text("Now Playing").font(.system(size: max(11, lcdH * 0.06), weight: .bold))
                                Spacer()
                                Image(systemName: "battery.75").font(.system(size: 12))
                            }
                            .foregroundStyle(Color.black.opacity(0.85))
                            .padding(.horizontal, 14).padding(.vertical, 6)
                            .background(LinearGradient(colors: [Color(red: 0.85, green: 0.90, blue: 0.98), Color(red: 0.65, green: 0.75, blue: 0.90)], startPoint: .top, endPoint: .bottom))
                            .overlay(Rectangle().fill(Color.black.opacity(0.2)).frame(height: 1), alignment: .bottom)
                        }

                        VStack(spacing: isCompact ? 2 : 12) {
                            Spacer(minLength: 0)
                            Text(cur)
                                .font(.system(size: max(11, lcdH * 0.145) * CGFloat(s.scale), weight: .bold))
                                .foregroundStyle(Color.black.opacity(0.92))
                                .multilineTextAlignment(.center)
                                .minimumScaleFactor(0.35)
                                .padding(.horizontal, isCompact ? 6 : 24)
                            if !isCompact && !next.isEmpty {
                                Text(next)
                                    .font(.system(size: max(11, lcdH * 0.065), weight: .regular))
                                    .foregroundStyle(Color.black.opacity(0.45))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)

                            if !isCompact {
                                VStack(spacing: 4) {
                                    GeometryReader { g in
                                        ZStack(alignment: .leading) {
                                            RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.15))
                                            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.2, green: 0.5, blue: 0.9))
                                                .frame(width: g.size.width * CGFloat(progress))
                                            Image(systemName: "suit.diamond.fill")
                                                .font(.system(size: 10))
                                                .foregroundStyle(Color(red: 0.1, green: 0.4, blue: 0.85))
                                                .offset(x: max(0, g.size.width * CGFloat(progress) - 5))
                                        }
                                    }
                                    .frame(height: 6)

                                    HStack {
                                        Text(fmtTime(pos))
                                        Spacer()
                                        Text("-\(fmtTime(max(0, dur - pos)))")
                                    }
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(Color.black.opacity(0.6))
                                }
                                .padding(.horizontal, 18).padding(.bottom, 12)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(red: 0.92, green: 0.95, blue: 0.98))
                        .overlay(
                            LinearGradient(colors: [.clear, Color.white.opacity(0.28), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                                .offset(x: sheenX * lcdW)
                                .allowsHitTesting(false)
                        )
                    }
                    .frame(width: lcdW, height: lcdH)
                    .clipShape(RoundedRectangle(cornerRadius: isCompact ? 6 : 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: isCompact ? 6 : 16, style: .continuous).stroke(Color.white.opacity(0.35), lineWidth: isCompact ? 1 : 2))
                    .shadow(color: s.accent.opacity(0.25 * lv.low), radius: 26)
                    .shadow(color: .black.opacity(0.55), radius: 22, y: 10)

                    if !isCompact {
                        ZStack {
                            Circle().fill(Color(white: 0.22)).frame(width: wheelDiam, height: wheelDiam)
                                .overlay(Circle().stroke(Color.white.opacity(0.14 + 0.14 * lv.low), lineWidth: 1.2))
                            Circle().fill(Color(white: 0.30)).frame(width: wheelDiam * 0.38, height: wheelDiam * 0.38)
                            Text("MENU").font(.system(size: max(8, wheelDiam * 0.07), weight: .bold)).foregroundStyle(Color.white.opacity(0.65)).offset(y: -wheelDiam * 0.32)
                            Image(systemName: "forward.end.alt.fill").font(.system(size: max(8, wheelDiam * 0.08))).foregroundStyle(Color.white.opacity(0.65)).offset(x: wheelDiam * 0.32)
                            Image(systemName: "backward.end.alt.fill").font(.system(size: max(8, wheelDiam * 0.08))).foregroundStyle(Color.white.opacity(0.65)).offset(x: -wheelDiam * 0.32)
                            Image(systemName: "playpause.fill").font(.system(size: max(8, wheelDiam * 0.08))).foregroundStyle(Color.white.opacity(0.65)).offset(y: wheelDiam * 0.32)
                        }
                        .scaleEffect(1.0 + 0.02 * lv.low)
                    }
                }
                .frame(width: sz.width, height: sz.height)
                }
            }
        }
    }
}

struct CompactDiscView: View {
    @ObservedObject var np = NowPlaying.shared
    let cur: String
    let next: String
    let index: Int
    let total: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !np.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let spin = animated && np.isPlaying ? np.position(at: ctx.date) * 85.0 : 0.0

            GeometryReader { geo in
                let sz = geo.size
                let isCompact = sz.height < 150
                let discSize = isCompact ? min(sz.width * 0.38, sz.height * 0.76) : min(sz.width * 0.42, sz.height * 0.64)
                let innerArt = discSize * 0.93
                let heroSize = max(12, min(52, sz.height * 0.058)) * CGFloat(s.scale)

                HStack(spacing: isCompact ? 8 : sz.width * 0.05) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.22 + 0.18 * lv.high))
                            .frame(width: discSize * 1.12, height: discSize * 1.12)
                            .blur(radius: isCompact ? 8 : 38)

                        Circle()
                            .fill(RadialGradient(colors: [Color(white: 0.94), Color(white: 0.74), Color(white: 0.88)], center: .center, startRadius: discSize * 0.43, endRadius: discSize * 0.5))
                            .frame(width: discSize, height: discSize)
                            .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1.2))
                            .shadow(color: .black.opacity(0.45), radius: isCompact ? 6 : 22, y: isCompact ? 2 : 10)

                        Group {
                            if let art = np.artwork, np.artworkTrack == np.track {
                                Image(nsImage: art)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: innerArt, height: innerArt)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(LinearGradient(colors: [accent, np.colors.count > 1 ? np.colors[1] : .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: innerArt, height: innerArt)
                            }
                        }

                        Circle()
                            .fill(AngularGradient(colors: [
                                .clear,
                                Color(red: 1.0, green: 0.2, blue: 0.4).opacity(0.26),
                                Color(red: 1.0, green: 0.8, blue: 0.2).opacity(0.30),
                                Color(red: 0.2, green: 0.9, blue: 0.6).opacity(0.26),
                                Color(red: 0.2, green: 0.6, blue: 1.0).opacity(0.30),
                                Color(red: 0.8, green: 0.3, blue: 0.9).opacity(0.26),
                                .clear
                            ], center: .center))
                            .frame(width: innerArt, height: innerArt)
                            .blendMode(.screen)

                        Circle()
                            .fill(AngularGradient(colors: [.clear, Color.white.opacity(0.38), .clear, Color.white.opacity(0.38), .clear], center: .center))
                            .frame(width: innerArt, height: innerArt)
                            .blendMode(.overlay)

                        ForEach([0.85, 0.72, 0.58, 0.45], id: \.self) { frac in
                            Circle()
                                .stroke(Color.white.opacity(0.14), lineWidth: 0.8)
                                .frame(width: discSize * frac, height: discSize * frac)
                        }

                        Circle()
                            .fill(RadialGradient(colors: [Color.black.opacity(0.45), Color.white.opacity(0.18), Color.black.opacity(0.35)], center: .center, startRadius: discSize * 0.07, endRadius: discSize * 0.17))
                            .frame(width: discSize * 0.34, height: discSize * 0.34)
                            .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 1))

                        Circle()
                            .fill(Color.black.opacity(0.75))
                            .frame(width: discSize * 0.21, height: discSize * 0.21)
                            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.8))

                        Circle()
                            .fill(Color(white: 0.08))
                            .frame(width: discSize * 0.11, height: discSize * 0.11)
                            .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1.2))
                    }
                    .scaleEffect(1.0 + 0.03 * lv.low)
                    .rotationEffect(.degrees(spin))

                    VStack(alignment: .leading, spacing: isCompact ? 3 : 16) {
                        if !isCompact {
                            HStack(spacing: 8) {
                                Text("COMPACT DISC DIGITAL AUDIO")
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                Spacer()
                                Text("TRK \(index)/\(total)")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(accent)
                            }
                        }

                        Text(cur)
                            .font(verseFont(s.font, heroSize, .heavy))
                            .foregroundStyle(Color.white)
                            .shadow(color: accent.opacity(0.75), radius: 14)
                            .minimumScaleFactor(0.4)

                        if !isCompact && !next.isEmpty {
                            Text(next)
                                .font(verseFont(s.font, max(13, heroSize * 0.42), .medium))
                                .foregroundStyle(Color.white.opacity(0.42))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, isCompact ? 8 : sz.width * 0.06)
                .frame(width: sz.width, height: sz.height)
            }
        }
    }
}

struct StarShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let big = min(r.width, r.height) / 2
        let small = big * 0.16
        for i in 0..<8 {
            let a = Double(i) * .pi / 4 - .pi / 2
            let rad = i % 2 == 0 ? big : small
            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * rad, y: c.y + CGFloat(sin(a)) * rad)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// Needle-style "Stars": fluid celestial constellation where lyrics illuminate as glowing stars
/// scattered in 2D space across the entire screen. The current sung word ignites as a brilliant
/// celestial beacon with diffraction flares, breathing auras, and expanding gravitational pulse rings.
struct Constellation: View, Equatable {
    struct Tok: Identifiable, Equatable {
        let id: Int; let text: String; let x: Double; let y: Double
        let d: Double; let age: Int; let current: Bool
    }

    var lines: [LyricLine] = []
    var index: Int = -1
    var pos: Double = 0
    var s: LStyle
    var animated: Bool = true
    var toks: [Tok] = []

    init(lines: [LyricLine], index: Int, pos: Double, s: LStyle, animated: Bool = true) {
        self.lines = lines
        self.index = index
        self.pos = pos
        self.s = s
        self.animated = animated
        self.toks = []
    }

    init(toks: [Tok], s: LStyle, animated: Bool = true) {
        self.lines = []
        self.index = -1
        self.pos = 0
        self.s = s
        self.animated = animated
        self.toks = toks
    }

    static func == (a: Constellation, b: Constellation) -> Bool {
        a.index == b.index && abs(a.pos - b.pos) < 0.005 && a.s.accent == b.s.accent && a.s.font == b.s.font && a.s.scale == b.s.scale && a.animated == b.animated
    }

    private func wordsOf(_ t: String) -> [String] {
        t.split(separator: " ").map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)).isEmpty }
    }

    private func jit(_ a: Int, _ b: Int) -> Double {
        let x = sin(Double(a) * 12.9898 + Double(b) * 78.233) * 43758.5453
        return (x - x.rounded(.down)) * 2 - 1
    }

    var body: some View {
        let k_scale = s.scale < 0.4 ? 0.7 : s.scale
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : pos
            Canvas { c, sz in
                // 1. Ambient celestial micro-stars (ensures depth across all backgrounds and desktop mode)
                for i in 0..<36 {
                    let ax = Double((i * 4919) % 1000) / 1000.0
                    let ay = Double((i * 84729) % 997) / 997.0
                    let spd = 0.8 + 1.2 * Double((i * 37) % 50) / 50.0
                    let ph = Double((i * 71) % 100) / 100.0 * .pi * 2
                    let tw = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * spd + ph))
                    let r: CGFloat = (i % 5 == 0) ? 1.6 : 1.0
                    c.fill(Path(ellipseIn: CGRect(x: ax * sz.width - r, y: ay * sz.height - r, width: r * 2, height: r * 2)),
                           with: .color(Color.white.opacity(tw * 0.5)))
                }

                // If fallback toks provided and no lines
                if lines.isEmpty && !toks.isEmpty {
                    renderLegacyToks(c: c, sz: sz, t: t, k_scale: k_scale)
                    return
                }

                // Empty / idle state (No solitary dot)
                guard index >= 0, index < lines.count else {
                    let center = CGPoint(x: sz.width * 0.5, y: sz.height * 0.5)
                    let label = Text("♪").font(verseFont(s.font, 28 * CGFloat(k_scale), .medium)).foregroundColor(s.accent.opacity(0.45))
                    c.draw(label, at: center, anchor: .center)
                    return
                }

                // Active line calculations
                let curLine = lines[index]
                let nextTime = index + 1 < lines.count ? lines[index + 1].time : curLine.time + 4.0
                let lineDur = max(1.0, nextTime - curLine.time)
                let starLeadTime: Double = 0.45
                let realPos = animated ? (NowPlaying.shared.position(at: ctx.date) + LyricsStore.shared.totalOffset + starLeadTime) : (pos + starLeadTime)
                let elapsed = max(0, realPos - curLine.time)

                let curWords = wordsOf(curLine.text)
                let totalWords = max(1, curWords.count)

                // Natural word pacing: each word gets ~0.38s, capped so all words finish
                // within 70% of the line duration (the rest is hold time on the last word).
                let naturalWordDur = 0.38
                let spokenDur = min(lineDur * 0.70, naturalWordDur * Double(totalWords))
                let wordPos: Double
                if elapsed >= spokenDur {
                    wordPos = Double(totalWords) - 0.001
                } else {
                    wordPos = min(Double(totalWords) - 0.001, (elapsed / spokenDur) * Double(totalWords))
                }
                let curWordIdx = min(totalWords - 1, max(0, Int(wordPos)))
                let wordFraction = wordPos - Double(curWordIdx)

                // Deterministic seed helper
                func seedOf(_ l: Int, _ w: Int, _ t: String) -> Int {
                    var h = (l * 997) ^ (w * 101)
                    for b in t.utf8 { h = (h &* 31) &+ Int(b) }
                    return abs(h)
                }

                struct StarNode {
                    let id: Int
                    let text: String
                    var pt: CGPoint
                    let lineDiff: Int
                    let isCurrent: Bool
                    let isPast: Bool
                    let isNext: Bool
                    let hasDiamondStar: Bool
                }

                // Collect sequential words to render
                var allWordItems: [(lineDiff: Int, wordIdx: Int, text: String, lineIdx: Int)] = []

                // Previous line (last 2-3 words)
                if index > 0 && index - 1 < lines.count {
                    let prevWords = wordsOf(lines[index - 1].text)
                    let takeCount = min(3, prevWords.count)
                    let startIdx = max(0, prevWords.count - takeCount)
                    for k in startIdx..<prevWords.count {
                        allWordItems.append((-1, k, prevWords[k], index - 1))
                    }
                }

                // Current line (all words)
                for (k, w) in curWords.enumerated() {
                    allWordItems.append((0, k, w, index))
                }

                // Next line (first 2 words as upcoming beacons)
                if index + 1 < lines.count {
                    let nextWords = wordsOf(lines[index + 1].text)
                    let takeCount = min(2, nextWords.count)
                    for k in 0..<takeCount {
                        allWordItems.append((1, k, nextWords[k], index + 1))
                    }
                }

                guard !allWordItems.isEmpty else { return }

                // Whole-Screen Celestial Sky Bounds (no arbitrary vertical clamping!)
                let minX = sz.width * 0.08
                let maxX = sz.width * 0.92
                let minY = sz.height * 0.12
                let maxY = sz.height * 0.86

                // 1. Organic panoramic celestial distribution across the whole screen
                var points: [CGPoint] = []
                let totalCount = allWordItems.count
                for (i, item) in allWordItems.enumerated() {
                    let u = Double(i) / Double(max(1, totalCount - 1))
                    let seed = seedOf(item.lineIdx, item.wordIdx, item.text)
                    let jx = (Double(seed % 1000) / 1000.0 - 0.5) * 0.14
                    let jy = (Double((seed / 1000) % 1000) / 1000.0 - 0.5) * 0.28

                    let wave = sin(u * .pi * 2.2 + Double(item.lineIdx % 5) * 1.35) * 0.36
                    let driftX = animated ? sin(t * 0.42 + Double(seed % 97)) * Double(sz.width) * 0.006 : 0.0
                    let driftY = animated ? cos(t * 0.36 + Double((seed / 7) % 89)) * Double(sz.height) * 0.006 : 0.0

                    let baseX = minX + (maxX - minX) * CGFloat(min(1.0, max(0.0, u + jx))) + CGFloat(driftX)
                    let baseY = minY + (maxY - minY) * CGFloat(min(1.0, max(0.0, 0.50 + wave + jy))) + CGFloat(driftY)
                    points.append(CGPoint(x: baseX, y: baseY))
                }

                // 2. Anisotropic Elliptical Repulsion Physics (keeps words spacious horizontally & vertically)
                let minSepX = max(28.0, sz.width * 0.14)
                let minSepY = max(22.0, sz.height * 0.13)
                for _ in 0..<10 {
                    for a in 0..<points.count {
                        var fx: CGFloat = 0
                        var fy: CGFloat = 0
                        for b in 0..<points.count where a != b {
                            let dx = points[a].x - points[b].x
                            let dy = points[a].y - points[b].y
                            let nx = dx / minSepX
                            let ny = dy / minSepY
                            let ellipDist = sqrt(nx * nx + ny * ny)
                            if ellipDist < 1.0 && ellipDist > 0.001 {
                                let overlap = 1.0 - ellipDist
                                fx += (nx / ellipDist) * overlap * minSepX * 0.46
                                fy += (ny / ellipDist) * overlap * minSepY * 0.46
                            }
                        }
                        points[a].x = min(maxX, max(minX, points[a].x + fx))
                        points[a].y = min(maxY, max(minY, points[a].y + fy))
                    }
                }

                // 3. Assemble Star Nodes
                var stars: [StarNode] = []
                var activeNodeIdx = -1
                for (i, item) in allWordItems.enumerated() {
                    let isCurrent = (item.lineDiff == 0 && item.wordIdx == curWordIdx)
                    let isPast = (item.lineDiff < 0) || (item.lineDiff == 0 && item.wordIdx < curWordIdx)
                    let isNext = (item.lineDiff > 0) || (item.lineDiff == 0 && item.wordIdx > curWordIdx)
                    let seed = seedOf(item.lineIdx, item.wordIdx, item.text)

                    if isCurrent { activeNodeIdx = i }
                    stars.append(StarNode(
                        id: item.lineIdx * 1000 + item.wordIdx,
                        text: item.text,
                        pt: points[i],
                        lineDiff: item.lineDiff,
                        isCurrent: isCurrent,
                        isPast: isPast,
                        isNext: isNext,
                        hasDiamondStar: isCurrent || (seed % 3 == 0)
                    ))
                }

                guard !stars.isEmpty else { return }

                // 4. Sequential Curved Connections & Dynamic Growing Photon Beam
                if stars.count > 1 {
                    for i in 0..<(stars.count - 1) {
                        let n0 = stars[i]
                        let n1 = stars[i + 1]
                        let mid = CGPoint(
                            x: (n0.pt.x + n1.pt.x) * 0.5,
                            y: (n0.pt.y + n1.pt.y) * 0.5 + CGFloat(sin(Double(i) * 1.7 + t * 0.6)) * min(14.0, sz.height * 0.025)
                        )

                        let isConnectingToActive = (activeNodeIdx != -1 && i + 1 == activeNodeIdx)
                        let isPastLine = (activeNodeIdx != -1 && i + 1 < activeNodeIdx)
                        let isFutureLine = (activeNodeIdx != -1 && i >= activeNodeIdx)

                        if isPastLine {
                            var path = Path(); path.move(to: n0.pt); path.addQuadCurve(to: n1.pt, control: mid)
                            c.stroke(path, with: .color(Color.black.opacity(0.42)), lineWidth: 2.8 * CGFloat(k_scale))
                            c.stroke(path, with: .color(Color.white.opacity(0.42)), lineWidth: 1.1 * CGFloat(k_scale))
                        } else if isConnectingToActive {
                            let growFrac = min(1.0, max(0.0, wordFraction * 2.6))
                            let g = CGFloat(growFrac)
                            let oneMinusG = 1.0 - g
                            let currentHead = CGPoint(
                                x: oneMinusG * oneMinusG * n0.pt.x + 2 * oneMinusG * g * mid.x + g * g * n1.pt.x,
                                y: oneMinusG * oneMinusG * n0.pt.y + 2 * oneMinusG * g * mid.y + g * g * n1.pt.y
                            )
                            let subCtrl = CGPoint(x: n0.pt.x + (mid.x - n0.pt.x) * g, y: n0.pt.y + (mid.y - n0.pt.y) * g)
                            var beamPath = Path(); beamPath.move(to: n0.pt); beamPath.addQuadCurve(to: currentHead, control: subCtrl)

                            c.stroke(beamPath, with: .color(Color.black.opacity(0.55)), lineWidth: 4.8 * CGFloat(k_scale))
                            c.stroke(beamPath, with: .color(s.accent.opacity(0.80)), lineWidth: 3.2 * CGFloat(k_scale))
                            c.stroke(beamPath, with: .color(Color.white.opacity(0.95)), lineWidth: 1.8 * CGFloat(k_scale))

                            if growFrac < 1.0 {
                                let sparkR = 4.2 * CGFloat(k_scale)
                                c.drawLayer { l in
                                    l.addFilter(.shadow(color: s.accent, radius: 8))
                                    l.fill(Path(ellipseIn: CGRect(x: currentHead.x - sparkR, y: currentHead.y - sparkR, width: sparkR * 2, height: sparkR * 2)), with: .color(Color.white))
                                }
                            }
                        } else if isFutureLine {
                            var path = Path(); path.move(to: n0.pt); path.addQuadCurve(to: n1.pt, control: mid)
                            c.stroke(path, with: .color(Color.white.opacity(0.14)), lineWidth: 0.9 * CGFloat(k_scale))
                        }
                    }
                }

                // 6. Draw Stars, Traveling Reticle, and Labels
                for star in stars {
                    let p = star.pt

                    if star.isCurrent {
                        // --- THE ACTIVE CELESTIAL RETICLE & HERO TYPOGRAPHY ---
                        let ringR: CGFloat = 22.0 * CGFloat(k_scale)

                        // 1. Concentric acoustic gravitational shockwave on beat
                        let pulseProg = wordFraction.truncatingRemainder(dividingBy: 1.0)
                        let waveR = ringR + CGFloat(pulseProg) * 28.0 * CGFloat(k_scale)
                        let waveAlpha = max(0.0, 1.0 - pulseProg) * 0.45
                        c.stroke(Path(ellipseIn: CGRect(x: p.x - waveR, y: p.y - waveR, width: waveR * 2, height: waveR * 2)),
                                 with: .color(Color.white.opacity(waveAlpha)), lineWidth: 1.0)

                        // 2. Halo glow
                        c.stroke(Path(ellipseIn: CGRect(x: p.x - (ringR + 2), y: p.y - (ringR + 2), width: (ringR + 2) * 2, height: (ringR + 2) * 2)),
                                 with: .color(s.accent.opacity(0.65)), lineWidth: 4.5 * CGFloat(k_scale))

                        // 3. Clean circular celestial ring with obsidian drop shadow
                        c.stroke(Path(ellipseIn: CGRect(x: p.x - ringR, y: p.y - ringR, width: ringR * 2, height: ringR * 2)),
                                 with: .color(Color.black.opacity(0.85)), lineWidth: 3.2 * CGFloat(k_scale))
                        c.stroke(Path(ellipseIn: CGRect(x: p.x - ringR, y: p.y - ringR, width: ringR * 2, height: ringR * 2)),
                                 with: .color(Color.white.opacity(0.95)), lineWidth: 1.4 * CGFloat(k_scale))

                        // 4. Precision Crosshair Ticks (Anchored directly to p.x and p.y)
                        let tickInner: CGFloat = 8.0 * CGFloat(k_scale)
                        let tickOuter: CGFloat = 28.0 * CGFloat(k_scale)
                        var ticks = Path()
                        ticks.move(to: CGPoint(x: p.x - tickOuter, y: p.y)); ticks.addLine(to: CGPoint(x: p.x - tickInner, y: p.y))
                        ticks.move(to: CGPoint(x: p.x + tickInner, y: p.y)); ticks.addLine(to: CGPoint(x: p.x + tickOuter, y: p.y))
                        ticks.move(to: CGPoint(x: p.x, y: p.y - tickOuter)); ticks.addLine(to: CGPoint(x: p.x, y: p.y - tickInner))
                        ticks.move(to: CGPoint(x: p.x, y: p.y + tickInner)); ticks.addLine(to: CGPoint(x: p.x, y: p.y + tickOuter))

                        c.stroke(ticks, with: .color(Color.black.opacity(0.85)), lineWidth: 3.2 * CGFloat(k_scale))
                        c.stroke(ticks, with: .color(Color.white.opacity(0.95)), lineWidth: 1.4 * CGFloat(k_scale))

                        // 5. Center 4-Point Diamond Celestial Star Flare (✦) (Anchored to p.x, p.y)
                        let flareLen: CGFloat = (11.0 + 2.5 * sin(t * 3.5)) * CGFloat(k_scale)
                        let flareW: CGFloat = 2.2 * CGFloat(k_scale)
                        var starFlare = Path()
                        starFlare.move(to: CGPoint(x: p.x - flareLen, y: p.y)); starFlare.addLine(to: CGPoint(x: p.x, y: p.y - flareW))
                        starFlare.addLine(to: CGPoint(x: p.x + flareLen, y: p.y)); starFlare.addLine(to: CGPoint(x: p.x, y: p.y + flareW)); starFlare.closeSubpath()
                        starFlare.move(to: CGPoint(x: p.x, y: p.y - flareLen)); starFlare.addLine(to: CGPoint(x: p.x - flareW, y: p.y))
                        starFlare.addLine(to: CGPoint(x: p.x, y: p.y + flareLen)); starFlare.addLine(to: CGPoint(x: p.x + flareW, y: p.y)); starFlare.closeSubpath()

                        c.drawLayer { l in
                            l.addFilter(.shadow(color: Color.black.opacity(0.90), radius: 3))
                            l.fill(starFlare, with: .color(Color.white))
                        }

                        // Center pinpoint core
                        c.fill(Path(ellipseIn: CGRect(x: p.x - 2.2 * CGFloat(k_scale), y: p.y - 2.2 * CGFloat(k_scale), width: 4.4 * CGFloat(k_scale), height: 4.4 * CGFloat(k_scale))), with: .color(Color.white))

                        // 6. Active Hero Typography: bold glowing lowercase text positioned directly adjacent to reticle
                        let atY = p.y > sz.height * 0.70 ? (p.y - 36 * CGFloat(k_scale)) : (p.y + 32 * CGFloat(k_scale))
                        let anchor: UnitPoint = p.y > sz.height * 0.70 ? .bottom : .top
                        let at = CGPoint(x: p.x, y: atY)

                        let fs = min(sz.height * 0.082, 44) * CGFloat(k_scale)
                        let label = Text(star.text.lowercased()).font(.system(size: fs, weight: .black, design: .default)).foregroundColor(Color.white)
                        c.drawLayer { l in
                            l.addFilter(.shadow(color: Color.black.opacity(0.95), radius: 6, x: 0, y: 2))
                            l.addFilter(.shadow(color: Color.black.opacity(0.85), radius: 14, x: 0, y: 0))
                            l.addFilter(.shadow(color: s.accent.opacity(0.45), radius: 24))
                            l.draw(label, at: at, anchor: anchor)
                        }
                    } else {
                        // Non-active constellation node
                        let alpha = star.isPast ? 0.85 : 0.40

                        // Obsidian backing
                        c.fill(Path(ellipseIn: CGRect(x: p.x - 3.2 * CGFloat(k_scale), y: p.y - 3.2 * CGFloat(k_scale), width: 6.4 * CGFloat(k_scale), height: 6.4 * CGFloat(k_scale))),
                               with: .color(Color.black.opacity(0.85)))
                        // Vertex dot
                        c.fill(Path(ellipseIn: CGRect(x: p.x - 2.0 * CGFloat(k_scale), y: p.y - 2.0 * CGFloat(k_scale), width: 4.0 * CGFloat(k_scale), height: 4.0 * CGFloat(k_scale))),
                               with: .color(Color.white.opacity(alpha)))

                        // Soft celestial radial starlight bloom for star nodes (clean circular star, no pointer crosshairs)
                        let glowR: CGFloat = (4.8 + 1.2 * sin(t * 2.2 + Double(star.id % 50))) * CGFloat(k_scale)
                        c.fill(
                            Path(ellipseIn: CGRect(x: p.x - glowR, y: p.y - glowR, width: glowR * 2, height: glowR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [Color.white.opacity(alpha * 0.40), .clear]),
                                center: p,
                                startRadius: 0,
                                endRadius: glowR
                            )
                        )

                        // Surrounding word label with dark drop shadow
                        let text = Text(star.text.lowercased())
                            .font(.system(size: 13 * CGFloat(k_scale), weight: .bold, design: .default))
                            .foregroundColor(Color.white.opacity(star.isPast ? 0.75 : 0.45))

                        let at = CGPoint(x: p.x, y: p.y + 11 * CGFloat(k_scale))
                        c.drawLayer { l in
                            l.addFilter(.shadow(color: Color.black.opacity(0.95), radius: 4, x: 0, y: 1))
                            l.addFilter(.shadow(color: Color.black.opacity(0.80), radius: 8, x: 0, y: 0))
                            l.draw(text, at: at, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    private func renderLegacyToks(c: GraphicsContext, sz: CGSize, t: Double, k_scale: Double) {
        let pts = toks.map { CGPoint(x: CGFloat($0.x) * sz.width, y: CGFloat($0.y) * sz.height) }
        if pts.count > 1 {
            for i in 1..<pts.count {
                let fade = 1.0 - 0.28 * Double(toks[i].age)
                var a = Path(); a.move(to: pts[i - 1]); a.addLine(to: pts[i])
                c.stroke(a, with: .color(s.accent.opacity(0.5 * fade)), lineWidth: 1.3)
            }
        }
        for (i, tok) in toks.enumerated() {
            let p = pts[i]
            let fade = 1.0 - 0.28 * Double(tok.age)
            let r: CGFloat = tok.current ? 10 : 4.5
            c.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                   with: .color(Color.white.opacity(0.95 * fade)))
            let fs: CGFloat = (tok.current ? 34 : 16) * CGFloat(k_scale)
            let label = Text(s.t(tok.text)).font(verseFont(s.font, fs, tok.current ? .heavy : .bold))
                .foregroundColor(tok.current ? s.accent : Color.white.opacity(0.75 * fade))
            c.draw(label, at: CGPoint(x: p.x, y: p.y + (tok.current ? 22 : 14)), anchor: .top)
        }
    }
}

struct WaveBackdrop: View {
    var colors: [Color]
    var t: Double
    var energy: Double = 0.35
    var body: some View {
        Canvas { c, sz in
            guard !colors.isEmpty else { return }
            for j in 0..<4 {
                var p = Path()
                let base = sz.height * (0.48 + 0.11 * CGFloat(j))
                let amp = (14.0 + 12.0 * Double(j)) * (1.0 + 0.45 * energy)
                p.move(to: CGPoint(x: 0, y: sz.height))
                var x: CGFloat = 0
                let step = max(6, sz.width / 80)
                while x <= sz.width + step {
                    let jd = Double(j)
                    let speed = 0.9 + jd * 0.38
                    let phase = t * speed + jd * 1.7
                    let wave = sin(Double(x) / max(60, Double(sz.width) * 0.12) + phase) * amp
                    let y = base + CGFloat(wave)
                    p.addLine(to: CGPoint(x: x, y: y))
                    x += step
                }
                p.addLine(to: CGPoint(x: sz.width, y: sz.height))
                p.closeSubpath()
                c.fill(p, with: .linearGradient(
                    Gradient(colors: [colors[j % colors.count].opacity(0.58), colors[(j + 1) % colors.count].opacity(0.12)]),
                    startPoint: CGPoint(x: 0, y: base), endPoint: CGPoint(x: 0, y: sz.height)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Wrapping, centred layout used by the Jumble theme.
struct FlowLayout: Layout {
    var spacing: CGFloat = 12

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 600
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, w: CGFloat = 0
        for v in subviews {
            let sz = v.sizeThatFits(.unspecified)
            if x + sz.width > maxW && x > 0 { y += rowH + spacing; x = 0; rowH = 0 }
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            w = max(w, x - spacing)
        }
        return CGSize(width: w, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var rows: [[(LayoutSubview, CGSize)]] = [[]]
        var rowW: [CGFloat] = [0]
        for v in subviews {
            let sz = v.sizeThatFits(.unspecified)
            if rowW[rowW.count - 1] + sz.width > bounds.width && !rows[rows.count - 1].isEmpty {
                rows.append([]); rowW.append(0)
            }
            rows[rows.count - 1].append((v, sz))
            rowW[rowW.count - 1] += sz.width + spacing
        }
        var y = bounds.minY
        for (ri, row) in rows.enumerated() {
            let rw = rowW[ri] - spacing
            var x = bounds.minX + (bounds.width - rw) / 2
            let h = row.map { $0.1.height }.max() ?? 0
            for (v, sz) in row {
                v.place(at: CGPoint(x: x, y: y + (h - sz.height) / 2), proposal: ProposedViewSize(sz))
                x += sz.width + spacing
            }
            y += h + spacing
        }
    }
}

// MARK: - COTODAMA Lyric Sync Technology Engine

enum CotodamaMood: String {
    case ballad
    case groove
    case energetic
    case instrumental
}

struct CotodamaAnalysis {
    var mood: CotodamaMood
    var isInstrumental: Bool
    var isJapaneseOrCJK: Bool
    var energyLevel: Double
    var nextVocalIn: Double?
}

enum CotodamaMoodAnalyzer {
    static func analyze(lines: [LyricLine], index: Int, pos: Double) -> CotodamaAnalysis {
        let snap = AudioReactor.shared.snapshot()
        let energy = snap.active ? (snap.low * 0.6 + snap.level * 0.4) : 0.45

        guard !lines.isEmpty else {
            return CotodamaAnalysis(mood: .instrumental, isInstrumental: true, isJapaneseOrCJK: false, energyLevel: energy, nextVocalIn: nil)
        }

        // Check for instrumental intro
        if let firstLine = lines.first, pos < firstLine.time - 1.2 {
            let nextIn = max(0, firstLine.time - pos)
            return CotodamaAnalysis(mood: .instrumental, isInstrumental: true, isJapaneseOrCJK: false, energyLevel: energy, nextVocalIn: nextIn)
        }

        // Check for instrumental breaks between lines or outro
        if index >= 0 && index < lines.count {
            let curLine = lines[index]
            let nextLine = index + 1 < lines.count ? lines[index + 1] : nil

            if let next = nextLine {
                let gap = next.time - curLine.time
                // Instrumental pause (> 5.5s) and current vocal line has finished (~4s after start)
                if gap > 5.5 && pos > curLine.time + 3.8 && pos < next.time - 1.2 {
                    return CotodamaAnalysis(mood: .instrumental, isInstrumental: true, isJapaneseOrCJK: false, energyLevel: energy, nextVocalIn: next.time - pos)
                }
            } else {
                // Outro: past the last line
                if pos > curLine.time + 4.5 {
                    return CotodamaAnalysis(mood: .instrumental, isInstrumental: true, isJapaneseOrCJK: false, energyLevel: energy, nextVocalIn: nil)
                }
            }
        }

        // Pacing & duration analysis
        let totalSpan = max(1.0, (lines.last?.time ?? 10) - (lines.first?.time ?? 0))
        let avgLineDuration = totalSpan / Double(max(1, lines.count))

        // CJK / Japanese detection
        let curText = (index >= 0 && index < lines.count) ? lines[index].text : ""
        let isCJK = curText.unicodeScalars.contains { s in
            (s.value >= 0x3040 && s.value <= 0x30FF) || // Hiragana / Katakana
            (s.value >= 0x4E00 && s.value <= 0x9FFF)    // Kanji
        }

        let mood: CotodamaMood
        if avgLineDuration > 5.2 || (energy < 0.28 && avgLineDuration > 4.0) {
            mood = .ballad
        } else if avgLineDuration < 2.9 || energy > 0.60 {
            mood = .energetic
        } else {
            mood = .groove
        }

        return CotodamaAnalysis(mood: mood, isInstrumental: false, isJapaneseOrCJK: isCJK, energyLevel: energy, nextVocalIn: nil)
    }
}

// COTODAMA GEOMETRIC VISUALIZER (Instrumental Mode & Standalone)
struct CotodamaGeometricVisualizer: View {
    var tint: Color = .white
    var secondary: Color = .blue
    var animated: Bool = true
    var standalone: Bool = false

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let bassEnergy = lv.low
            let midEnergy = lv.mid

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let isCompact = h < 150
                let center = CGPoint(x: w / 2, y: h / 2)
                let baseRadius = min(w, h) * 0.28

                ZStack {
                    if standalone {
                        Color(red: 0.035, green: 0.04, blue: 0.055)
                    }

                    // 1. Concentric Resonance Waves (Pulsing Vector Rings)
                    ForEach(0..<5, id: \.self) { i in
                        let ringStep = min(w, h) * 0.065
                        let pulseRadius = baseRadius + CGFloat(i) * ringStep + CGFloat(bassEnergy * min(w, h) * 0.05)
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(max(0.04, 0.30 - Double(i) * 0.05)),
                                        tint.opacity(max(0.03, 0.22 - Double(i) * 0.04))
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.3
                            )
                            .frame(width: pulseRadius * 2, height: pulseRadius * 2)
                            .position(center)
                    }

                    // 2. Harmonic Lissajous Waveform (Audio Resonance Ribbon)
                    Canvas { c, size in
                        let cw = size.width / 2
                        let ch = size.height / 2
                        var ribbon = Path()
                        let steps = 180
                        for i in 0...steps {
                            let theta = Double(i) / Double(steps) * 2.0 * .pi
                            let delta = t * 1.5
                            let rx = baseRadius * 1.45 * (1.0 + 0.18 * midEnergy)
                            let ry = baseRadius * 0.95 * (1.0 + 0.22 * bassEnergy)
                            let px = cw + CGFloat(sin(2.0 * theta + delta)) * rx
                            let py = ch + CGFloat(sin(3.0 * theta)) * ry

                            if i == 0 {
                                ribbon.move(to: CGPoint(x: px, y: py))
                            } else {
                                ribbon.addLine(to: CGPoint(x: px, y: py))
                            }
                        }
                        c.stroke(ribbon, with: .color(tint.opacity(0.60)), lineWidth: isCompact ? 1.0 : 2.0)
                    }

                    // 3. 3D Rotating Isometric Wireframe Octahedron
                    Canvas { c, size in
                        let cw = size.width / 2
                        let ch = size.height / 2
                        let cubeScale = baseRadius * 0.72 * (1.0 + 0.14 * bassEnergy)
                        let yaw = t * 0.60
                        let pitch = t * 0.42

                        let rawVertices: [(Double, Double, Double)] = [
                            ( 0,  1,  0), ( 0, -1,  0),
                            ( 1,  0,  0), (-1,  0,  0),
                            ( 0,  0,  1), ( 0,  0, -1)
                        ]

                        let projected = rawVertices.map { (x, y, z) -> CGPoint in
                            let x1 = x * cos(yaw) - z * sin(yaw)
                            let z1 = x * sin(yaw) + z * cos(yaw)
                            let y1 = y * cos(pitch) - z1 * sin(pitch)
                            return CGPoint(x: cw + CGFloat(x1) * cubeScale, y: ch + CGFloat(y1) * cubeScale)
                        }

                        let edges: [(Int, Int)] = [
                            (0, 2), (0, 3), (0, 4), (0, 5),
                            (1, 2), (1, 3), (1, 4), (1, 5),
                            (2, 4), (4, 3), (3, 5), (5, 2)
                        ]

                        for (i1, i2) in edges {
                            var edgePath = Path()
                            edgePath.move(to: projected[i1])
                            edgePath.addLine(to: projected[i2])
                            c.stroke(edgePath, with: .color(Color.white.opacity(0.70)), lineWidth: isCompact ? 1.0 : 1.8)
                        }

                        for pt in projected {
                            c.fill(Path(ellipseIn: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5)),
                                   with: .color(Color.white))
                        }
                    }

                    if !isCompact {
                        VStack {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("COTODAMA // GEOMETRIC VISUALIZER")
                                        .font(.system(size: 10, weight: .black, design: .monospaced))
                                        .foregroundStyle(Color.white.opacity(0.75))
                                    Text("AIST LYRIC SYNC TECHNOLOGY")
                                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.white.opacity(0.35))
                                }
                                Spacer()
                                HStack(spacing: 5) {
                                    Circle().fill(Color.green).frame(width: 5, height: 5)
                                    Text("HARMONICS")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.white.opacity(0.55))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.white.opacity(0.06), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.8))
                            }
                            .padding(.horizontal, w * 0.05)
                            .padding(.top, max(24, h * 0.05))

                            Spacer()

                            HStack(alignment: .bottom, spacing: 3.5) {
                                ForEach(0..<32, id: \.self) { i in
                                    let band = i < 10 ? lv.low : (i < 22 ? lv.mid : lv.high)
                                    let barH = NowPlaying.shared.isPlaying ? max(4, CGFloat(band * 24 + abs(sin(t * 5.0 + Double(i) * 0.35)) * 12)) : 4
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color.white, tint.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                                        .frame(width: 3.5, height: barH)
                                }
                            }
                            .padding(.bottom, max(20, h * 0.04))
                        }
                    }
                }
            }
        }
    }
}

struct CotodamaEngineBackground: View {
    var tint: Color = .white
    var secondary: Color = .blue
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let pos = NowPlaying.shared.position(at: ctx.date) + LyricsStore.shared.totalOffset
            let lines = LyricsStore.shared.syncedLines
            let idx = lineIndex(lines, pos)
            let analysis = CotodamaMoodAnalyzer.analyze(lines: lines, index: idx, pos: pos)

            ZStack {
                switch analysis.mood {
                case .ballad:
                    CotodamaFlowBackground(c0: tint, c1: secondary, animated: animated)
                case .energetic:
                    CotodamaBeatBackground(tint: tint, animated: animated)
                case .groove, .instrumental:
                    CotodamaCanvasBackground(tint: tint, animated: animated)
                }
            }
            .animation(.easeInOut(duration: 0.8), value: analysis.mood)
        }
    }
}

// COTODAMA JAPANESE GRAPHIC ART (Preserving Script Structure & Vertical Typography)
struct CotodamaJapaneseGraphicView: View {
    let cur: String
    let next: String
    let index: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let chars = Array(cur)
            let splitIndex = max(1, min(4, chars.count / 3))
            let verticalChars = Array(chars.prefix(splitIndex))
            let horizontalChars = String(chars.dropFirst(splitIndex))

            HStack(spacing: 24) {
                // Vertical Graphic Spine (Japanese Tategaki)
                VStack(spacing: 6) {
                    ForEach(Array(verticalChars.enumerated()), id: \.offset) { i, c in
                        let frac = Double(i) / Double(max(1, chars.count))
                        let isSung = progress >= frac

                        Text(String(c))
                            .font(.system(size: min(w * 0.12, h * 0.14), weight: .heavy, design: .default))
                            .foregroundStyle(isSung ? Color.white : Color.white.opacity(0.25))
                            .scaleEffect(isSung ? 1.05 : 1.0)
                    }

                    // Traditional Tokyo Graphic Stamp
                    Text("詞")
                        .font(.system(size: 10, weight: .black, design: .serif))
                        .foregroundStyle(accent)
                        .padding(3)
                        .overlay(Rectangle().stroke(accent, lineWidth: 0.8))
                        .padding(.top, 4)
                }
                .padding(.leading, 24)

                // Horizontal Flowing Phrase
                VStack(alignment: .leading, spacing: 14) {
                    FillText(
                        text: horizontalChars,
                        p: progress,
                        on: Color.white,
                        off: Color.white.opacity(0.25)
                    )
                    .font(.system(size: min(w * 0.09, h * 0.18 * CGFloat(s.scale)), weight: .bold, design: .default))
                    .minimumScaleFactor(0.25)
                    .lineLimit(2)

                    if !next.isEmpty {
                        Text(next)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.3))
                            .lineLimit(1)
                    }
                }
                .padding(.trailing, 32)
            }
            .frame(width: w, height: h)
        }
    }
}

// COTODAMA ADAPTIVE LYRIC SYNC ENGINE VIEW
struct CotodamaEngineView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        let analysis = CotodamaMoodAnalyzer.analyze(lines: lines, index: index, pos: pos)
        let cur = (index >= 0 && index < lines.count) ? lines[index].text : ""
        let prev = (index - 1 >= 0 && index - 1 < lines.count) ? lines[index - 1].text : ""
        let next = (index + 1 < lines.count) ? lines[index + 1].text : ""

        let curWords = cur.split(separator: " ").map(String.init)
        let progress = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: max(1, curWords.count)).spokenProgress

        ZStack {
            if analysis.isInstrumental {
                // Seamlessly transitions into the Geometric Visualizer during instrumental breaks!
                CotodamaGeometricVisualizer(tint: accent, secondary: s.colors.count > 1 ? s.colors[1] : .blue, animated: animated, standalone: false)
                    .transition(.opacity)

                if let nextIn = analysis.nextVocalIn, nextIn > 0.5 {
                    VStack {
                        Spacer()
                        HStack(spacing: 6) {
                            Circle().fill(accent).frame(width: 5, height: 5)
                            Text("VOCALS RESUME IN \(Int(ceil(nextIn)))s")
                                .font(.system(size: 9, weight: .black, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.08), in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 0.8))
                        .padding(.bottom, 24)
                    }
                }
            } else {
                switch analysis.mood {
                case .ballad:
                    CotodamaFlowView(cur: cur, prev: prev, next: next, index: index, progress: progress, accent: accent, animated: animated, s: s)
                        .transition(.opacity)

                case .energetic:
                    CotodamaBeatView(cur: cur, next: next, index: index, progress: progress, accent: accent, animated: animated, s: s)
                        .transition(.scale(scale: 1.04).combined(with: .opacity))

                case .groove, .instrumental:
                    if analysis.isJapaneseOrCJK {
                        CotodamaJapaneseGraphicView(cur: cur, next: next, index: index, progress: progress, accent: accent, animated: animated, s: s)
                            .transition(.opacity)
                    } else {
                        CotodamaCanvasView(cur: cur, next: next, index: index, progress: progress, accent: accent, animated: animated, s: s)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.96)),
                                removal: .opacity.combined(with: .scale(scale: 1.02))
                            ))
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.5), value: analysis.isInstrumental)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: analysis.mood)
    }
}

// COTODAMA GEOMETRIC VISUALIZER THEME VIEW (Standalone mode)
struct CotodamaVisualizerThemeView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        let cur = (index >= 0 && index < lines.count) ? lines[index].text : ""
        let curWords = cur.split(separator: " ").map(String.init)
        let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

        GeometryReader { geo in
            let sz = geo.size
            let isCompact = sz.height < 150
            let heroSize = max(12, min(42, sz.height * 0.052)) * CGFloat(s.scale)

            ZStack {
                CotodamaGeometricVisualizer(tint: accent, secondary: s.colors.count > 1 ? s.colors[1] : .blue, animated: animated, standalone: true)

                if !cur.isEmpty {
                    VStack(spacing: isCompact ? 3 : 8) {
                        Spacer()

                        FlowLayout(spacing: isCompact ? 4 : 10) {
                            ForEach(0..<curWords.count, id: \.self) { wi in
                                let isLit = wi <= pacing.wordIndex
                                let isCur = wi == pacing.wordIndex
                                Text(s.upper ? curWords[wi].uppercased() : curWords[wi])
                                    .font(.system(size: heroSize, weight: .bold, design: .rounded))
                                    .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.35))
                                    .shadow(color: isCur ? accent.opacity(0.85) : Color.black.opacity(0.85), radius: isCur ? 14 : 5)
                            }
                        }
                        .frame(maxWidth: sz.width * 0.88)
                        .padding(.horizontal, isCompact ? 8 : 28)
                        .padding(.vertical, isCompact ? 4 : 12)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.55))
                                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.9))
                        )
                        .padding(.bottom, isCompact ? 8 : sz.height * 0.08)
                    }
                    .frame(width: sz.width, height: sz.height)
                }
            }
        }
    }
}

// MARK: - COTODAMA Lyric Speaker Themes

// 1. COTODAMA CANVAS (Full-Bleed Dynamic Screen-Filling Kinetic Typography)
struct CotodamaCanvasBackground: View {
    var tint: Color = .white
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                ZStack {
                    // Fine Gallery Matte Slate Canvas Base
                    Color(red: 0.08, green: 0.082, blue: 0.09)

                    // Architectural Grid, Sweeping Laser Rule & Corner Registration Marks (+)
                    Canvas { c, size in
                        var gridPath = Path()
                        for y in stride(from: 30.0, to: size.height, by: 40.0) {
                            gridPath.move(to: CGPoint(x: 16, y: y))
                            gridPath.addLine(to: CGPoint(x: size.width - 16, y: y))
                        }
                        for x in stride(from: 30.0, to: size.width, by: 60.0) {
                            gridPath.move(to: CGPoint(x: x, y: 16))
                            gridPath.addLine(to: CGPoint(x: x, y: size.height - 16))
                        }
                        c.stroke(gridPath, with: .color(Color.white.opacity(0.028)), lineWidth: 0.5)

                        let scanX = CGFloat((t * 85).truncatingRemainder(dividingBy: max(1, Double(size.width))))
                        var scan = Path()
                        scan.move(to: CGPoint(x: scanX, y: 16))
                        scan.addLine(to: CGPoint(x: scanX, y: size.height - 16))
                        c.stroke(scan, with: .color(tint.opacity(0.14 + 0.12 * lv.mid)), lineWidth: 1.0)

                        let corners: [CGPoint] = [
                            CGPoint(x: 18, y: 18),
                            CGPoint(x: size.width - 18, y: 18),
                            CGPoint(x: 18, y: size.height - 18),
                            CGPoint(x: size.width - 18, y: size.height - 18)
                        ]
                        for pt in corners {
                            var cross = Path()
                            cross.move(to: CGPoint(x: pt.x - 7, y: pt.y))
                            cross.addLine(to: CGPoint(x: pt.x + 7, y: pt.y))
                            cross.move(to: CGPoint(x: pt.x, y: pt.y - 7))
                            cross.addLine(to: CGPoint(x: pt.x, y: pt.y + 7))
                            c.stroke(cross, with: .color(Color.white.opacity(0.25 + 0.15 * lv.low)), lineWidth: 0.9)
                        }
                    }

                    // Ambient Breathing Radial Light
                    RadialGradient(
                        colors: [tint.opacity(0.10 + 0.08 * lv.low), .clear],
                        center: UnitPoint(x: 0.5 + 0.16 * sin(t * 0.3), y: 0.5 + 0.12 * cos(t * 0.25)),
                        startRadius: 0,
                        endRadius: max(w, h) * 0.65
                    )

                    // Corner Metadata Pinned to Extreme Edges
                    VStack {
                        HStack(alignment: .top) {
                            Text("COTODAMA // LYRIC SYNC TECHNOLOGY")
                                .font(.system(size: 8, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.35))
                            Spacer()
                            HStack(spacing: 5) {
                                Circle().fill(NowPlaying.shared.isPlaying ? Color.green : Color.orange)
                                    .frame(width: 4, height: 4)
                                Text("CANVAS DUAL-BOARD")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.35))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 14)

                        Spacer()

                        HStack {
                            Text("MODEL: LSC-01 // TOKYO JAPAN")
                                .font(.system(size: 8, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.2))
                            Spacer()
                            Text("AIST GRAPHIC IMPRESSION ENGINE")
                                .font(.system(size: 8, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.2))
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 12)
                    }
                }
            }
        }
    }
}

struct CotodamaCanvasView: View {
    let cur: String
    let next: String
    let index: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let words = cur.split(separator: " ").map(String.init)
                let activeIdx = words.isEmpty ? 0 : min(words.count - 1, Int(progress * Double(words.count)))

                if words.isEmpty {
                    VStack(spacing: 16) {
                        HStack(spacing: 8) {
                            Rectangle().fill(accent).frame(width: 24, height: 2)
                            Text("COTODAMA LYRIC SPEAKER")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.4))
                            Rectangle().fill(accent).frame(width: 24, height: 2)
                        }
                        Text("♪")
                            .font(.system(size: min(w, h) * 0.22, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.25))
                    }
                    .frame(width: w, height: h)
                } else {
                    let rowGroups = layoutWordGroups(words: words)
                    let rowCount = CGFloat(rowGroups.count)
                    let availH = max(40, h - 44)
                    let targetRowH = (availH / rowCount) * 0.94

                    VStack(spacing: 4) {
                        ForEach(Array(rowGroups.enumerated()), id: \.offset) { rowIndex, rowWordIndices in
                            let isEven = rowIndex % 2 == 0

                            HStack(spacing: max(6, w * 0.015)) {
                                if !isEven && rowGroups.count > 1 {
                                    Spacer(minLength: 0)
                                }

                                ForEach(rowWordIndices, id: \.self) { wordIdx in
                                    let word = words[wordIdx]
                                    let isCur = wordIdx == activeIdx
                                    let isPast = wordIdx < activeIdx

                                    Text(s.upper ? word.uppercased() : word)
                                        .font(.system(size: max(12, targetRowH * 0.86) * CGFloat(s.scale), weight: .black, design: .default))
                                        .foregroundStyle(isCur ? Color.white : (isPast ? Color.white.opacity(0.86) : Color.white.opacity(0.18)))
                                        .minimumScaleFactor(0.18)
                                        .lineLimit(1)
                                        .scaleEffect(isCur ? 1.04 : 1.0)
                                        .offset(y: isCur ? CGFloat(sin(t * 2.5) * 2) : 0)
                                        .overlay(alignment: .bottom) {
                                            if isCur {
                                                Rectangle()
                                                    .fill(accent)
                                                    .frame(height: max(2.5, targetRowH * 0.06))
                                                    .offset(y: 4)
                                                    .shadow(color: accent.opacity(0.9), radius: 8)
                                            }
                                        }
                                        .animation(.spring(response: 0.22, dampingFraction: 0.7), value: activeIdx)
                                }

                                if isEven && rowGroups.count > 1 {
                                    Spacer(minLength: 0)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: targetRowH)
                        }
                    }
                    .frame(width: w * 0.94, height: h * 0.90, alignment: .center)
                    .position(x: w / 2, y: h / 2)
                }
            }
        }
    }

    /// Smart layout that splits words so that typography fills the entire screen
    private func layoutWordGroups(words: [String]) -> [[Int]] {
        let n = words.count
        if n <= 1 {
            return [[0]]
        } else if n == 2 {
            return [[0], [1]]
        } else if n == 3 {
            return [[0], [1, 2]]
        } else if n == 4 {
            return [[0, 1], [2, 3]]
        } else if n <= 6 {
            let p1 = max(1, n / 3)
            let p2 = max(p1 + 1, (2 * n) / 3)
            return [Array(0..<p1), Array(p1..<p2), Array(p2..<n)]
        } else {
            let p1 = max(1, n / 4)
            let p2 = max(p1 + 1, (2 * n) / 4)
            let p3 = max(p2 + 1, (3 * n) / 4)
            return [Array(0..<p1), Array(p1..<p2), Array(p2..<p3), Array(p3..<n)]
        }
    }
}

// 2. COTODAMA FLOW (Full-Screen Floating Editorial Poetry & Ambient Fluid Motion)
struct CotodamaFlowBackground: View {
    var c0: Color
    var c1: Color
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            GeometryReader { geo in
                let sz = geo.size
                let d1 = max(sz.width, sz.height) * CGFloat(0.45 + 0.08 * lv.low)
                let d2 = max(sz.width, sz.height) * CGFloat(0.40 + 0.08 * lv.mid)
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.035, green: 0.038, blue: 0.06),
                            Color(red: 0.015, green: 0.018, blue: 0.03)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Circle()
                        .fill(c0.opacity(0.26))
                        .frame(width: d1, height: d1)
                        .blur(radius: min(100, d1 * 0.25))
                        .offset(x: CGFloat(sin(t * 0.4) * Double(sz.width) * 0.24), y: CGFloat(cos(t * 0.35) * Double(sz.height) * 0.18))

                    Circle()
                        .fill(c1.opacity(0.22))
                        .frame(width: d2, height: d2)
                        .blur(radius: min(90, d2 * 0.25))
                        .offset(x: CGFloat(cos(t * 0.38) * Double(sz.width) * 0.22), y: CGFloat(sin(t * 0.45) * Double(sz.height) * 0.16))
                }
                .frame(width: sz.width, height: sz.height)
            }
        }
    }
}

struct CotodamaFlowView: View {
    let cur: String
    let prev: String
    let next: String
    let index: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let isCompact = h < 150

            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
                let lv = verseAudioLevels(at: ctx.date, animated: animated)
                let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

                ZStack {
                    if !prev.isEmpty && !isCompact {
                        Text(prev)
                            .font(.system(size: max(14, min(32, h * 0.065)), weight: .light, design: .serif))
                            .foregroundStyle(Color.white.opacity(0.24))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.3)
                            .lineLimit(1)
                            .blur(radius: 1.0)
                            .frame(width: w * 0.86)
                            .position(x: w / 2, y: h * 0.16 + CGFloat(sin(t * 0.7) * 4))
                    }

                    ZStack {
                        Text(s.upper ? cur.uppercased() : cur)
                            .font(.system(size: max(18, min(110, min(w * 0.10, h * 0.22))) * CGFloat(s.scale), weight: .regular, design: .serif))
                            .foregroundStyle(accent.opacity(0.55 + 0.20 * lv.low))
                            .blur(radius: isCompact ? 6 : 20)
                            .offset(y: CGFloat(sin(t * 1.5) * (isCompact ? 1.5 : 5)))

                        FillText(
                            text: s.upper ? cur.uppercased() : cur,
                            p: progress,
                            on: Color.white,
                            off: Color.white.opacity(0.36)
                        )
                        .font(.system(size: max(18, min(110, min(w * 0.10, h * 0.22))) * CGFloat(s.scale), weight: .regular, design: .serif))
                        .shadow(color: Color.black.opacity(0.5), radius: 8, y: 4)
                        .offset(y: CGFloat(sin(t * 1.5) * (isCompact ? 1.5 : 5)))
                    }
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.18)
                    .lineLimit(2)
                    .frame(width: w * 0.90)
                    .position(x: w / 2, y: h * 0.50)

                    if !next.isEmpty && !isCompact {
                        Text(next)
                            .font(.system(size: max(14, min(32, h * 0.065)), weight: .light, design: .serif))
                            .foregroundStyle(Color.white.opacity(0.24))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.3)
                            .lineLimit(1)
                            .blur(radius: 1.0)
                            .frame(width: w * 0.86)
                            .position(x: w / 2, y: h * 0.84 - CGFloat(sin(t * 0.7) * 4))
                    }
                }
            }
        }
    }
}

// 3. COTODAMA KINETIC (Full-Bleed High-Energy Kinetic Typography)
struct CotodamaBeatBackground: View {
    var tint: Color = .white
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let beatPulse = lv.low

            ZStack {
                Color(red: 0.02, green: 0.02, blue: 0.025)

                Canvas { c, size in
                    let w = size.width, h = size.height
                    var p = Path()
                    p.move(to: CGPoint(x: 0, y: h * 0.5))
                    p.addLine(to: CGPoint(x: w, y: h * 0.5))
                    p.move(to: CGPoint(x: w * 0.5, y: 0))
                    p.addLine(to: CGPoint(x: w * 0.5, y: h))
                    c.stroke(p, with: .color(Color.white.opacity(0.04 + 0.07 * beatPulse)), lineWidth: 0.9)
                }

                VStack {
                    HStack {
                        Text("[ 01 // KINETIC STROBE ]")
                            .font(.system(size: 8, weight: .heavy, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.4))
                        Spacer()
                        HStack(spacing: 4) {
                            ForEach(0..<4, id: \.self) { i in
                                Rectangle()
                                    .fill(tint.opacity(Double(i) * 0.25 + 0.25))
                                    .frame(width: 3, height: 10 + CGFloat(sin(t * 8 + Double(i)) * 6 + beatPulse * 8))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                    Spacer()

                    HStack {
                        Text("TEMPO IMPRESSION SYNC")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.2))
                        Spacer()
                        Text("COTODAMA // TOKYO")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.2))
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 12)
                }
            }
        }
    }
}

struct CotodamaBeatView: View {
    let cur: String
    let next: String
    let index: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let isCompact = h < 150
                let words = cur.split(separator: " ").map(String.init)
                let activeIdx = words.isEmpty ? 0 : min(words.count - 1, Int(progress * Double(words.count)))
                let activeWord = words.isEmpty ? "" : words[activeIdx]

                VStack(spacing: isCompact ? 3 : max(10, h * 0.025)) {
                    if !isCompact {
                        if words.count > 1 && activeIdx > 0 {
                            let prevWords = words.prefix(activeIdx).joined(separator: " ")
                            Text(s.upper ? prevWords.uppercased() : prevWords)
                                .font(.system(size: max(14, min(42, h * 0.085)), weight: .heavy, design: .default))
                                .foregroundStyle(Color.white.opacity(0.38))
                                .minimumScaleFactor(0.2)
                                .lineLimit(1)
                                .frame(width: w * 0.88, alignment: .leading)
                        } else {
                            Spacer().frame(height: max(14, min(42, h * 0.085)))
                        }
                    }

                    // Kinetic Animated Strobe Frame (Luminous translucent glass + hot border, never blocks artwork)
                    ZStack {
                        RoundedRectangle(cornerRadius: isCompact ? 8 : 24, style: .continuous)
                            .fill(accent.opacity(0.22 + 0.24 * lv.low))
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: isCompact ? 8 : 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: isCompact ? 8 : 24, style: .continuous)
                                    .stroke(LinearGradient(colors: [Color.white.opacity(0.9), accent, Color.white.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: isCompact ? 1.5 : 2.8)
                            )
                            .shadow(color: accent.opacity(0.65 + 0.25 * lv.low), radius: isCompact ? 6 : 28)

                        Text(s.upper ? activeWord.uppercased() : activeWord)
                            .font(.system(size: max(22, min(140, h * 0.26)) * CGFloat(s.scale), weight: .black, design: .default))
                            .foregroundStyle(Color.white)
                            .shadow(color: Color.black.opacity(0.85), radius: 6, y: 3)
                            .shadow(color: accent.opacity(0.85), radius: 18)
                            .minimumScaleFactor(0.14)
                            .lineLimit(1)
                            .padding(.horizontal, isCompact ? 8 : 32)
                    }
                    .frame(width: w * 0.90, height: max(40, h * (isCompact ? 0.62 : 0.44)))
                    .rotationEffect(.degrees(sin(t * 2.4) * (isCompact ? 0 : 0.8)))
                    .animation(.spring(response: 0.18, dampingFraction: 0.65), value: activeIdx)

                    if !isCompact {
                        if words.count > 1 && activeIdx < words.count - 1 {
                            let upcomingWords = words.dropFirst(activeIdx + 1).joined(separator: " ")
                            Text(s.upper ? upcomingWords.uppercased() : upcomingWords)
                                .font(.system(size: max(14, min(42, h * 0.085)), weight: .heavy, design: .default))
                                .foregroundStyle(Color.white.opacity(0.38))
                                .minimumScaleFactor(0.2)
                                .lineLimit(1)
                                .frame(width: w * 0.88, alignment: .trailing)
                        } else if !next.isEmpty {
                            Text(next.uppercased())
                                .font(.system(size: max(13, min(28, h * 0.055)), weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.28))
                                .minimumScaleFactor(0.3)
                                .lineLimit(1)
                                .frame(width: w * 0.88, alignment: .center)
                        } else {
                            Spacer().frame(height: max(13, min(28, h * 0.055)))
                        }
                    }
                }
                .frame(width: w, height: h)
            }
        }
    }
}

// 4. COTODAMA BOX (Full-Bleed Acoustic Speaker Drivers & Real Audio Excursion)
struct CotodamaBoxBackground: View {
    var tint: Color = .white
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let bassExcursion = NowPlaying.shared.isPlaying ? CGFloat(lv.low * 14.0) : 0
            let highExcursion = NowPlaying.shared.isPlaying ? CGFloat(lv.high * 6.0) : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let isCompact = h < 150
                let centerX = w / 2

                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.05, green: 0.055, blue: 0.07),
                            Color(red: 0.02, green: 0.022, blue: 0.03)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    // 1. High-Frequency Tweeter (Top Center)
                    let tweeterR = min(w, h) * 0.16
                    ZStack {
                        Circle().fill(Color(white: 0.12)).frame(width: tweeterR * 2, height: tweeterR * 2)
                        Circle().stroke(Color.white.opacity(0.14 + 0.12 * lv.high), lineWidth: 2).frame(width: tweeterR * 2, height: tweeterR * 2)
                        Circle().fill(RadialGradient(colors: [Color(white: 0.34), Color(white: 0.08)], center: .center, startRadius: 0, endRadius: tweeterR * 0.7)).frame(width: tweeterR * 1.4 + highExcursion, height: tweeterR * 1.4 + highExcursion)
                        Circle().fill(Color.white.opacity(0.28)).frame(width: tweeterR * 0.35 + highExcursion * 0.5, height: tweeterR * 0.35 + highExcursion * 0.5)
                    }
                    .position(x: centerX, y: h * 0.25)

                    // 2. Bass Woofer Driver (Bottom Center)
                    let wooferR = min(w, h) * 0.32
                    ZStack {
                        // Radiating Acoustic Wave Ring
                        Circle()
                            .stroke(tint.opacity(0.25 * lv.low), lineWidth: 2.0)
                            .frame(width: wooferR * 2.2 + bassExcursion * 3, height: wooferR * 2.2 + bassExcursion * 3)

                        Circle().fill(Color(white: 0.09)).frame(width: wooferR * 2, height: wooferR * 2)
                        Circle().stroke(Color.white.opacity(0.14 + 0.15 * lv.low), lineWidth: 2.5).frame(width: wooferR * 2, height: wooferR * 2)

                        ForEach(0..<4, id: \.self) { i in
                            Circle()
                                .stroke(Color.white.opacity(0.08), lineWidth: 1.5)
                                .frame(width: max(12, wooferR * 2 * (1.0 - CGFloat(i) * 0.20) + bassExcursion),
                                       height: max(12, wooferR * 2 * (1.0 - CGFloat(i) * 0.20) + bassExcursion))
                        }

                        Circle()
                            .fill(RadialGradient(colors: [Color(white: 0.26), Color(white: 0.06)], center: .center, startRadius: 0, endRadius: wooferR * 0.35))
                            .frame(width: max(10, wooferR * 0.65 + bassExcursion * 1.6), height: max(10, wooferR * 0.65 + bassExcursion * 1.6))
                            .shadow(color: Color.black.opacity(0.6), radius: 6)
                    }
                    .position(x: centerX, y: h * 0.70)

                    // Transparent LCD Dot-Matrix Overlay
                    Canvas { c, size in
                        let step: CGFloat = max(6.0, min(12.0, min(size.width, size.height) * 0.02))
                        var y: CGFloat = 4.0
                        while y < size.height {
                            var x: CGFloat = 4.0
                            while x < size.width {
                                c.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 1.2, height: 1.2)),
                                       with: .color(Color.white.opacity(0.04)))
                                x += step
                            }
                            y += step
                        }
                    }

                    if !isCompact {
                        VStack {
                            HStack {
                                Text("COTODAMA // LYRIC SPEAKER BOX")
                                    .font(.system(size: 8, weight: .heavy, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                Spacer()
                                Text("TRANSPARENT LCD ACOUSTICS")
                                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.3))
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 14)

                            Spacer()

                            HStack(spacing: 3) {
                                ForEach(0..<22, id: \.self) { i in
                                    let band = i < 7 ? lv.low : (i < 15 ? lv.mid : lv.high)
                                    let barH = NowPlaying.shared.isPlaying ? max(4, CGFloat(band * 18 + abs(sin(t * 4 + Double(i) * 0.4)) * 8)) : 4
                                    Capsule()
                                        .fill(LinearGradient(colors: [tint, tint.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                                        .frame(width: 2.5, height: barH)
                                }
                            }
                            .padding(.bottom, 12)
                        }
                    }
                }
            }
        }
    }
}

struct CotodamaBoxView: View {
    let cur: String
    let next: String
    let index: Int
    let progress: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let isCompact = h < 150
                let heroSize = max(16, min(92, min(w * 0.09, h * 0.20))) * CGFloat(s.scale)

                VStack(spacing: isCompact ? 4 : 16) {
                    Spacer(minLength: 0)

                    ZStack {
                        Text(s.upper ? cur.uppercased() : cur)
                            .font(.system(size: heroSize, weight: .heavy, design: .rounded))
                            .foregroundStyle(accent.opacity(0.24 + 0.16 * lv.low))
                            .offset(x: 2, y: 4)
                            .blur(radius: 3)

                        FillText(
                            text: s.upper ? cur.uppercased() : cur,
                            p: progress,
                            on: Color.white,
                            off: Color.white.opacity(0.38)
                        )
                        .font(.system(size: heroSize, weight: .heavy, design: .rounded))
                        .shadow(color: Color.black.opacity(0.75), radius: 8, y: 4)
                        .offset(y: CGFloat(sin(t * 1.4) * (isCompact ? 1 : 3)))
                    }
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.18)
                    .lineLimit(2)
                    .frame(width: w * 0.88)

                    Spacer(minLength: 0)

                    if !isCompact && !next.isEmpty {
                        Text(next)
                            .font(.system(size: max(13, min(28, h * 0.06)), weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.32))
                            .lineLimit(1)
                            .padding(.bottom, max(20, h * 0.06))
                    }
                }
                .frame(width: w, height: h)
            }
        }
    }
}

struct LyricsView: View {
    @ObservedObject var lyrics = LyricsStore.shared
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.theme) private var themeRaw = LyricTheme.bigWord.rawValue
    @AppStorage(K.background) private var bg = "auto"
    @AppStorage(K.font) private var fontStyle = "rounded"
    @AppStorage(K.align) private var alignKey = "center"
    @AppStorage(K.scale) private var scale = 1.0
    @AppStorage(K.upper) private var upper = false
    @AppStorage(K.accent) private var accent = "cover"
    @AppStorage(K.scatter) private var scatter = 0.5
    @AppStorage(K.lean) private var lean = 0.5
    @AppStorage(K.artLyrics) private var artOn = true
    @AppStorage(K.artEffect) private var artEffect = "aura"
    @AppStorage(K.artDim) private var artDim = 0.45
    @AppStorage(K.mode) private var mode = "island"

    var theme: LyricTheme { LyricTheme(rawValue: themeRaw) ?? .bigWords }
    /// Fill-style themes need smooth progress; the rest only change per word/line.
    var tick: Double {
        guard np.isPlaying else { return 1.0 }
        let smooth: [LyricTheme] = [.cotodama, .cotodamaVisualizer, .cotodamaCanvas, .cotodamaFlow, .cotodamaBeat, .cotodamaBox, .karaoke, .poster, .typewriter, .metric, .pop, .glitch, .cinema, .stars, .cyberpunk, .quantum, .prism, .aurora, .cassette, .spotlight, .magazine, .ipod, .matrix, .horizon, .disc, .kineticNeon, .appleMaps, .imessage, .audioCorona, .kineticGrid, .zeroGravity, .hyperTunnel, .newspaper, .bookHighlight, .acidPop, .watermarkEcho, .editorialFlip, .neon, .aura, .minimal, .lens, .terminal, .whisper, .zen, .bigWords]
        let interval = PowerOptimizer.shared.isLowPowerMode ? 0.033 : 0.016
        return smooth.contains(theme) ? interval : 0.1
    }
    var style: LStyle {
        let pal = AdaptiveLyricsPalette.resolve(
            artwork: np.artwork,
            colors: np.colors,
            backgroundMode: mode,
            effect: artEffect,
            isLockScreen: false
        )
        return LStyle(font: fontStyle, scale: scale, align: alignKey == "left" ? .leading : .center,
                      upper: upper, accent: verseAccent(accent, np.colors), colors: np.colors,
                      scatter: scatter, lean: lean, palette: pal)
    }

    var body: some View {
        ZStack {
            if mode != "desktop" {
                ThemeBackground(theme: theme, setting: bg, colors: np.colors, art: np.artwork)
                if artOn {
                    ArtBackground(art: np.artwork, colors: np.colors, effect: artEffect, dim: artDim)
                        .transition(.opacity)
                }
            }
            content
        }
        .foregroundStyle(style.palette?.heroColor ?? .white)
        .shadow(color: (style.palette?.shadowColor ?? .black).opacity(mode == "desktop" ? 0.7 : 0.5), radius: style.palette?.shadowRadius ?? 8)
    }

    @ViewBuilder var content: some View {
        switch lyrics.state {
        case .idle: message(np.track == nil ? "Play a song in Spotify or Apple Music" : "")
        case .loading: message("Finding lyrics…")
        case .none: message("No lyrics found for this song")
        case .plain(let text):
            ScrollView {
                Text(text).font(style.f(20, .medium)).multilineTextAlignment(.center).padding(40)
            }
        case .synced(let lines):
            TimelineView(.periodic(from: .now, by: tick)) { ctx in
                let pos = np.position(at: ctx.date) + lyrics.totalOffset
                SyncedLyrics(theme: theme, lines: lines, index: lineIndex(lines, pos), pos: pos, s: style)
            }
        }
    }

    func message(_ s: String) -> some View {
        Text(s).font(.system(size: 18, weight: .medium)).foregroundStyle(.white.opacity(0.6))
    }
}

// MARK: - Celestial Horizon Theme View

struct HorizonThemeView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let cur = (index >= 0 && index < lines.count) ? lines[index].text : ""
            let prev = (index - 1 >= 0 && index - 1 < lines.count) ? lines[index - 1].text : ""
            let next = (index + 1 < lines.count) ? lines[index + 1].text : ""
            let curWords = cur.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, wordCount: curWords.count)

            GeometryReader { geo in
                let sz = geo.size
                let isCompact = sz.height < 150
                let curSize = max(14, min(52, sz.height * 0.056)) * CGFloat(s.scale)
                let sideSize = max(10, min(26, sz.height * 0.028)) * CGFloat(s.scale)

                ZStack {
                    // Wide glowing Horizon Aura Beam
                    Ellipse()
                        .fill(accent.opacity(0.18 + 0.16 * lv.low))
                        .frame(width: sz.width * 0.92, height: isCompact ? 16 : 64)
                        .blur(radius: isCompact ? 8 : 34)
                        .scaleEffect(x: 1.0 + 0.06 * lv.low, y: 1.0 + 0.18 * lv.low)

                    VStack(spacing: isCompact ? 4 : max(18, sz.height * 0.04)) {
                        if !prev.isEmpty && !isCompact {
                            Text(prev)
                                .font(.system(size: sideSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.35))
                                .shadow(color: Color.black.opacity(0.6), radius: 6)
                                .lineLimit(1)
                                .offset(y: CGFloat(sin(t * 0.8) * 3))
                                .transition(.opacity)
                        }

                        if !cur.isEmpty {
                            VStack(spacing: isCompact ? 4 : 14) {
                                FlowLayout(spacing: isCompact ? 4 : 12) {
                                    ForEach(0..<curWords.count, id: \.self) { wi in
                                        let isLit = wi <= pacing.wordIndex
                                        let isCurW = wi == pacing.wordIndex
                                        Text(s.upper ? curWords[wi].uppercased() : curWords[wi])
                                            .font(.system(size: curSize, weight: .bold, design: .rounded))
                                            .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.38))
                                            .shadow(color: isCurW ? accent.opacity(0.90) : (isLit ? accent.opacity(0.45) : .clear), radius: isCurW ? 18 : 8)
                                            .scaleEffect(isCurW ? 1.06 : 1.0)
                                    }
                                }
                                .frame(maxWidth: sz.width * 0.88)

                                // Animated Full-Spanning Celestial Horizon Bar
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [.clear, accent, Color.white, accent, .clear],
                                            startPoint: UnitPoint(x: 0.1 + 0.15 * sin(t * 1.2), y: 0.5),
                                            endPoint: UnitPoint(x: 0.9 - 0.15 * sin(t * 1.2), y: 0.5)
                                        )
                                    )
                                    .frame(width: min(sz.width * 0.65, CGFloat(180 + 180 * lv.low)), height: isCompact ? 1.5 : 3)
                                    .shadow(color: accent, radius: 8)
                            }
                            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: index)
                        }

                        if !next.isEmpty && !isCompact {
                            Text(next)
                                .font(.system(size: sideSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.35))
                                .shadow(color: Color.black.opacity(0.6), radius: 6)
                                .lineLimit(1)
                                .offset(y: CGFloat(-sin(t * 0.8) * 3))
                                .transition(.opacity)
                        }
                    }
                    .frame(width: sz.width * 0.90)
                    .position(x: sz.width * 0.5, y: sz.height * 0.5)
                }
            }
        }
    }
}
