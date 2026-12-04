import SwiftUI
import AppKit
import ScreenCaptureKit
import CoreMedia
import AudioToolbox

// MARK: - Live audio analysis (optional, needs Screen & System Audio Recording permission)

struct AudioSnapshot {
    var beatTimes: [Double] = []
    var level = 0.0, low = 0.0, mid = 0.0, high = 0.0
    var transient = 0.0
    var active = false
}

/// Listens to the system audio output (not the microphone) and detects bass beats.
/// Nothing is recorded or stored: each buffer is reduced to a few energy numbers and discarded.
final class AudioReactor: NSObject, SCStreamOutput, SCStreamDelegate {
    static let shared = AudioReactor()
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "verse.audio")
    private var stream: SCStream?
    private var running = false
    private var starting = false
    private var status = "Off"
    private var wasRunningBeforeSleep = false

    override init() {
        super.init()
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            self.lock.lock()
            let isRun = self.running
            self.lock.unlock()
            if isRun {
                self.wasRunningBeforeSleep = true
                self.stop()
            }
        }
        ws.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self else { return }
            if self.wasRunningBeforeSleep {
                self.wasRunningBeforeSleep = false
                let d = UserDefaults.standard
                if d.bool(forKey: K.glow) && (d.string(forKey: K.glowSync) ?? "audio") == "audio" {
                    self.start()
                }
            }
        }
    }
    // DSP state (audio queue only)
    private var lp1 = 0.0, lp2 = 0.0, lp3 = 0.0
    private var prevELow = 0.0, avgFlux = 1e-5
    private var peakAll = 1e-3, peakLow = 1e-3, peakMid = 1e-3, peakHigh = 1e-3
    private var floorLow = 1e-4, floorAll = 1e-4
    // published state (guarded by lock)
    private var beats: [Double] = []
    private var level = 0.0, low = 0.0, mid = 0.0, high = 0.0, transient = 0.0
    private var lastSample = 0.0
    private var lastBeat = 0.0

    var statusText: String { lock.lock(); defer { lock.unlock() }; return status }
    private func setStatus(_ s: String) { lock.lock(); status = s; lock.unlock() }

    func snapshot() -> AudioSnapshot {
        lock.lock(); defer { lock.unlock() }
        let now = Date().timeIntervalSinceReferenceDate
        return AudioSnapshot(beatTimes: beats, level: level, low: low, mid: mid, high: high, transient: transient,
                             active: running && now - lastSample < 1.0)
    }

    private func storeStream(_ s: SCStream) { lock.withLock { stream = s } }

    private func finish(_ ok: Bool) { lock.lock(); starting = false; running = ok; lock.unlock() }

    func start() {
        lock.lock()
        if running || starting { lock.unlock(); return }
        starting = true
        lock.unlock()
        Task {
            guard CGPreflightScreenCaptureAccess() else {
                _ = CGRequestScreenCaptureAccess()
                setStatus("Waiting for permission. Allow Verse under System Settings → Privacy & Security → Screen & System Audio Recording, then relaunch Verse.")
                finish(false)
                return
            }
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
                guard let display = content.displays.first else { setStatus("No display found."); finish(false); return }
                let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
                let cfg = SCStreamConfiguration()
                cfg.capturesAudio = true
                cfg.excludesCurrentProcessAudio = true
                cfg.sampleRate = 44100
                cfg.channelCount = 2
                cfg.width = 64
                cfg.height = 64
                cfg.minimumFrameInterval = CMTime(value: 1, timescale: 2)
                let s = SCStream(filter: filter, configuration: cfg, delegate: self)
                try s.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
                try await s.startCapture()
                storeStream(s)
                setStatus("Listening to system audio")
                finish(true)
            } catch {
                setStatus("Audio capture failed: \(error.localizedDescription)")
                finish(false)
            }
        }
    }

    func stop() {
        lock.lock()
        let s = stream
        stream = nil; running = false; starting = false; status = "Off"
        lock.unlock()
        if let s { Task { try? await s.stopCapture() } }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        lock.lock(); running = false; starting = false; status = "Stopped: \(error.localizedDescription)"; lock.unlock()
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio, sampleBuffer.isValid else { return }
        var blockBuffer: CMBlockBuffer?
        let ablSize = MemoryLayout<AudioBufferList>.size + MemoryLayout<AudioBuffer>.size * 2
        withUnsafeTemporaryAllocation(byteCount: ablSize, alignment: 16) { raw in
            guard let rawBase = raw.baseAddress else { return }
            let ablPtr = rawBase.bindMemory(to: AudioBufferList.self, capacity: 1)
            var needed = 0
            let st = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
                sampleBuffer, bufferListSizeNeededOut: &needed, bufferListOut: ablPtr, bufferListSize: ablSize,
                blockBufferAllocator: nil, blockBufferMemoryAllocator: nil,
                flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment, blockBufferOut: &blockBuffer)
            guard st == noErr else { return }
            let list = UnsafeMutableAudioBufferListPointer(ablPtr)
            guard let first = list.first, let data = first.mData else { return }
            let n = Int(first.mDataByteSize) / MemoryLayout<Float>.size
            guard n > 0 else { return }
            process(data.assumingMemoryBound(to: Float.self), n)
        }
        _ = blockBuffer
    }

    private func process(_ p: UnsafePointer<Float>, _ n: Int) {
        // Multi-band cascade filters:
        // lp1: ~120 Hz low-pass (sub-bass / kick punch)
        // lp2: ~500 Hz low-pass (bassline / lower body)
        // lp3: ~3000 Hz low-pass (vocal core / presence)
        // high: >3 kHz (sparkle / percussion transients)
        let a1 = 0.017   // ~120 Hz at 44.1 kHz
        let a2 = 0.068   // ~500 Hz
        let a3 = 0.35    // ~3000 Hz
        var eAll = 0.0, eLow = 0.0, eMid = 0.0, eHigh = 0.0
        for i in 0..<n {
            let x = Double(p[i])
            lp1 += a1 * (x - lp1)
            lp2 += a2 * (x - lp2)
            lp3 += a3 * (x - lp3)
            let sub = lp1
            let midVal = lp3 - lp2
            let highVal = x - lp3
            eAll += x * x
            eLow += sub * sub
            eMid += midVal * midVal
            eHigh += highVal * highVal
        }
        let inv = 1.0 / Double(n)
        eAll *= inv; eLow *= inv; eMid *= inv; eHigh *= inv
        let rms = sqrt(eAll), rl = sqrt(eLow), rm = sqrt(eMid), rh = sqrt(eHigh)

        // Adaptive peak tracking with instantaneous attack and smooth natural decay
        peakAll = max(peakAll * 0.995, rms, 1e-4)
        peakLow = max(peakLow * 0.992, rl, 1e-4)
        peakMid = max(peakMid * 0.994, rm, 1e-4)
        peakHigh = max(peakHigh * 0.994, rh, 1e-4)

        // Dynamic floor tracking for auto-contrast on quiet music
        floorLow = min(floorLow * 1.002, eLow)
        floorAll = min(floorAll * 1.002, eAll)

        // Spectral Flux (Onset Detection): Fast transient tracking
        let flux = max(0.0, eLow - prevELow)
        prevELow = eLow
        avgFlux = avgFlux * 0.88 + flux * 0.12

        let now = Date().timeIntervalSinceReferenceDate
        let isBeat = flux > max(avgFlux * 1.55, 1.2e-5) && (now - lastBeat > 0.16)

        // Normalized energy levels [0...1]
        let normLevel = min(1.0, max(0.0, (rms - floorAll) / max(1e-4, peakAll - floorAll)))
        let normLow = min(1.0, max(0.0, pow(rl / peakLow, 1.2)))
        let normMid = min(1.0, max(0.0, rm / peakMid))
        let normHigh = min(1.0, max(0.0, rh / peakHigh))
        let transVal = min(1.0, flux / max(1e-4, avgFlux * 2.8))

        lock.lock()
        // Fast musical attack & smooth natural decay
        level = max(level * 0.82, normLevel)
        low = max(low * 0.78, normLow)
        mid = max(mid * 0.82, normMid)
        high = max(high * 0.82, normHigh)
        transient = max(transient * 0.70, transVal)
        lastSample = now

        if isBeat {
            lastBeat = now
            beats.append(now)
            if beats.count > 6 { beats.removeFirst() }
        }
        lock.unlock()
    }
}

// MARK: - Beat source used by the glow

struct BeatSample {
    var ages: [Double]       // seconds since the most recent beats, newest first
    var level: Double
    var low: Double
    var mid: Double
    var high: Double
    var transient: Double = 0.0
}

private final class PulseBox { var idx = -2; var t = 0.0 }

struct EdgeGlowView: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared
    @AppStorage(K.glowStyle) private var style = "border"
    @AppStorage(K.glowSync) private var sync = "audio"
    @AppStorage(K.glowColor) private var colorKey = "cover"
    @AppStorage(K.glowIntensity) private var intensity = 0.8
    @AppStorage(K.glowWidth) private var width = 6.0
    @AppStorage(K.glowBPM) private var bpm = 100.0
    @AppStorage(K.glowSens) private var sens = 1.0
    @State private var box = PulseBox()

    var cols: [Color] {
        switch colorKey {
        case "rainbow": return [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink]
        case "cover": return np.colors.isEmpty ? [verseAccent(colorKey, []), Color.cyan] : np.colors
        default:
            let c = verseAccent(colorKey, np.colors)
            return [c, c.opacity(0.7), c]
        }
    }

    func sample(_ now: Date) -> BeatSample {
        let t = now.timeIntervalSinceReferenceDate
        guard np.isPlaying else { return BeatSample(ages: [], level: 0.06, low: 0.05, mid: 0.05, high: 0.05, transient: 0.0) }
        var mode = sync
        let snap = AudioReactor.shared.snapshot()
        if mode == "audio" && !snap.active { mode = "bpm" }   // falls back until audio is available
        switch mode {
        case "audio":
            let g = sens
            let ages = snap.beatTimes.map { t - $0 }.filter { $0 >= 0 && $0 < 2 }.sorted()
            return BeatSample(ages: ages,
                              level: min(1, snap.level * g),
                              low: min(1, snap.low * g),
                              mid: min(1, snap.mid * g),
                              high: min(1, snap.high * g),
                              transient: min(1, snap.transient * g))
        case "lyrics":
            var idx = -1
            if case .synced(let lines) = lyrics.state { idx = lineIndex(lines, np.position(at: now) + lyrics.totalOffset) }
            if idx != box.idx { box.idx = idx; box.t = t }
            let age = t - box.t
            let k = exp(-age * 2.5)
            return BeatSample(ages: [age], level: 0.3 + 0.5 * k, low: k, mid: 0.4 + 0.3 * sin(t * 2), high: 0.35 + 0.3 * sin(t * 3.1), transient: k)
        case "smooth":
            let age = t.truncatingRemainder(dividingBy: 2.4)
            let k = exp(-age * 1.5)
            return BeatSample(ages: [age], level: 0.3 + 0.4 * k, low: k, mid: 0.5 + 0.3 * sin(t * 1.3), high: 0.4 + 0.3 * sin(t * 2.2), transient: k * 0.4)
        default:
            let period = 60 / max(bpm, 30)
            let songPos = np.position(at: now)
            let ph = songPos.truncatingRemainder(dividingBy: period)
            let k = exp(-ph * 8.0)
            let offbeat = exp(-abs(ph - period * 0.5) * 11.0) * 0.4
            let lowE = min(1.0, k * 0.95 + offbeat * 0.4)
            return BeatSample(ages: [ph, ph + period, ph + 2 * period],
                              level: 0.28 + 0.68 * lowE,
                              low: lowE,
                              mid: 0.40 + 0.35 * sin(t * 2.4),
                              high: 0.35 + 0.35 * sin(t * 3.6),
                              transient: k)
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
            let smp = sample(ctx.date)
            let t = ctx.date.timeIntervalSinceReferenceDate
            Canvas { c, sz in
                GlowRenderer.draw(&c, size: sz, style: style, cols: cols, smp: smp, t: t,
                                  intensity: intensity, width: width)
            }
        }
        .allowsHitTesting(false)
    }
}

@MainActor
enum GlowRenderer {
    static func draw(_ c: inout GraphicsContext, size: CGSize, style: String, cols: [Color],
                     smp: BeatSample, t: Double, intensity: Double, width: Double) {
        guard !cols.isEmpty else { return }
        func col(_ i: Int) -> Color { cols[((i % cols.count) + cols.count) % cols.count] }

        // Accurately match musical dynamics: punchy transients, kick hits, and continuous harmonic energy
        let beatPulse = smp.ages.first.map { exp(-$0 * 9.0) } ?? 0.0
        let bassPulse = pow(min(1.0, smp.low * 1.35), 1.3)
        let transPulse = smp.transient
        let pulse = max(beatPulse, bassPulse, transPulse * 0.92, min(1.0, smp.level * 0.85))

        let dynamicFloor = 0.12 + 0.14 * smp.level
        let power = intensity * (dynamicFloor + (1.0 - dynamicFloor) * pulse)
        let rect = CGRect(origin: .zero, size: size)
        let w = CGFloat(width)

        switch style {
        case "rim":
            // Circulating radiant orbital beam around screen perimeter.
            // Completely borderless: NO stroke wires, NO white core.
            let speed = 42.0 + 32.0 * smp.level
            let angle = (t * speed).truncatingRemainder(dividingBy: 360.0)
            let reach = max(40.0, w * (4.8 + 2.6 * CGFloat(pulse)))
            let alpha = min(0.95, power * 0.96)

            // Dynamic circulating gradient with saturated colors only (NO WHITE)
            let rimColors = [
                col(0).opacity(0.12),
                col(1).opacity(0.40),
                col(2).opacity(0.92), // Radiant colored head
                col(0).opacity(0.70),
                col(1).opacity(0.35),
                col(2).opacity(0.15),
                col(0).opacity(0.12)
            ]
            let conic = GraphicsContext.Shading.conicGradient(
                Gradient(colors: rimColors),
                center: CGPoint(x: size.width / 2, y: size.height / 2),
                angle: .degrees(angle)
            )

            // Soft perimeter ambient glow bleed (Ambilight style)
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(32.0, w * 4.2)))
                l.opacity = min(0.85, alpha)
                l.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 1.3)), with: conic)
                l.fill(Path(CGRect(x: 0, y: size.height - reach * 1.3, width: size.width, height: reach * 1.3)), with: conic)
                l.fill(Path(CGRect(x: 0, y: 0, width: reach * 1.3, height: size.height)), with: conic)
                l.fill(Path(CGRect(x: size.width - reach * 1.3, y: 0, width: reach * 1.3, height: size.height)), with: conic)
            }

            // Focused inner ambient bloom
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(14.0, w * 2.0)))
                l.opacity = min(0.80, alpha * 0.88)
                l.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 0.65)), with: conic)
                l.fill(Path(CGRect(x: 0, y: size.height - reach * 0.65, width: size.width, height: reach * 0.65)), with: conic)
                l.fill(Path(CGRect(x: 0, y: 0, width: reach * 0.65, height: size.height)), with: conic)
                l.fill(Path(CGRect(x: size.width - reach * 0.65, y: 0, width: reach * 0.65, height: size.height)), with: conic)
            }

            // Near-bezel radiant beam halo (diffused fill, NO stroke)
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(6.0, w * 0.9)))
                l.opacity = min(0.88, alpha * 0.92)
                l.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 0.28)), with: conic)
                l.fill(Path(CGRect(x: 0, y: size.height - reach * 0.28, width: size.width, height: reach * 0.28)), with: conic)
                l.fill(Path(CGRect(x: 0, y: 0, width: reach * 0.28, height: size.height)), with: conic)
                l.fill(Path(CGRect(x: size.width - reach * 0.28, y: 0, width: reach * 0.28, height: size.height)), with: conic)
            }

        case "spectrum":
            // Sleek acoustic light pillars rising from bottom and top bezels
            let n = 64
            let bw = size.width / CGFloat(n)
            let maxReach = (55.0 + w * 10.0) * CGFloat(intensity)

            // Base ambient light bleed along bottom bezel
            c.drawLayer { l in
                l.addFilter(.blur(radius: 20))
                l.opacity = min(0.70, power * 0.75)
                l.fill(
                    Path(CGRect(x: 0, y: size.height - 35, width: size.width, height: 35)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, col(0).opacity(0.85)]),
                        startPoint: CGPoint(x: size.width * 0.5, y: size.height - 35),
                        endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                    )
                )
            }

            for i in 0..<n {
                let f = Double(i) / Double(n - 1)
                // Interpolate frequency band energy
                let band: Double
                if f < 0.25 {
                    band = smp.low * (1.0 - f * 0.5)
                } else if f < 0.70 {
                    band = smp.mid * (0.8 + 0.4 * sin(f * .pi))
                } else {
                    band = smp.high * (0.85 + 0.3 * (f - 0.70) / 0.30)
                }
                let wobPhase = t * (2.0 + f * 3.5) + Double(i) * 0.55
                let wob = 0.55 + 0.45 * abs(sin(wobPhase))
                let colH = max(6.0, maxReach * CGFloat(band * wob * (0.6 + 0.4 * pulse)))
                let barColor = col(Int(f * Double(cols.count - 1) + 0.5))
                let x = CGFloat(i) * bw + bw * 0.16
                let barW = bw * 0.68
                let cornerR = barW * 0.45

                // Bottom pillar with vertical gradient falloff into center
                let bottomRect = CGRect(x: x, y: size.height - colH, width: barW, height: colH)
                c.fill(
                    Path(roundedRect: bottomRect, cornerRadius: cornerR),
                    with: .linearGradient(
                        Gradient(colors: [barColor.opacity(0.20), barColor.opacity(min(0.95, power * 0.95))]),
                        startPoint: CGPoint(x: x, y: size.height - colH),
                        endPoint: CGPoint(x: x, y: size.height)
                    )
                )

                // Top subtle mirror pillar (45% height)
                let topH = colH * 0.45
                let topRect = CGRect(x: x, y: 0, width: barW, height: topH)
                c.fill(
                    Path(roundedRect: topRect, cornerRadius: cornerR),
                    with: .linearGradient(
                        Gradient(colors: [barColor.opacity(min(0.70, power * 0.70)), barColor.opacity(0.10)]),
                        startPoint: CGPoint(x: x, y: 0),
                        endPoint: CGPoint(x: x, y: topH)
                    )
                )
            }

        case "corners":
            // Soft explosive atmospheric quadrant flares anchored in 4 corners
            let r = CGFloat(190 + w * 15) + CGFloat(pulse) * 280
            let cornerPts: [(CGPoint, Color, Double)] = [
                (CGPoint.zero, col(0), smp.low),
                (CGPoint(x: size.width, y: 0), col(1), smp.mid),
                (CGPoint(x: 0, y: size.height), col(1), smp.low),
                (CGPoint(x: size.width, y: size.height), col(2), smp.high)
            ]
            for (p, clr, bandE) in cornerPts {
                let flarePower = power * (0.65 + 0.35 * bandE)
                c.drawLayer { l in
                    l.addFilter(.blur(radius: max(24.0, w * 3.0)))
                    l.fill(
                        Path(rect),
                        with: .radialGradient(
                            Gradient(stops: [
                                .init(color: clr.opacity(min(0.92, flarePower * 0.92)), location: 0.0),
                                .init(color: clr.opacity(min(0.45, flarePower * 0.45)), location: 0.45),
                                .init(color: Color.clear, location: 1.0)
                            ]),
                            center: p,
                            startRadius: 0,
                            endRadius: r
                        )
                    )
                }
            }

        case "aurora":
            // Northern lights rising organically from the bottom edge
            let h = size.height * CGFloat(0.09 + 0.18 * smp.level) + CGFloat(pulse) * 95 * CGFloat(w / 6.0)
            c.drawLayer { l in
                l.addFilter(.blur(radius: 16))
                for j in 0..<4 {
                    var p = Path()
                    p.move(to: CGPoint(x: 0, y: size.height))
                    var x: CGFloat = 0
                    let step: CGFloat = 12
                    while x <= size.width + step {
                        let jd = Double(j)
                        let ph1 = Double(x) / 190.0 + t * (0.65 + jd * 0.28) + jd * 1.6
                        let ph2 = Double(x) / 95.0 - t * (0.45 + jd * 0.20) + jd * 2.4
                        let wave = 0.60 * sin(ph1) + 0.40 * sin(ph2)
                        let k = CGFloat(0.55 + 0.45 * wave)
                        p.addLine(to: CGPoint(x: x, y: size.height - h * k))
                        x += step
                    }
                    p.addLine(to: CGPoint(x: size.width, y: size.height))
                    p.closeSubpath()

                    let layerColor = col(j)
                    l.fill(
                        p,
                        with: .linearGradient(
                            Gradient(colors: [layerColor.opacity(min(0.85, power * 0.85)), Color.clear]),
                            startPoint: CGPoint(x: size.width * 0.5, y: size.height),
                            endPoint: CGPoint(x: size.width * 0.5, y: size.height - h * 1.15)
                        )
                    )
                }
            }

        case "laser":
            // Dual counter-propagating laser streaks racing along screen bezels
            let reach = max(36.0, w * (4.2 + 2.4 * CGFloat(pulse)))
            let speed = 0.32 + 0.22 * smp.level
            let perimeter = 2.0 * (size.width + size.height)
            guard perimeter > 10 else { return }

            func ptOnPerimeter(_ frac: Double) -> CGPoint {
                let f = frac.truncatingRemainder(dividingBy: 1.0)
                let d = (f < 0 ? f + 1.0 : f) * perimeter
                let w = size.width, h = size.height
                if d < w { return CGPoint(x: d, y: 0) }
                else if d < w + h { return CGPoint(x: w, y: d - w) }
                else if d < 2 * w + h { return CGPoint(x: w - (d - (w + h)), y: h) }
                else { return CGPoint(x: 0, y: h - (d - (2 * w + h))) }
            }

            let tFrac = t * speed
            let head1Frac = tFrac.truncatingRemainder(dividingBy: 1.0)
            let head2Frac = (1.0 - tFrac).truncatingRemainder(dividingBy: 1.0)
            let head1 = ptOnPerimeter(head1Frac)
            let head2 = ptOnPerimeter(head2Frac)

            // Render laser tails
            let tailSamples = 18
            let tailLengthFrac = 0.20

            for pass in 0..<2 {
                let isClockwise = pass == 0
                let baseHead = isClockwise ? head1Frac : head2Frac
                let headColor = isClockwise ? col(0) : col(1)

                for step in 0..<tailSamples {
                    let k = Double(step) / Double(tailSamples)
                    let frac = isClockwise ? (baseHead - k * tailLengthFrac) : (baseHead + k * tailLengthFrac)
                    let pt = ptOnPerimeter(frac)
                    let sparkR = max(14.0, w * (2.0 + 1.8 * CGFloat(1.0 - k) * CGFloat(pulse)))
                    let alphaK = (1.0 - k) * power

                    c.drawLayer { l in
                        l.addFilter(.blur(radius: max(10.0, w * 1.5)))
                        l.fill(
                            Path(ellipseIn: CGRect(x: pt.x - sparkR, y: pt.y - sparkR, width: sparkR * 2, height: sparkR * 2)),
                            with: .radialGradient(
                                Gradient(colors: [headColor.opacity(alphaK * 0.85), Color.clear]),
                                center: pt,
                                startRadius: 0,
                                endRadius: sparkR
                            )
                        )
                    }
                }
            }

            // High-energy collision burst when heads pass or on bass transient
            let dx = head1.x - head2.x, dy = head1.y - head2.y
            let dist = sqrt(dx * dx + dy * dy)
            if dist < 120 || smp.transient > 0.4 {
                let burstCenter = dist < 120 ? CGPoint(x: (head1.x + head2.x) * 0.5, y: (head1.y + head2.y) * 0.5) : head1
                let burstR = max(50.0, reach * 1.8) * CGFloat(max(pulse, smp.transient))
                c.drawLayer { l in
                    l.addFilter(.blur(radius: 28))
                    l.fill(
                        Path(ellipseIn: CGRect(x: burstCenter.x - burstR, y: burstCenter.y - burstR, width: burstR * 2, height: burstR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [col(2).opacity(power * 0.95), Color.clear]),
                            center: burstCenter,
                            startRadius: 0,
                            endRadius: burstR
                        )
                    )
                }
            }

        case "plasma":
            // Undulating turbulent solar plasma eddies hugging the bezel perimeter
            let reach = max(38.0, w * (4.5 + 2.5 * CGFloat(pulse)))
            let alpha = min(0.94, power * 0.95)

            c.drawLayer { l in
                l.addFilter(.blur(radius: max(22.0, w * 2.8)))
                l.opacity = alpha

                // Edge 1: Top
                var topP = Path()
                topP.move(to: CGPoint.zero)
                var x: CGFloat = 0
                while x <= size.width + 15 {
                    let u = Double(x) / Double(size.width)
                    let wave = sin(u * .pi * 6.0 + t * 2.6) * 0.5 + cos(u * .pi * 12.0 - t * 3.8) * 0.5
                    let dy = reach * CGFloat(0.55 + 0.45 * wave * (0.7 + 0.3 * smp.low))
                    topP.addLine(to: CGPoint(x: x, y: dy))
                    x += 15
                }
                topP.addLine(to: CGPoint(x: size.width, y: 0))
                topP.closeSubpath()
                l.fill(topP, with: .linearGradient(
                    Gradient(colors: [col(0).opacity(0.85), Color.clear]),
                    startPoint: CGPoint(x: size.width * 0.5, y: 0),
                    endPoint: CGPoint(x: size.width * 0.5, y: reach)
                ))

                // Edge 2: Bottom
                var botP = Path()
                botP.move(to: CGPoint(x: 0, y: size.height))
                x = 0
                while x <= size.width + 15 {
                    let u = Double(x) / Double(size.width)
                    let wave = sin(u * .pi * 6.0 - t * 2.4) * 0.5 + cos(u * .pi * 10.0 + t * 3.4) * 0.5
                    let dy = reach * CGFloat(0.55 + 0.45 * wave * (0.7 + 0.3 * smp.low))
                    botP.addLine(to: CGPoint(x: x, y: size.height - dy))
                    x += 15
                }
                botP.addLine(to: CGPoint(x: size.width, y: size.height))
                botP.closeSubpath()
                l.fill(botP, with: .linearGradient(
                    Gradient(colors: [Color.clear, col(1).opacity(0.85)]),
                    startPoint: CGPoint(x: size.width * 0.5, y: size.height - reach),
                    endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                ))

                // Edge 3: Left
                var leftP = Path()
                leftP.move(to: CGPoint.zero)
                var y: CGFloat = 0
                while y <= size.height + 15 {
                    let u = Double(y) / Double(size.height)
                    let wave = sin(u * .pi * 5.0 + t * 2.2) * 0.5 + cos(u * .pi * 9.0 - t * 3.1) * 0.5
                    let dx = reach * CGFloat(0.55 + 0.45 * wave * (0.7 + 0.3 * smp.mid))
                    leftP.addLine(to: CGPoint(x: dx, y: y))
                    y += 15
                }
                leftP.addLine(to: CGPoint(x: 0, y: size.height))
                leftP.closeSubpath()
                l.fill(leftP, with: .linearGradient(
                    Gradient(colors: [col(2).opacity(0.85), Color.clear]),
                    startPoint: CGPoint(x: 0, y: size.height * 0.5),
                    endPoint: CGPoint(x: reach, y: size.height * 0.5)
                ))

                // Edge 4: Right
                var rightP = Path()
                rightP.move(to: CGPoint(x: size.width, y: 0))
                y = 0
                while y <= size.height + 15 {
                    let u = Double(y) / Double(size.height)
                    let wave = sin(u * .pi * 5.0 - t * 2.0) * 0.5 + cos(u * .pi * 9.0 + t * 2.8) * 0.5
                    let dx = reach * CGFloat(0.55 + 0.45 * wave * (0.7 + 0.3 * smp.high))
                    rightP.addLine(to: CGPoint(x: size.width - dx, y: y))
                    y += 15
                }
                rightP.addLine(to: CGPoint(x: size.width, y: size.height))
                rightP.closeSubpath()
                l.fill(rightP, with: .linearGradient(
                    Gradient(colors: [Color.clear, col(0).opacity(0.85)]),
                    startPoint: CGPoint(x: size.width - reach, y: size.height * 0.5),
                    endPoint: CGPoint(x: size.width, y: size.height * 0.5)
                ))
            }

        case "stardust":
            // Floating starlight motes and embers dancing along display margins
            let count = 48
            let perimeter = 2.0 * (size.width + size.height)
            guard perimeter > 10 else { return }

            func ptOnPerimeter(_ frac: Double) -> (pt: CGPoint, normal: CGPoint) {
                let f = frac.truncatingRemainder(dividingBy: 1.0)
                let d = (f < 0 ? f + 1.0 : f) * perimeter
                let w = size.width, h = size.height
                if d < w {
                    return (CGPoint(x: d, y: 0), CGPoint(x: 0, y: 1))
                } else if d < w + h {
                    return (CGPoint(x: w, y: d - w), CGPoint(x: -1, y: 0))
                } else if d < 2 * w + h {
                    return (CGPoint(x: w - (d - (w + h)), y: h), CGPoint(x: 0, y: -1))
                } else {
                    return (CGPoint(x: 0, y: h - (d - (2 * w + h))), CGPoint(x: 1, y: 0))
                }
            }

            for i in 0..<count {
                let id = Double(i)
                let baseFrac = id / Double(count)
                let spd = 0.04 + 0.03 * Double((i * 17) % 10) / 10.0
                let currentFrac = baseFrac + t * spd * (i % 2 == 0 ? 1.0 : -1.0)
                let (basePt, norm) = ptOnPerimeter(currentFrac)

                // Bass transient pushes embers inward towards center
                let inwardDist = CGFloat(12.0 + 38.0 * pulse + 16.0 * sin(t * 2.5 + id))
                let pt = CGPoint(
                    x: basePt.x + norm.x * inwardDist,
                    y: basePt.y + norm.y * inwardDist
                )

                let tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 3.0 + id * 1.7))
                let r: CGFloat = CGFloat(4.0 + 3.5 * tw + 3.0 * pulse)
                let emberCol = col(i)

                c.drawLayer { l in
                    l.addFilter(.blur(radius: max(6.0, r * 1.5)))
                    l.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r * 2, y: pt.y - r * 2, width: r * 4, height: r * 4)),
                        with: .radialGradient(
                            Gradient(colors: [emberCol.opacity(power * tw * 0.90), Color.clear]),
                            center: pt,
                            startRadius: 0,
                            endRadius: r * 2
                        )
                    )
                }

                // Delicate diamond sparkle on larger motes
                if i % 3 == 0 {
                    let flareLen: CGFloat = r * 1.8
                    let flareW: CGFloat = 1.2
                    var star = Path()
                    star.move(to: CGPoint(x: pt.x - flareLen, y: pt.y)); star.addLine(to: CGPoint(x: pt.x, y: pt.y - flareW))
                    star.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y)); star.addLine(to: CGPoint(x: pt.x, y: pt.y + flareW)); star.closeSubpath()
                    star.move(to: CGPoint(x: pt.x, y: pt.y - flareLen)); star.addLine(to: CGPoint(x: pt.x - flareW, y: pt.y))
                    star.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y)); star.addLine(to: CGPoint(x: pt.x + flareW, y: pt.y)); star.closeSubpath()

                    c.fill(star, with: .color(emberCol.opacity(power * tw * 0.85)))
                }
            }

        default: // border - Pure borderless atmospheric Ambilight bloom (ZERO white borders, ZERO strokes)
            let reach = max(38.0, w * (4.8 + 2.8 * CGFloat(pulse)))
            let alpha = min(1.0, power * 0.95)

            let c0 = col(0)
            let c1 = col(1)
            let c2 = col(2)

            // Tier 1: Wide atmospheric outer bleed (Ambilight wash into room)
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(34.0, w * 4.2)))
                l.opacity = min(0.88, alpha * 0.92)

                // Top edge
                l.fill(
                    Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 1.4)),
                    with: .linearGradient(
                        Gradient(colors: [c0.opacity(0.85), c1.opacity(0.35), Color.clear]),
                        startPoint: CGPoint(x: size.width * 0.5, y: 0),
                        endPoint: CGPoint(x: size.width * 0.5, y: reach * 1.4)
                    )
                )
                // Bottom edge
                l.fill(
                    Path(CGRect(x: 0, y: size.height - reach * 1.4, width: size.width, height: reach * 1.4)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c2.opacity(0.35), c0.opacity(0.85)]),
                        startPoint: CGPoint(x: size.width * 0.5, y: size.height - reach * 1.4),
                        endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                    )
                )
                // Left edge
                l.fill(
                    Path(CGRect(x: 0, y: 0, width: reach * 1.4, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [c1.opacity(0.85), c0.opacity(0.35), Color.clear]),
                        startPoint: CGPoint(x: 0, y: size.height * 0.5),
                        endPoint: CGPoint(x: reach * 1.4, y: size.height * 0.5)
                    )
                )
                // Right edge
                l.fill(
                    Path(CGRect(x: size.width - reach * 1.4, y: 0, width: reach * 1.4, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c1.opacity(0.35), c2.opacity(0.85)]),
                        startPoint: CGPoint(x: size.width - reach * 1.4, y: size.height * 0.5),
                        endPoint: CGPoint(x: size.width, y: size.height * 0.5)
                    )
                )
            }

            // Tier 2: Mid-depth focused ambient radiance
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(16.0, w * 2.1)))
                l.opacity = min(0.85, alpha * 0.88)

                l.fill(
                    Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 0.70)),
                    with: .linearGradient(
                        Gradient(colors: [c0.opacity(0.90), c1.opacity(0.40), Color.clear]),
                        startPoint: CGPoint(x: size.width * 0.5, y: 0),
                        endPoint: CGPoint(x: size.width * 0.5, y: reach * 0.70)
                    )
                )
                l.fill(
                    Path(CGRect(x: 0, y: size.height - reach * 0.70, width: size.width, height: reach * 0.70)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c2.opacity(0.40), c0.opacity(0.90)]),
                        startPoint: CGPoint(x: size.width * 0.5, y: size.height - reach * 0.70),
                        endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                    )
                )
                l.fill(
                    Path(CGRect(x: 0, y: 0, width: reach * 0.70, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [c1.opacity(0.90), c0.opacity(0.40), Color.clear]),
                        startPoint: CGPoint(x: 0, y: size.height * 0.5),
                        endPoint: CGPoint(x: reach * 0.70, y: size.height * 0.5)
                    )
                )
                l.fill(
                    Path(CGRect(x: size.width - reach * 0.70, y: 0, width: reach * 0.70, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c1.opacity(0.40), c2.opacity(0.90)]),
                        startPoint: CGPoint(x: size.width - reach * 0.70, y: size.height * 0.5),
                        endPoint: CGPoint(x: size.width, y: size.height * 0.5)
                    )
                )
            }

            // Tier 3: Intense Bezel Proximity Bloom (diffused halo hugging bezels, NO stroke)
            c.drawLayer { l in
                l.addFilter(.blur(radius: max(7.0, w * 0.95)))
                l.opacity = min(0.92, alpha * 0.95)

                l.fill(
                    Path(CGRect(x: 0, y: 0, width: size.width, height: reach * 0.32)),
                    with: .linearGradient(
                        Gradient(colors: [c0.opacity(0.95), Color.clear]),
                        startPoint: CGPoint(x: size.width * 0.5, y: 0),
                        endPoint: CGPoint(x: size.width * 0.5, y: reach * 0.32)
                    )
                )
                l.fill(
                    Path(CGRect(x: 0, y: size.height - reach * 0.32, width: size.width, height: reach * 0.32)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c0.opacity(0.95)]),
                        startPoint: CGPoint(x: size.width * 0.5, y: size.height - reach * 0.32),
                        endPoint: CGPoint(x: size.width * 0.5, y: size.height)
                    )
                )
                l.fill(
                    Path(CGRect(x: 0, y: 0, width: reach * 0.32, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [c1.opacity(0.95), Color.clear]),
                        startPoint: CGPoint(x: 0, y: size.height * 0.5),
                        endPoint: CGPoint(x: reach * 0.32, y: size.height * 0.5)
                    )
                )
                l.fill(
                    Path(CGRect(x: size.width - reach * 0.32, y: 0, width: reach * 0.32, height: size.height)),
                    with: .linearGradient(
                        Gradient(colors: [Color.clear, c2.opacity(0.95)]),
                        startPoint: CGPoint(x: size.width - reach * 0.32, y: size.height * 0.5),
                        endPoint: CGPoint(x: size.width, y: size.height * 0.5)
                    )
                )
            }

            // Tier 4: Four corner soft radial blooms
            let cornerR = reach * 1.8
            let cornerPts: [(CGPoint, Color)] = [
                (CGPoint.zero, c0),
                (CGPoint(x: size.width, y: 0), c1),
                (CGPoint(x: 0, y: size.height), c1),
                (CGPoint(x: size.width, y: size.height), c2)
            ]
            for (pt, colr) in cornerPts {
                c.drawLayer { l in
                    l.addFilter(.blur(radius: max(26.0, w * 3.5)))
                    l.fill(
                        Path(ellipseIn: CGRect(x: pt.x - cornerR, y: pt.y - cornerR, width: cornerR * 2, height: cornerR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [colr.opacity(alpha * 0.75), Color.clear]),
                            center: pt,
                            startRadius: 0,
                            endRadius: cornerR
                        )
                    )
                }
            }
        }
    }
}

// MARK: - Settings tab

struct GlowTab: View {
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.glow) private var glow = false
    @AppStorage(K.glowStyle) private var style = "border"
    @AppStorage(K.glowSync) private var sync = "audio"
    @AppStorage(K.glowColor) private var colorKey = "cover"
    @AppStorage(K.glowIntensity) private var intensity = 0.8
    @AppStorage(K.glowWidth) private var width = 6.0
    @AppStorage(K.glowBPM) private var bpm = 100.0
    @AppStorage(K.glowSens) private var sens = 1.0

    private var tint: Color { np.colors.first ?? Color(red: 1.0, green: 0.28, blue: 0.58) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Beat Edge Glow",
                    subtitle: "Borderless sub-bass ambient lighting diffusing cleanly around display bezels",
                    icon: "sparkles",
                    tint: tint
                )

                StudioCard(title: "Perimeter Lighting", tint: tint) {
                    Toggle("Enable screen edge beat glow", isOn: $glow)
                        .toggleStyle(.switch)

                    Divider().overlay(Color.white.opacity(0.08))

                    HStack {
                        Text("Glow Style")
                        Spacer()
                        Picker("", selection: $style) {
                            Text("Atmospheric Bloom").tag("border")
                            Text("Orbital Beam").tag("rim")
                            Text("Spectrum Bars").tag("spectrum")
                            Text("Corner Flares").tag("corners")
                            Text("Aurora Borealis").tag("aurora")
                            Text("Laser Pulse").tag("laser")
                            Text("Plasma Flow").tag("plasma")
                            Text("Cosmic Embers").tag("stardust")
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }

                    HStack {
                        Text("Color Source")
                        Spacer()
                        Picker("", selection: $colorKey) {
                            Text("From album art").tag("cover")
                            Text("Rainbow spectrum").tag("rainbow")
                            Text("Pink").tag("pink")
                            Text("Cyan").tag("cyan")
                            Text("Green").tag("green")
                            Text("Orange").tag("orange")
                            Text("White").tag("white")
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }

                    HStack {
                        Text("Intensity")
                        Slider(value: $intensity, in: 0.2...1)
                        Text("\(Int(intensity * 100))%")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Bloom Spread")
                            Slider(value: $width, in: 1...30, step: 1)
                            Text("\(Int(width)) pt")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .frame(width: 44, alignment: .trailing)
                        }
                        HStack(spacing: 8) {
                            Text("Presets").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button("Hairline 2pt") { width = 2 }
                            Button("Balanced 6pt") { width = 6 }
                            Button("Bold 12pt") { width = 12 }
                            Button("Cinema 24pt") { width = 24 }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }

                StudioCard(title: "Audio & Beat Sync Engine", tint: tint) {
                    HStack {
                        Text("Sync Source")
                        Spacer()
                        Picker("", selection: $sync) {
                            Text("Live System Audio DSP").tag("audio")
                            Text("Tempo (BPM)").tag("bpm")
                            Text("Lyric Lines").tag("lyrics")
                            Text("Gentle Breathing").tag("smooth")
                        }
                        .labelsHidden()
                        .frame(width: 210)
                    }

                    if sync == "bpm" {
                        HStack {
                            Text("Tempo")
                            Slider(value: $bpm, in: 60...180, step: 1)
                            Text("\(Int(bpm)) BPM")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .frame(width: 64, alignment: .trailing)
                        }
                        Text("Beats count from the start of the track — match your song's BPM for tightest hit alignment.")
                            .font(.caption).foregroundStyle(.secondary)
                    }

                    if sync == "audio" {
                        HStack {
                            Text("Input Sensitivity")
                            Slider(value: $sens, in: 0.5...3)
                            Text(String(format: "%.1fx", sens))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .frame(width: 44, alignment: .trailing)
                        }

                        TimelineView(.periodic(from: .now, by: 1)) { _ in
                            let active = AudioReactor.shared.snapshot().active
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(active ? Color.green : Color.orange)
                                    .frame(width: 8, height: 8)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(active ? "Receiving live system audio" : "Using smart tempo pulse fallback")
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(AudioReactor.shared.statusText)
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        HStack(spacing: 10) {
                            Button("Request Permission") { _ = CGRequestScreenCaptureAccess() }
                            Button("Open Privacy Settings") {
                                if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                                    NSWorkspace.shared.open(u)
                                }
                            }
                            Button("Retry Capture") { AudioReactor.shared.start() }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Text("Listens strictly to macOS system audio output (never the microphone) to isolate sub-120 Hz bass kicks. Requires Screen & System Audio Recording permission.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(24)
        }
    }
}
