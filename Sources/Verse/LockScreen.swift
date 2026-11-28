import SwiftUI
import AppKit
import Combine

@_silgen_name("notify_register_dispatch")
private func notify_register_dispatch(
    _ name: UnsafePointer<CChar>,
    _ out_token: UnsafeMutablePointer<Int32>,
    _ queue: DispatchQueue,
    _ handler: @escaping @convention(block) (Int32) -> Void
) -> UInt32

@_silgen_name("notify_cancel")
private func notify_cancel(_ token: Int32) -> UInt32

final class LockInteractivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Custom hosting view with FirstClick activation and precision non-blocking hit-testing.
/// On the lock screen, it guarantees that clicks in the bottom password/avatar area pass straight
/// through to macOS loginwindow, while controls (Theme Switcher, Playback) respond instantly on first click.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if let controller = LockScreenController.current, controller.isLocked {
            let blank = NSImage(size: NSSize(width: 1, height: 1))
            let emptyCursor = NSCursor(image: blank, hotSpot: .zero)
            addCursorRect(bounds, cursor: emptyCursor)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let controller = LockScreenController.current, controller.isLocked else {
            return super.hitTest(point)
        }

        // On macOS Lock Screen, the user avatar and password input field are located
        // in the bottom center area. We must NEVER intercept clicks in this region,
        // so password entry, Touch ID, and loginwindow click-to-focus remain 100% responsive.
        let pwZone = NSRect(
            x: bounds.midX - 170,
            y: 0,
            width: 340,
            height: 220
        )
        if pwZone.contains(point) {
            return nil
        }

        if controller.layout == .compact {
            // In compact card mode, only the centered card is interactive
            let cardRect = controller.compactCardRect(in: bounds)
            if cardRect.contains(point) {
                return super.hitTest(point)
            }
            return nil
        }

        // In fullscreen mode:
        // Top-right controls zone (Theme switcher, Edge Glow menu, layout toggle, dismiss)
        let notchH = NotchInfo.hasNotch ? NotchInfo.height : (NSScreen.main?.safeAreaInsets.top ?? 0)
        let topPad = max(notchH + 14, 38)
        let topControlsZone = NSRect(
            x: bounds.width - 540,
            y: bounds.height - (topPad + 80),
            width: 520,
            height: 100
        )
        if topControlsZone.contains(point) {
            return super.hitTest(point)
        }

        // Background area: return nil so clicking anywhere else passes through
        // to wake the screen or interact with loginwindow
        return nil
    }
}

/// Dynamic SkyLight space manager matching Needle:
/// Adopts lock screen overlay panels into a dedicated high-priority WindowServer space (absolute level 0x190)
/// so they remain fully interactive, responsive to mouse clicks, and visible over the macOS lock screen.
final class SkyLightManager {
    static let shared = SkyLightManager()

    private var connection: Int32 = 0
    private var space: Int32 = 0
    private var addWindowsFn: (@convention(c) (Int32, Int32, CFArray, Int32) -> Int32)?
    private(set) var isAvailable: Bool = false

    private init() {
        guard let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight", RTLD_NOW) else {
            return
        }

        typealias GetConn = @convention(c) () -> Int32
        typealias CreateSpace = @convention(c) (Int32, Int32, Int32) -> Int32
        typealias SetLevel = @convention(c) (Int32, Int32, Int32) -> Int32
        typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Int32
        typealias AddWindows = @convention(c) (Int32, Int32, CFArray, Int32) -> Int32

        guard let fnConn = dlsym(handle, "SLSMainConnectionID"),
              let fnCreate = dlsym(handle, "SLSSpaceCreate"),
              let fnSetLevel = dlsym(handle, "SLSSpaceSetAbsoluteLevel"),
              let fnShow = dlsym(handle, "SLSShowSpaces"),
              let fnAdd = dlsym(handle, "SLSSpaceAddWindowsAndRemoveFromSpaces") else {
            return
        }

        let getConn = unsafeBitCast(fnConn, to: GetConn.self)
        let createSpace = unsafeBitCast(fnCreate, to: CreateSpace.self)
        let setLevel = unsafeBitCast(fnSetLevel, to: SetLevel.self)
        let showSpaces = unsafeBitCast(fnShow, to: ShowSpaces.self)
        self.addWindowsFn = unsafeBitCast(fnAdd, to: AddWindows.self)

        let cid = getConn()
        self.connection = cid
        let sp = createSpace(cid, 1, 0)
        self.space = sp
        _ = setLevel(cid, sp, 0x190) // 400 - above lock screen desktop space
        _ = showSpaces(cid, [sp] as CFArray)
        self.isAvailable = true
    }

    func adopt(_ window: NSWindow) {
        guard isAvailable, let add = addWindowsFn else { return }
        let winNum = Int32(window.windowNumber)
        guard winNum > 0 else { return }
        _ = add(connection, space, [winNum] as CFArray, 7)
    }
}

/// Lock Screen integration:
/// Displays a live, animated, interactive fullscreen or compact lyrics experience
/// directly on the macOS lock screen matching the COTODAMA Lyric Speaker aesthetics.
@MainActor
final class LockScreenController: ObservableObject {
    static let shared = LockScreenController()
    static weak var current: LockScreenController?

    @Published var isLocked: Bool = false
    @Published var isPreviewing: Bool = false
    @Published var layout: LockLayout = .fullscreen
    @Published var theme: LockTheme = .stars
    @Published var edgeLightEnabled: Bool = true
    @Published var edgeLightStyle: LockEdgeStyle = .rim
    @Published var edgeLightColor: LockEdgeColor = .artwork
    @Published var edgeLightIntensity: Double = 0.85
    @Published var backgroundMode: LockScreenBackgroundMode = .artwork

    enum LockEdgeStyle: String, CaseIterable, Identifiable {
        case rim = "rim"         // Circulating needle radiant wave
        case border = "border"   // Perimeter atmospheric aura
        case aurora = "aurora"   // Aurora borealis rising glow
        case ripple = "ripple"   // Concentric bass ripple rings
        case spectrum = "spectrum" // Music spectrum bars
        case corners = "corners" // Ambient corner blooms

        var id: String { rawValue }
        var title: String {
            switch self {
            case .rim: return "Needle Wave"
            case .border: return "Atmospheric Bloom"
            case .aurora: return "Aurora Borealis"
            case .ripple: return "Bass Ripple"
            case .spectrum: return "Spectrum Pulse"
            case .corners: return "Corner Blooms"
            }
        }
        var icon: String {
            switch self {
            case .rim: return "circle.dashed"
            case .border: return "square"
            case .aurora: return "waveform.path"
            case .ripple: return "circle.circle"
            case .spectrum: return "chart.bar.fill"
            case .corners: return "sparkles"
            }
        }
    }

    enum LockEdgeColor: String, CaseIterable, Identifiable {
        case artwork = "artwork" // Dominant colors from album art
        case amber = "amber"     // Warm candlelight / gold
        case white = "white"     // Pure moonlight white
        case neon = "neon"       // Cyan & magenta cyberpunk
        case rainbow = "rainbow" // Prismatic rainbow

        var id: String { rawValue }
        var title: String {
            switch self {
            case .artwork: return "Album Artwork"
            case .amber: return "Warm Gold"
            case .white: return "Pure Moonlight"
            case .neon: return "Cyberpunk Neon"
            case .rainbow: return "Prismatic Spectrum"
            }
        }
        var icon: String {
            switch self {
            case .artwork: return "paintpalette"
            case .amber: return "sun.max.fill"
            case .white: return "moon.fill"
            case .neon: return "bolt.fill"
            case .rainbow: return "rainbow"
            }
        }
    }

    // Backwards compatibility with previous mode enum
    var mode: LockDisplayMode {
        get {
            switch theme {
            case .turntable: return .record
            case .artwork: return .artwork
            default: return .lyrics
            }
        }
        set {
            switch newValue {
            case .record: theme = .turntable
            case .artwork: theme = .artwork
            case .lyrics: theme = .stars
            }
        }
    }

    private var lockPanel: NSPanel?
    private var bag = Set<AnyCancellable>()
    private var heartbeatTimer: Timer?
    private var lockReorderTimer: Timer?
    private var notifyTokens: [Int32] = []

    enum LockScreenBackgroundMode: String, CaseIterable, Identifiable {
        case artwork = "artwork"         // High-contrast monochrome album artwork with cinematic light sweep
        case transparent = "transparent" // Native Lock Screen integration (clock, avatar, wallpaper visible together!)
        case dark = "dark"               // OLED blackout

        var id: String { rawValue }
        var title: String {
            switch self {
            case .artwork: return "Album Artwork (Cinematic)"
            case .transparent: return "Seamless (Desktop Wallpaper)"
            case .dark: return "Deep Black"
            }
        }

        var icon: String {
            switch self {
            case .artwork: return "photo.artframe"
            case .transparent: return "macwindow"
            case .dark: return "moon.fill"
            }
        }
    }

    enum LockLayout: String, CaseIterable, Identifiable {
        case fullscreen = "fullscreen"
        case compact = "compact"

        var id: String { rawValue }
        var title: String {
            switch self {
            case .fullscreen: return "Full Screen"
            case .compact: return "Compact Card"
            }
        }

        var icon: String {
            switch self {
            case .fullscreen: return "arrow.up.left.and.arrow.down.right"
            case .compact: return "rectangle.center.inset.filled"
            }
        }
    }

    enum LockTheme: String, CaseIterable, Identifiable {
        case stars = "stars"
        case cotodamaFlow = "cotodamaFlow"
        case cotodamaBeat = "cotodamaBeat"
        case cotodamaVisualizer = "cotodamaVisualizer"
        case cotodamaCanvas = "cotodamaCanvas"
        case turntable = "turntable"
        case artwork = "artwork"

        var id: String { rawValue }

        var title: String {
            switch self {
            case .stars: return "Stars (Constellation)"
            case .cotodamaFlow: return "Cotodama Flow"
            case .cotodamaBeat: return "Cotodama Kinetic"
            case .cotodamaVisualizer: return "Geometric Radar"
            case .cotodamaCanvas: return "Kinetic Canvas"
            case .turntable: return "Vinyl Turntable"
            case .artwork: return "Album Artwork"
            }
        }

        var icon: String {
            switch self {
            case .stars: return "sparkles"
            case .cotodamaFlow: return "wind"
            case .cotodamaBeat: return "bolt.fill"
            case .cotodamaVisualizer: return "scope"
            case .cotodamaCanvas: return "square.grid.2x2"
            case .turntable: return "record.circle"
            case .artwork: return "photo"
            }
        }
    }

    enum LockDisplayMode: String, CaseIterable {
        case record = "turntable"
        case artwork = "artwork"
        case lyrics = "lyrics"

        var title: String {
            switch self {
            case .record: return "Vinyl"
            case .artwork: return "Artwork"
            case .lyrics: return "Lyrics"
            }
        }

        var icon: String {
            switch self {
            case .record: return "record.circle"
            case .artwork: return "photo"
            case .lyrics: return "quote.bubble"
            }
        }
    }

    static var isSystemLocked: Bool {
        guard let dict = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        if let b = dict["CGSSessionScreenIsLocked"] as? Bool {
            return b
        }
        if let num = dict["CGSSessionScreenIsLocked"] as? NSNumber {
            return num.boolValue
        }
        if let num = dict["CGSSessionScreenIsLocked"] as? Int {
            return num != 0
        }
        return false
    }

    init() {
        Self.current = self
        let savedLayout = UserDefaults.standard.string(forKey: "lockScreenLayout") ?? "fullscreen"
        self.layout = LockLayout(rawValue: savedLayout) ?? .fullscreen

        let savedTheme = UserDefaults.standard.string(forKey: "lockScreenTheme") ?? "stars"
        self.theme = LockTheme(rawValue: savedTheme) ?? .stars

        self.edgeLightEnabled = UserDefaults.standard.object(forKey: "lockScreenEdgeLight") as? Bool ?? true
        let savedStyle = UserDefaults.standard.string(forKey: "lockScreenEdgeStyle") ?? "border"
        self.edgeLightStyle = LockEdgeStyle(rawValue: savedStyle) ?? .border
        let savedColor = UserDefaults.standard.string(forKey: "lockScreenEdgeColor") ?? "artwork"
        self.edgeLightColor = LockEdgeColor(rawValue: savedColor) ?? .artwork
        let savedIntensity = UserDefaults.standard.object(forKey: "lockScreenEdgeIntensity") as? Double ?? 0.85
        self.edgeLightIntensity = savedIntensity

        let savedBg = UserDefaults.standard.string(forKey: "lockScreenBackground") ?? "artwork"
        self.backgroundMode = LockScreenBackgroundMode(rawValue: savedBg) ?? .artwork

        self.isLocked = Self.isSystemLocked

        setupSystemObservers()

        // React to playback changes
        NowPlaying.shared.$track
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updatePanelVisibility()
            }
            .store(in: &bag)

        NowPlaying.shared.$isPlaying
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updatePanelVisibility()
            }
            .store(in: &bag)

        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.updatePanelVisibility()
            }
            .store(in: &bag)

        if isLocked {
            updatePanelVisibility()
            startLockReorderTimer()
        }
    }

    private func setupSystemObservers() {
        var t1: Int32 = 0
        if notify_register_dispatch("com.apple.screenIsLocked", &t1, .main, { [weak self] _ in
            self?.handleScreenLocked()
        }) == 0 { notifyTokens.append(t1) }

        var t2: Int32 = 0
        if notify_register_dispatch("com.apple.screenIsUnlocked", &t2, .main, { [weak self] _ in
            self?.handleScreenUnlocked()
        }) == 0 { notifyTokens.append(t2) }

        var t3: Int32 = 0
        if notify_register_dispatch("com.apple.loginwindow.sessionLocked", &t3, .main, { [weak self] _ in
            self?.handleScreenLocked()
        }) == 0 { notifyTokens.append(t3) }

        var t4: Int32 = 0
        if notify_register_dispatch("com.apple.loginwindow.sessionUnlocked", &t4, .main, { [weak self] _ in
            self?.handleScreenUnlocked()
        }) == 0 { notifyTokens.append(t4) }

        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(self, selector: #selector(handleScreenLockedNotification(_:)),
                        name: NSNotification.Name("com.apple.screenIsLocked"), object: nil,
                        suspensionBehavior: .deliverImmediately)
        dnc.addObserver(self, selector: #selector(handleScreenUnlockedNotification(_:)),
                        name: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil,
                        suspensionBehavior: .deliverImmediately)
        dnc.addObserver(self, selector: #selector(handleScreenLockedNotification(_:)),
                        name: NSNotification.Name("com.apple.screensaver.didstart"), object: nil,
                        suspensionBehavior: .deliverImmediately)
        dnc.addObserver(self, selector: #selector(handleScreenUnlockedNotification(_:)),
                        name: NSNotification.Name("com.apple.screensaver.didstop"), object: nil,
                        suspensionBehavior: .deliverImmediately)

        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(handleWorkspaceSessionResignActive(_:)),
                        name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        wnc.addObserver(self, selector: #selector(handleWorkspaceSessionBecomeActive(_:)),
                        name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)

        setupHeartbeat()
    }

    private func setupHeartbeat() {
        heartbeatTimer?.invalidate()
        let t = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                // Only use heartbeat to catch missed lock events; NEVER prematurely unlock!
                let systemLocked = Self.isSystemLocked
                if systemLocked && !self.isLocked {
                    self.handleScreenLocked()
                }
            }
        }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        heartbeatTimer = t
    }

    @objc func handleWorkspaceSessionResignActive(_ notification: Notification? = nil) {
        handleScreenLocked()
    }

    @objc func handleWorkspaceSessionBecomeActive(_ notification: Notification? = nil) {
        handleScreenUnlocked()
    }

    @objc func handleScreenLockedNotification(_ notification: Notification? = nil) {
        handleScreenLocked()
    }

    @objc func handleScreenUnlockedNotification(_ notification: Notification? = nil) {
        handleScreenUnlocked()
    }

    func handleScreenLocked() {
        guard !isLocked else { return }
        isLocked = true
        AudioReactor.shared.start()
        NSCursor.hide()
        updatePanelVisibility()
        startLockReorderTimer()
    }

    func handleScreenUnlocked() {
        guard isLocked else { return }
        isLocked = false
        NSCursor.unhide()
        stopLockReorderTimer()
        if !isPreviewing {
            lockPanel?.orderOut(nil)
        }
    }

    private func startLockReorderTimer() {
        stopLockReorderTimer()
        for delay in [0.05, 0.15, 0.35, 0.7, 1.2, 2.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self, self.isLocked else { return }
                self.updatePanelVisibility()
                self.lockPanel?.orderFrontRegardless()
            }
        }
    }

    private func stopLockReorderTimer() {
        lockReorderTimer?.invalidate()
        lockReorderTimer = nil
    }

    func lockScreenImmediately() {
        handleScreenLocked()

        if let handle = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY) {
            defer { dlclose(handle) }
            typealias LockFunc = @convention(c) () -> Int32
            if let sym = dlsym(handle, "SACLockScreenImmediate") {
                let fn = unsafeBitCast(sym, to: LockFunc.self)
                _ = fn()
                return
            }
        }
        let script = "tell application \"System Events\" to keystroke \"q\" using {command down, control down}"
        NSAppleScript(source: script)?.executeAndReturnError(nil)
    }

    func restoreOriginalWallpaper() {
        // Wallpaper is not modified, user's dynamic Aerials remain intact
    }

    func togglePreview() {
        isPreviewing.toggle()
        updatePanelVisibility()
    }

    // MARK: - Interactive Overlay Panel (FirstClick Enabled)

    private var primaryScreen: NSScreen? {
        NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main ?? NSScreen.screens.first
    }

    func compactCardRect(in bounds: NSRect) -> NSRect {
        let w: CGFloat = 380
        let h: CGFloat = 470
        let centerYFromBottom = bounds.height * (1.0 - 0.46)
        let y = max(80, centerYFromBottom - h / 2)
        return NSRect(x: bounds.midX - w / 2, y: y, width: w, height: h)
    }

    func updatePanelVisibility() {
        let enabled = UserDefaults.standard.object(forKey: "lockScreenEnabled") as? Bool ?? true
        let shouldShow = enabled && (isLocked || isPreviewing)

        guard shouldShow else {
            lockPanel?.orderOut(nil)
            return
        }

        guard let screen = primaryScreen else { return }

        let targetLevel = isLocked
            ? NSWindow.Level(rawValue: 1000)
            : .floating

        if lockPanel == nil {
            let p = LockInteractivePanel(
                contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.canBecomeVisibleWithoutLogin = true
            p.level = targetLevel
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            p.sharingType = .none
            p.hidesOnDeactivate = false
            p.canHide = false
            p.becomesKeyOnlyIfNeeded = true
            p.isMovable = isPreviewing
            p.isMovableByWindowBackground = isPreviewing
            p.isReleasedWhenClosed = false
            p.isExcludedFromWindowsMenu = true
            p.ignoresMouseEvents = false

            let host = FirstClickHostingView(rootView: LockScreenRootView())
            p.contentView = host
            lockPanel = p
        } else {
            lockPanel?.canBecomeVisibleWithoutLogin = true
            lockPanel?.level = targetLevel
            lockPanel?.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            lockPanel?.isMovable = isPreviewing
            lockPanel?.isMovableByWindowBackground = isPreviewing
        }

        let sf = screen.frame
        lockPanel?.setFrame(sf, display: true)
        lockPanel?.orderFrontRegardless()
    }

    func cycleTheme() {
        let all = LockTheme.allCases
        if let idx = all.firstIndex(of: theme) {
            let next = all[(idx + 1) % all.count]
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                theme = next
            }
            UserDefaults.standard.set(next.rawValue, forKey: "lockScreenTheme")
        }
    }

    func toggleEdgeLight() {
        edgeLightEnabled.toggle()
        UserDefaults.standard.set(edgeLightEnabled, forKey: "lockScreenEdgeLight")
    }

    func setEdgeLightStyle(_ s: LockEdgeStyle) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            edgeLightStyle = s
        }
        UserDefaults.standard.set(s.rawValue, forKey: "lockScreenEdgeStyle")
    }

    func setEdgeLightColor(_ c: LockEdgeColor) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            edgeLightColor = c
        }
        UserDefaults.standard.set(c.rawValue, forKey: "lockScreenEdgeColor")
    }

    func setEdgeLightIntensity(_ i: Double) {
        edgeLightIntensity = i
        UserDefaults.standard.set(i, forKey: "lockScreenEdgeIntensity")
    }

    func cycleBackgroundMode() {
        let all = LockScreenBackgroundMode.allCases
        if let idx = all.firstIndex(of: backgroundMode) {
            let next = all[(idx + 1) % all.count]
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                backgroundMode = next
            }
            UserDefaults.standard.set(next.rawValue, forKey: "lockScreenBackground")
        }
    }
}

// MARK: - Root Lock Screen View

struct LockScreenRootView: View {
    @ObservedObject var lock = LockScreenController.shared

    var body: some View {
        ZStack {
            if lock.layout == .fullscreen {
                LockScreenFullScreenView()
                    .transition(.opacity)
            } else {
                LockScreenCompactCardContainer()
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: lock.layout)
    }
}

// MARK: - Lock Screen Audio-Reactive Deep Edge Light (Smooth & Multi-Style)

struct LockScreenEdgeLightView: View {
    let tint: Color
    var t: Double = Date().timeIntervalSinceReferenceDate
    var smp: BeatSample = BeatSample(ages: [], level: 0.35, low: 0.35, mid: 0.35, high: 0.35)
    var animated: Bool = true
    @ObservedObject var lock = LockScreenController.shared

    var glowColors: [Color] {
        switch lock.edgeLightColor {
        case .artwork:
            let c = NowPlaying.shared.colors
            return c.isEmpty ? [tint, tint.opacity(0.7), .white] : c
        case .amber:
            return [Color(red: 1.0, green: 0.84, blue: 0.45), Color(red: 1.0, green: 0.65, blue: 0.30), Color.white]
        case .white:
            return [Color.white, Color(white: 0.88), Color.white]
        case .neon:
            return [Color.cyan, Color.pink, Color.blue, Color.purple]
        case .rainbow:
            return [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .pink]
        }
    }

    static func sampleBeat(_ date: Date) -> BeatSample {
        let t = date.timeIntervalSinceReferenceDate
        let snap = AudioReactor.shared.snapshot()
        if snap.active {
            let ages = snap.beatTimes.map { t - $0 }.filter { $0 >= 0 && $0 < 2 }.sorted()
            return BeatSample(ages: ages, level: snap.level, low: snap.low, mid: snap.mid, high: snap.high)
        } else {
            let period = 60.0 / 100.0
            let ph = t.truncatingRemainder(dividingBy: period)
            let k = exp(-ph * 5.0)
            let l = 0.35 + 0.45 * k
            return BeatSample(ages: [ph], level: l, low: k, mid: 0.4 + 0.3 * sin(t * 2.1), high: 0.35 + 0.3 * sin(t * 3.1))
        }
    }

    var body: some View {
        GeometryReader { geo in
            let sz = geo.size
            let baseColor = glowColors.first ?? tint
            let power = lock.edgeLightIntensity * (0.65 + 0.35 * Double(smp.level))
            let reach = CGFloat(60.0 + 40.0 * Double(smp.low) * lock.edgeLightIntensity)

            ZStack {
                // 1. Ultra-smooth 4-edge atmospheric diffusion matching video (edge_left.jpg)
                // Top edge diffusion
                LinearGradient(
                    stops: [
                        .init(color: baseColor.opacity(min(0.85, 0.65 * power)), location: 0.0),
                        .init(color: baseColor.opacity(0.25 * power), location: 0.38),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: reach * 1.5)
                .position(x: sz.width / 2, y: (reach * 1.5) / 2)

                // Bottom edge diffusion
                LinearGradient(
                    stops: [
                        .init(color: baseColor.opacity(min(0.85, 0.65 * power)), location: 0.0),
                        .init(color: baseColor.opacity(0.25 * power), location: 0.38),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )
                .frame(height: reach * 1.5)
                .position(x: sz.width / 2, y: sz.height - (reach * 1.5) / 2)

                // Left edge diffusion
                LinearGradient(
                    stops: [
                        .init(color: baseColor.opacity(min(0.85, 0.65 * power)), location: 0.0),
                        .init(color: baseColor.opacity(0.25 * power), location: 0.38),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: reach * 1.5)
                .position(x: (reach * 1.5) / 2, y: sz.height / 2)

                // Right edge diffusion
                LinearGradient(
                    stops: [
                        .init(color: baseColor.opacity(min(0.85, 0.65 * power)), location: 0.0),
                        .init(color: baseColor.opacity(0.25 * power), location: 0.38),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .trailing,
                    endPoint: .leading
                )
                .frame(width: reach * 1.5)
                .position(x: sz.width - (reach * 1.5) / 2, y: sz.height / 2)

                // Corner soft blooms
                RadialGradient(
                    colors: [baseColor.opacity(0.55 * power), .clear],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: reach * 2.2
                )
                RadialGradient(
                    colors: [baseColor.opacity(0.55 * power), .clear],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: reach * 2.2
                )
                RadialGradient(
                    colors: [baseColor.opacity(0.55 * power), .clear],
                    center: .bottomLeading,
                    startRadius: 0,
                    endRadius: reach * 2.2
                )
                RadialGradient(
                    colors: [baseColor.opacity(0.55 * power), .clear],
                    center: .bottomTrailing,
                    startRadius: 0,
                    endRadius: reach * 2.2
                )

                // 2. Multi-style canvas overlay if user chooses another style (aurora, ripple, spectrum, etc.)
                if lock.edgeLightStyle != .border {
                    Canvas { c, _ in
                        GlowRenderer.draw(
                            &c,
                            size: sz,
                            style: lock.edgeLightStyle.rawValue,
                            cols: glowColors,
                            smp: smp,
                            t: t,
                            intensity: lock.edgeLightIntensity,
                            width: 6.0
                        )
                    }
                }
            }
            .blendMode(.plusLighter)
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

// MARK: - Full-Screen Immersive Lyrics Canvas (Matching Video)

struct LockScreenFullScreenView: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let pos = np.position(at: ctx.date) + lyrics.totalOffset
            let smp = LockScreenEdgeLightView.sampleBeat(ctx.date)
            let style = LStyle(
                font: "rounded",
                scale: 1.0,
                align: .center,
                upper: false,
                accent: tint,
                colors: np.colors.isEmpty ? [tint, .blue, .purple] : np.colors
            )

            let notchH = NotchInfo.hasNotch ? NotchInfo.height : (NSScreen.main?.safeAreaInsets.top ?? 0)
            let topPad = max(notchH + 14, 38)

            ZStack {
                // 1. Seamless Background Layer (Integrated high-contrast monochrome album artwork)
                switch lock.backgroundMode {
                case .artwork:
                    LockScreenBackgroundView(artwork: np.artwork, tint: tint, t: t)
                case .transparent:
                    Color.clear
                case .dark:
                    Color.black
                }

                // 2. Video-Matching Perimeter Luminous Edge Light
                if lock.edgeLightEnabled {
                    LockScreenEdgeLightView(tint: tint, t: t, smp: smp, animated: np.isPlaying)
                }

                // 3. Cinematic framing border matching the video (edge_left.jpg)
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.38),
                                Color.white.opacity(0.18),
                                Color.white.opacity(0.32)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.2
                    )
                    .padding(24)
                    .allowsHitTesting(false)

                // 4. Top Header with Tracked Album Name (Safely placed BELOW the camera notch)
                VStack {
                    VStack(spacing: 3) {
                        Text(np.track?.album.uppercased() ?? "NOW PLAYING")
                            .font(.system(size: 11, weight: .bold, design: .serif))
                            .tracking(6)
                            .foregroundStyle(Color.white.opacity(0.72))
                        if let artist = np.track?.artist, !artist.isEmpty {
                            Text(artist.uppercased())
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .tracking(3)
                                .foregroundStyle(Color.white.opacity(0.42))
                        }
                    }
                    .shadow(color: .black.opacity(0.7), radius: 6)
                    .padding(.top, topPad)

                    Spacer()
                }

                // 5. Center Dynamic Lyric Theme Content
                Group {
                    if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                        let idx = lineIndex(lines, pos)
                        switch lock.theme {
                        case .stars:
                            StarLyricsConstellationView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style,
                                t: t
                            )
                        case .cotodamaFlow:
                            let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                            let prev = (idx > 0 && idx <= lines.count) ? lines[idx - 1].text : ""
                            let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""
                            let nextTime = (idx + 1 < lines.count) ? lines[idx + 1].time : (idx >= 0 ? lines[idx].time + 4.0 : pos + 4.0)
                            let curTime = (idx >= 0 && idx < lines.count) ? lines[idx].time : pos
                            let dur = max(1.0, nextTime - curTime)
                            let p = min(1.0, max(0.0, (pos - curTime) / dur))
                            CotodamaFlowView(
                                cur: cur,
                                prev: prev,
                                next: next,
                                index: idx,
                                progress: p,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                            .padding(.horizontal, 40)
                        case .cotodamaBeat:
                            let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                            let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""
                            let nextTime = (idx + 1 < lines.count) ? lines[idx + 1].time : (idx >= 0 ? lines[idx].time + 4.0 : pos + 4.0)
                            let curTime = (idx >= 0 && idx < lines.count) ? lines[idx].time : pos
                            let dur = max(1.0, nextTime - curTime)
                            let p = min(1.0, max(0.0, (pos - curTime) / dur))
                            CotodamaBeatView(
                                cur: cur,
                                next: next,
                                index: idx,
                                progress: p,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                            .padding(.horizontal, 40)
                        case .cotodamaVisualizer:
                            CotodamaVisualizerThemeView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                            .padding(.horizontal, 40)
                        case .cotodamaCanvas:
                            let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                            let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""
                            let nextTime = (idx + 1 < lines.count) ? lines[idx + 1].time : (idx >= 0 ? lines[idx].time + 4.0 : pos + 4.0)
                            let curTime = (idx >= 0 && idx < lines.count) ? lines[idx].time : pos
                            let dur = max(1.0, nextTime - curTime)
                            let p = min(1.0, max(0.0, (pos - curTime) / dur))
                            CotodamaCanvasView(
                                cur: cur,
                                next: next,
                                index: idx,
                                progress: p,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                            .padding(.horizontal, 40)
                        case .turntable:
                            VStack {
                                Spacer()
                                LockScreenCompactTurntableDeck()
                                    .frame(width: 320, height: 280)
                                Spacer()
                            }
                        case .artwork:
                            VStack {
                                Spacer()
                                CoverView(art: np.artwork, size: 280, radius: 28)
                                    .shadow(color: tint.opacity(0.5), radius: 28, y: 12)
                                    .shadow(color: .black.opacity(0.6), radius: 18, y: 8)
                                Spacer()
                            }
                        }
                    } else {
                        // Instrumental or awaiting lyrics: show Constellation waiting chart or Visualizer
                        switch lock.theme {
                        case .turntable:
                            VStack {
                                Spacer()
                                LockScreenCompactTurntableDeck()
                                    .frame(width: 320, height: 280)
                                Spacer()
                            }
                        case .artwork:
                            VStack {
                                Spacer()
                                CoverView(art: np.artwork, size: 280, radius: 28)
                                    .shadow(color: tint.opacity(0.5), radius: 28, y: 12)
                                Spacer()
                            }
                        default:
                            StarLyricsConstellationView(
                                lines: [],
                                index: -1,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style,
                                t: t
                            )
                        }
                    }
                }

                // 6. Top-Right Floating Controls (Theme Selector, Edge Glow & Layout Toggle)
                VStack {
                    HStack {
                        Spacer()
                        LockScreenControlsBar()
                            .padding(.top, topPad - 4)
                            .padding(.trailing, 40)
                    }
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - The "Star Theme" (Constellation Network Graph) matching Video

struct StarLyricsConstellationView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var t: Double = Date().timeIntervalSinceReferenceDate

    struct ConstellationWordNode: Identifiable {
        let id: Int
        let text: String
        let pt: CGPoint
        let isCurrent: Bool
        let isPast: Bool
        let hasDiamondStar: Bool
    }

    private static func deterministicSeed(_ line: Int, _ word: Int, _ text: String) -> Int {
        var h = (line * 997) ^ (word * 101)
        for b in text.utf8 {
            h = (h &* 31) &+ Int(b)
        }
        return abs(h)
    }

    var body: some View {
        let curTime = pos

        GeometryReader { geo in
            let sz = geo.size
            if sz.width > 50 && sz.height > 50 {
                let hasLyrics = !lines.isEmpty && index >= 0 && index < lines.count
                let curLine = hasLyrics ? lines[index] : nil
                let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : ((curLine?.time ?? curTime) + 4.0)
                let duration = max(1.2, nextTime - (curLine?.time ?? curTime))
                let elapsed = max(0, curTime - (curLine?.time ?? curTime))
                let lineProgress = min(1.0, max(0.0, elapsed / (duration * 0.94)))

                let rawWords = curLine?.text.split(separator: " ").map(String.init) ?? []
                let curWords = rawWords.isEmpty ? [] : rawWords
                let totalWords = curWords.count
                let wordProgress = totalWords > 0 ? lineProgress * Double(totalWords) : 0
                let activeWordIdx = totalWords > 0 ? min(totalWords - 1, max(0, Int(wordProgress))) : 0
                let activeWord = (totalWords > 0 && activeWordIdx < curWords.count) ? curWords[activeWordIdx] : ""

                let nodes = buildNodes(lines: lines, index: index, curWords: curWords, activeWordIdx: activeWordIdx, in: sz)
                let activeNode = nodes.first(where: { $0.isCurrent })
                let activeWordKey = index * 1000 + activeWordIdx

                ZStack {
                    // Ambient celestial micro-stars (subtle background depth)
                    Canvas { c, canvasSize in
                        for i in 1..<28 {
                            let seedX = Double((i * 4919) % 940 + 30) / 1000.0
                            let seedY = Double((i * 84729) % 940 + 30) / 1000.0
                            let spd = 0.8 + 1.0 * Double((i * 37) % 50) / 50.0
                            let tw = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * spd + Double(i)))
                            let r: CGFloat = (i % 6 == 0) ? 1.4 : 0.9
                            c.fill(
                                Path(ellipseIn: CGRect(x: seedX * canvasSize.width - r, y: seedY * canvasSize.height - r, width: r * 2, height: r * 2)),
                                with: .color(Color.white.opacity(tw * 0.35))
                            )
                        }
                    }

                    // Constellation Canvas: lines, chords, and word node markers
                    Canvas { c, canvasSize in
                        drawConstellationLines(c: c, nodes: nodes, activeWordIdx: activeWordIdx, accent: accent, size: canvasSize, t: t)
                        drawNodeVertices(c: c, nodes: nodes, accent: accent, size: canvasSize, t: t)
                        drawSurroundingWords(c: c, nodes: nodes, accent: accent, size: canvasSize)
                    }

                    // Active Hero Typography: bold glowing lowercase text positioned beside reticle
                    if let activeNode = activeNode, !activeWord.isEmpty {
                        let isLeft = activeNode.pt.x < sz.width * 0.5
                        let fSize = heroFontSize(word: activeWord, in: sz)
                        let reticleR: CGFloat = 22
                        let spacing: CGFloat = 16

                        Text(activeWord.lowercased())
                            .font(.system(size: fSize, weight: .black, design: .default))
                            .foregroundStyle(Color.white)
                            .shadow(color: Color.white.opacity(0.88), radius: 12)
                            .shadow(color: accent.opacity(0.45), radius: 26)
                            .shadow(color: Color.black.opacity(0.7), radius: 8, y: 3)
                            .frame(maxWidth: sz.width * 0.44, alignment: isLeft ? .leading : .trailing)
                            .position(
                                x: isLeft
                                    ? min(sz.width * 0.76, activeNode.pt.x + reticleR + spacing + (sz.width * 0.22))
                                    : max(sz.width * 0.24, activeNode.pt.x - reticleR - spacing - (sz.width * 0.22)),
                                y: activeNode.pt.y
                            )
                            .animation(.spring(response: 0.45, dampingFraction: 0.78), value: activeWordKey)
                            .id(activeWordKey)
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }

                    // Traveling Celestial Star Reticle (Target Ring)
                    if let activeNode = activeNode {
                        CrosshairReticleView(accent: accent, t: t)
                            .position(activeNode.pt)
                            .animation(.spring(response: 0.45, dampingFraction: 0.78), value: activeWordKey)
                    }

                    // If waiting for lyrics or instrumental intro, show subtle ambient indicator
                    if nodes.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.45))
                            Text(NowPlaying.shared.track?.title ?? "Playing...")
                                .font(.system(size: 16, weight: .semibold, design: .default))
                                .foregroundStyle(Color.white.opacity(0.60))
                        }
                        .shadow(color: .black.opacity(0.6), radius: 6)
                    }
                }
            }
        }
    }

    private func heroFontSize(word: String, in sz: CGSize) -> CGFloat {
        if word.count > 10 {
            return min(48, sz.height * 0.078)
        } else if word.count > 6 {
            return min(56, sz.height * 0.092)
        } else {
            return min(64, sz.height * 0.105)
        }
    }

    private func buildNodes(lines: [LyricLine], index: Int, curWords: [String], activeWordIdx: Int, in sz: CGSize) -> [ConstellationWordNode] {
        var result: [ConstellationWordNode] = []
        guard !lines.isEmpty && index >= 0 && index < lines.count else {
            return result
        }

        // Previous line nodes (up to 4 words)
        if index > 0 && index - 1 < lines.count {
            let prevWords = lines[index - 1].text.split(separator: " ").map(String.init)
            let takeCount = min(4, prevWords.count)
            let startIdx = max(0, prevWords.count - takeCount)
            if takeCount > 0 && startIdx < prevWords.count {
                for k in startIdx..<prevWords.count {
                    let w = prevWords[k]
                    let pt = nodePosition(absoluteLine: index - 1, wordIdx: k - startIdx, totalWords: takeCount, word: w, in: sz)
                    let seed = Self.deterministicSeed(index - 1, k, w)
                    result.append(ConstellationWordNode(
                        id: (index - 1) * 1000 + k,
                        text: w,
                        pt: pt,
                        isCurrent: false,
                        isPast: true,
                        hasDiamondStar: (seed % 4 == 0)
                    ))
                }
            }
        }

        // Current line nodes (all words)
        for (k, w) in curWords.enumerated() {
            let pt = nodePosition(absoluteLine: index, wordIdx: k, totalWords: curWords.count, word: w, in: sz)
            let seed = Self.deterministicSeed(index, k, w)
            result.append(ConstellationWordNode(
                id: index * 1000 + k,
                text: w,
                pt: pt,
                isCurrent: (k == activeWordIdx),
                isPast: (k < activeWordIdx),
                hasDiamondStar: (seed % 4 == 0)
            ))
        }

        // Next line nodes (up to 4 words)
        if index + 1 < lines.count {
            let nextWords = lines[index + 1].text.split(separator: " ").map(String.init)
            let takeCount = min(4, nextWords.count)
            if takeCount > 0 {
                for k in 0..<takeCount {
                    let w = nextWords[k]
                    let pt = nodePosition(absoluteLine: index + 1, wordIdx: k, totalWords: takeCount, word: w, in: sz)
                    let seed = Self.deterministicSeed(index + 1, k, w)
                    result.append(ConstellationWordNode(
                        id: (index + 1) * 1000 + k,
                        text: w,
                        pt: pt,
                        isCurrent: false,
                        isPast: false,
                        hasDiamondStar: (seed % 5 == 0)
                    ))
                }
            }
        }

        return result
    }

    private func nodePosition(absoluteLine: Int, wordIdx: Int, totalWords: Int, word: String, in sz: CGSize) -> CGPoint {
        let seed = Self.deterministicSeed(absoluteLine, wordIdx, word)
        let u = Double(wordIdx) / Double(max(1, totalWords - 1))
        let jx = Double((seed % 1000)) / 1000.0
        let jy = Double(((seed / 1000) % 1000)) / 1000.0

        let minX = sz.width * 0.16
        let maxX = sz.width * 0.84
        let baseX = minX + (maxX - minX) * (CGFloat(u) * 0.76 + CGFloat(jx) * 0.24)

        // Distribute in vertical band away from notch and bottom login area
        let lineTier = absoluteLine % 3
        let baseY: CGFloat
        switch lineTier {
        case 0:
            let wave = sin(u * .pi * 2.0) * 0.05
            baseY = sz.height * (0.42 + CGFloat(wave) + 0.10 * CGFloat(jy))
        case 1:
            baseY = sz.height * (0.32 + 0.09 * CGFloat(jy))
        default:
            baseY = sz.height * (0.54 + 0.09 * CGFloat(jy))
        }

        return CGPoint(x: baseX, y: baseY)
    }

    private func drawConstellationLines(c: GraphicsContext, nodes: [ConstellationWordNode], activeWordIdx: Int, accent: Color, size: CGSize, t: Double) {
        guard nodes.count > 1 else { return }

        // 1. Sequential paths between adjacent nodes
        for i in 0..<(nodes.count - 1) {
            let p0 = nodes[i].pt
            let p1 = nodes[i + 1].pt

            var path = Path()
            path.move(to: p0)
            path.addLine(to: p1)

            let isLeadingToCurrent = nodes[i + 1].isCurrent || nodes[i].isCurrent
            if isLeadingToCurrent {
                // Brighter glowing active energy path leading to active word
                c.stroke(path, with: .color(accent.opacity(0.60)), lineWidth: 3.0)
                c.stroke(path, with: .linearGradient(
                    Gradient(colors: [accent.opacity(0.85), Color.white.opacity(0.98)]),
                    startPoint: p0,
                    endPoint: p1
                ), lineWidth: 1.8)
            } else {
                c.stroke(path, with: .color(Color.white.opacity(0.38)), lineWidth: 1.2)
            }
        }

        // 2. Subtle local triangulation (ONLY for natural close neighbors, NEVER cutting diagonally across the screen)
        if nodes.count >= 3 {
            for i in 0..<(nodes.count - 2) {
                let p0 = nodes[i].pt
                let p2 = nodes[i + 2].pt
                let dx = p2.x - p0.x
                let dy = p2.y - p0.y
                let dist = sqrt(dx * dx + dy * dy)
                if dist < 170 && abs(dy) < 110 {
                    var chord = Path()
                    chord.move(to: p0)
                    chord.addLine(to: p2)
                    c.stroke(chord, with: .color(Color.white.opacity(0.16)), lineWidth: 0.8)
                }
            }
        }
    }

    private func drawNodeVertices(c: GraphicsContext, nodes: [ConstellationWordNode], accent: Color, size: CGSize, t: Double) {
        for node in nodes {
            // Active word node is rendered exclusively by CrosshairReticleView
            if node.isCurrent { continue }

            let pt = node.pt

            // Small circular vertex dot
            c.fill(Path(ellipseIn: CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)),
                   with: .color(Color.white.opacity(0.90)))

            // 4-point diamond star sparkle on select nodes
            if node.hasDiamondStar {
                let flareLen: CGFloat = 13 + 3 * CGFloat(sin(t * 2.2 + Double(node.id % 50)))
                let flareW: CGFloat = 1.8

                var hStar = Path()
                hStar.move(to: CGPoint(x: pt.x - flareLen, y: pt.y))
                hStar.addLine(to: CGPoint(x: pt.x, y: pt.y - flareW))
                hStar.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y))
                hStar.addLine(to: CGPoint(x: pt.x, y: pt.y + flareW))
                hStar.closeSubpath()
                c.fill(hStar, with: .color(Color.white.opacity(0.88)))

                var vStar = Path()
                vStar.move(to: CGPoint(x: pt.x, y: pt.y - flareLen))
                vStar.addLine(to: CGPoint(x: pt.x - flareW, y: pt.y))
                vStar.addLine(to: CGPoint(x: pt.x, y: pt.y + flareLen))
                vStar.addLine(to: CGPoint(x: pt.x + flareW, y: pt.y))
                vStar.closeSubpath()
                c.fill(vStar, with: .color(Color.white.opacity(0.88)))
            }
        }
    }

    private func drawSurroundingWords(c: GraphicsContext, nodes: [ConstellationWordNode], accent: Color, size: CGSize) {
        for node in nodes {
            // Active word is drawn in hero typography in SwiftUI ZStack
            if node.isCurrent { continue }

            let text = Text(node.text.lowercased())
                .font(.system(size: 14, weight: .semibold, design: .default))
                .foregroundColor(Color.white.opacity(node.isPast ? 0.70 : 0.46))

            let at = CGPoint(x: node.pt.x, y: node.pt.y + 11)
            c.drawLayer { l in
                l.addFilter(.shadow(color: Color.black.opacity(0.7), radius: 4))
                l.draw(text, at: at, anchor: .top)
            }
        }
    }
}

// MARK: - Traveling Celestial Star Reticle (Matching Video)

struct CrosshairReticleView: View {
    let accent: Color
    var t: Double = Date().timeIntervalSinceReferenceDate

    var body: some View {
        let pulse = 1.0 + 0.12 * sin(t * 3.2)

        ZStack {
            // Soft radiant glow halo
            Circle()
                .stroke(Color.white.opacity(0.38), lineWidth: 4.0)
                .frame(width: 44, height: 44)
                .blur(radius: 3.5)

            // Clean celestial circular ring (NO crosshair tick marks)
            Circle()
                .stroke(Color.white.opacity(0.95), lineWidth: 1.4)
                .frame(width: 44, height: 44)

            // Center 4-point diamond celestial star flare matching the video (✦)
            Path { p in
                let len: CGFloat = 11.5 * CGFloat(pulse)
                let w: CGFloat = 2.2
                // Horizontal star flare
                p.move(to: CGPoint(x: -len, y: 0))
                p.addLine(to: CGPoint(x: 0, y: -w))
                p.addLine(to: CGPoint(x: len, y: 0))
                p.addLine(to: CGPoint(x: 0, y: w))
                p.closeSubpath()

                // Vertical star flare
                p.move(to: CGPoint(x: 0, y: -len))
                p.addLine(to: CGPoint(x: -w, y: 0))
                p.addLine(to: CGPoint(x: 0, y: len))
                p.addLine(to: CGPoint(x: w, y: 0))
                p.closeSubpath()
            }
            .fill(Color.white)
            .shadow(color: Color.white.opacity(0.95), radius: 6)

            // Subtle center pinpoint star core
            Circle()
                .fill(Color.white)
                .frame(width: 3.2, height: 3.2)
                .shadow(color: Color.white, radius: 4)
        }
    }
}

// MARK: - Fullscreen Integrated Album Artwork Background (Matching Video)

struct LockScreenBackgroundView: View {
    var artwork: NSImage?
    var tint: Color
    var t: Double = Date().timeIntervalSinceReferenceDate

    var body: some View {
        let sweepProgress = sin(t * 0.28) * 0.5 + 0.5 // Slow organic sweep across 11 seconds

        GeometryReader { geo in
            let sz = geo.size
            ZStack {
                Color.black

                // 1. High-contrast desaturated monochrome album artwork matching video
                if let art = artwork {
                    Image(nsImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: sz.width, height: sz.height)
                        .grayscale(1.0)
                        .contrast(1.30)
                        .brightness(-0.08)
                        .blur(radius: 0.8)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [
                            Color(white: 0.12),
                            Color(white: 0.05),
                            Color.black
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }

                // 2. Brilliant Cinematic Diagonal Light Beam cutting across the artwork matching video
                Canvas { c, canvasSize in
                    let sweepOffset = CGFloat(sweepProgress - 0.5) * (canvasSize.width * 0.12)
                    let p0 = CGPoint(x: canvasSize.width * 0.88 + sweepOffset, y: canvasSize.height * 0.10)
                    let p1 = CGPoint(x: canvasSize.width * 0.12 + sweepOffset, y: canvasSize.height * 0.90)

                    var beam = Path()
                    beam.move(to: p0)
                    beam.addLine(to: p1)

                    // 1. Soft atmospheric volumetric diffusion bloom
                    c.stroke(
                        beam,
                        with: .color(Color.white.opacity(0.14 + 0.05 * sin(t * 1.2))),
                        lineWidth: 64
                    )

                    // 2. Mid prismatic sheen aura
                    c.stroke(
                        beam,
                        with: .linearGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.70),
                                Color(red: 0.85, green: 0.95, blue: 1.0).opacity(0.60),
                                tint.opacity(0.35)
                            ]),
                            startPoint: p0,
                            endPoint: p1
                        ),
                        lineWidth: 18
                    )

                    // 3. Focused brilliant laser core beam
                    c.stroke(
                        beam,
                        with: .color(Color.white.opacity(0.96)),
                        lineWidth: 5.5
                    )
                    c.stroke(
                        beam,
                        with: .color(Color.white),
                        lineWidth: 2.0
                    )
                }
                .blendMode(.plusLighter)

                // 3. Ethereal ambient illumination glow centered in upper quadrant
                RadialGradient(
                    colors: [
                        Color.white.opacity(0.20 + 0.06 * sin(t * 0.5)),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.72, y: 0.18),
                    startRadius: 30,
                    endRadius: sz.width * 0.60
                )
                .blendMode(.plusLighter)

                // 4. Subtle chromatic / warm prism wash
                LinearGradient(
                    colors: [
                        tint.opacity(0.10),
                        Color.clear,
                        tint.opacity(0.05)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .blendMode(.colorDodge)

                // 5. Dark Radial Vignette
                RadialGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(0.40),
                        Color.black.opacity(0.85)
                    ],
                    center: .center,
                    startRadius: sz.width * 0.30,
                    endRadius: max(sz.width, sz.height) * 0.72
                )

                // 6. Deep bottom scrim protecting macOS loginwindow (password, avatar, Touch ID)
                VStack {
                    Spacer()
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color.black.opacity(0.40), location: 0.35),
                            .init(color: Color.black.opacity(0.88), location: 0.70),
                            .init(color: Color.black, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: sz.height * 0.38)
                }

                // 7. Subtle top scrim for notch and lockscreen clock legibility
                VStack {
                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(0.65), location: 0.0),
                            .init(color: Color.black.opacity(0.25), location: 0.60),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 140)
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Floating Controls Bar (Theme Selector & Layout Toggle)

struct LockScreenControlsBar: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 8) {
            if lock.isPreviewing {
                HStack(spacing: 6) {
                    Circle().fill(Color.green).frame(width: 6, height: 6)
                    Text("Desktop Preview")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
            }

            // Theme selector menu capsule
            Menu {
                Section("Background Style") {
                    ForEach(LockScreenController.LockScreenBackgroundMode.allCases) { bg in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                lock.backgroundMode = bg
                            }
                            UserDefaults.standard.set(bg.rawValue, forKey: "lockScreenBackground")
                        } label: {
                            Label(bg.title, systemImage: bg.icon)
                        }
                    }
                }

                Section("Lock Screen Themes") {
                    ForEach(LockScreenController.LockTheme.allCases) { th in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                lock.theme = th
                            }
                            UserDefaults.standard.set(th.rawValue, forKey: "lockScreenTheme")
                        } label: {
                            Label(th.title, systemImage: th.icon)
                        }
                    }
                }

                Section("Layout") {
                    ForEach(LockScreenController.LockLayout.allCases) { lay in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                lock.layout = lay
                            }
                            UserDefaults.standard.set(lay.rawValue, forKey: "lockScreenLayout")
                            lock.updatePanelVisibility()
                        } label: {
                            Label(lay.title, systemImage: lay.icon)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: lock.theme.icon)
                        .font(.system(size: 11, weight: .bold))
                    Text(lock.theme.title)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            // Edge Glow Menu: Full control right from Lock Screen (Turn off / Change style, palette, intensity)
            Menu {
                Toggle("Edge Glow Enabled", isOn: Binding(
                    get: { lock.edgeLightEnabled },
                    set: { _ in lock.toggleEdgeLight() }
                ))

                Divider()

                Section("Glow Style") {
                    ForEach(LockScreenController.LockEdgeStyle.allCases) { style in
                        Button {
                            lock.setEdgeLightStyle(style)
                        } label: {
                            HStack {
                                Label(style.title, systemImage: style.icon)
                                if lock.edgeLightStyle == style {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }

                Section("Color Palette") {
                    ForEach(LockScreenController.LockEdgeColor.allCases) { color in
                        Button {
                            lock.setEdgeLightColor(color)
                        } label: {
                            HStack {
                                Label(color.title, systemImage: color.icon)
                                if lock.edgeLightColor == color {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }

                Section("Intensity Presets") {
                    Button("Subtle (50%)") { lock.setEdgeLightIntensity(0.50) }
                    Button("Balanced (85%)") { lock.setEdgeLightIntensity(0.85) }
                    Button("Ultra Radiant (100%)") { lock.setEdgeLightIntensity(1.00) }
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: lock.edgeLightEnabled ? "sun.max.fill" : "sun.max")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(lock.edgeLightEnabled ? Color.yellow : Color.white.opacity(0.6))
                    Text(lock.edgeLightEnabled ? lock.edgeLightStyle.title : "Glow Off")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help("Edge Glow Options (Toggle / Change Style, Palette, and Intensity)")

            // Quick Layout toggle button (Fullscreen <-> Compact)
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    lock.layout = (lock.layout == .fullscreen) ? .compact : .fullscreen
                }
                UserDefaults.standard.set(lock.layout.rawValue, forKey: "lockScreenLayout")
                lock.updatePanelVisibility()
            } label: {
                Image(systemName: lock.layout == .fullscreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(.plain)

            // If previewing, allow dismissing preview
            if lock.isPreviewing {
                Button {
                    lock.togglePreview()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 28, height: 28)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.2), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
        .opacity(lock.isPreviewing || isHovered ? 1.0 : 0.0)
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: isHovered)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Discreet Playback Controls Bar

struct LockScreenPlaybackControls: View {
    @ObservedObject var np = NowPlaying.shared
    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        HStack(spacing: 20) {
            // Track Info
            VStack(alignment: .leading, spacing: 2) {
                Text(np.track?.title ?? "Nothing Playing")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(np.track?.artist ?? "Open Spotify or Music")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }
            .frame(maxWidth: 160, alignment: .leading)

            Divider()
                .frame(height: 20)
                .background(Color.white.opacity(0.2))

            // Playback buttons
            HStack(spacing: 14) {
                Button {
                    np.command("previous track")
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    np.command("playpause")
                } label: {
                    Image(systemName: np.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(tint.opacity(0.85), in: Circle())
                        .shadow(color: tint.opacity(0.5), radius: 6)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)

                Button {
                    np.command("next track")
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 12, y: 6)
    }
}

// MARK: - Compact Card Container (Positioned Centered Under Clock)

struct LockScreenCompactCardContainer: View {
    @ObservedObject var lock = LockScreenController.shared

    var body: some View {
        GeometryReader { geo in
            let rect = lock.compactCardRect(in: NSRect(origin: .zero, size: geo.size))

            ZStack {
                LockScreenCompactCardView()
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: geo.size.height - rect.midY)
            }
        }
    }
}

struct LockScreenCompactCardView: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        VStack(spacing: 12) {
            // Top Bar
            HStack {
                if lock.isPreviewing {
                    HStack(spacing: 6) {
                        Circle().fill(Color.green).frame(width: 6, height: 6)
                        Text("Desktop Preview")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                }

                Spacer()

                // Expand to Fullscreen button
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        lock.layout = .fullscreen
                    }
                    UserDefaults.standard.set(lock.layout.rawValue, forKey: "lockScreenLayout")
                    lock.updatePanelVisibility()
                } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                }
                .buttonStyle(.plain)

                // Theme quick cycle
                Button {
                    lock.cycleTheme()
                } label: {
                    Image(systemName: lock.theme.icon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(tint.opacity(0.75), in: Circle())
                }
                .buttonStyle(.plain)

                if lock.isPreviewing {
                    Button {
                        lock.togglePreview()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 4)
                }
            }
            .frame(width: 320)

            // Center Interactive Content
            Group {
                switch lock.theme {
                case .turntable:
                    Button {
                        lock.cycleTheme()
                    } label: {
                        LockScreenCompactTurntableDeck()
                            .frame(width: 280, height: 240)
                    }
                    .buttonStyle(.plain)
                case .artwork:
                    Button {
                        lock.cycleTheme()
                    } label: {
                        CoverView(art: np.artwork, size: 220, radius: 24)
                            .shadow(color: tint.opacity(0.4), radius: 20)
                            .frame(width: 280, height: 240)
                    }
                    .buttonStyle(.plain)
                default:
                    // Lyrics themes in compact card
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(Color.black.opacity(0.48))
                            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))

                        if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                            let pos = np.position() + lyrics.totalOffset
                            let idx = lineIndex(lines, pos)
                            let style = LStyle(font: "rounded", scale: 0.82, align: .center, upper: false, accent: tint, colors: np.colors.isEmpty ? [tint, .blue] : np.colors)
                            StarLyricsConstellationView(lines: lines, index: idx, pos: pos, accent: tint, animated: np.isPlaying, s: style)
                                .clipped()
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: lock.theme.icon)
                                    .font(.system(size: 24))
                                    .foregroundStyle(tint)
                                Text(np.track?.title ?? "No Song Playing")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .frame(width: 320, height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
            }

            // Track details
            VStack(spacing: 3) {
                Text(np.track?.title ?? "Nothing Playing")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(np.track?.artist ?? "Open Spotify or Apple Music")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
            .shadow(color: .black.opacity(0.7), radius: 6)

            // Playback controls
            HStack(spacing: 24) {
                Button {
                    np.command("previous track")
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button {
                    np.command("playpause")
                } label: {
                    Image(systemName: np.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(tint.opacity(0.85), in: Circle())
                        .shadow(color: tint.opacity(0.5), radius: 8)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)

                Button {
                    np.command("next track")
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
        }
        .padding(20)
    }
}

struct LockScreenCompactTurntableDeck: View {
    @ObservedObject var np = NowPlaying.shared

    var body: some View {
        ZStack {
            // Frosted glass turntable deck
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.black.opacity(0.55))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.28), Color.white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            // Spinning Vinyl Record
            RecordView(size: 215)
                .shadow(color: .black.opacity(0.45), radius: 14, y: 7)

            // Tactile Modern Tonearm Assembly
            ZStack {
                // Tonearm pivot base
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(white: 0.90), Color(white: 0.55), Color(white: 0.35)],
                            center: .center,
                            startRadius: 0,
                            endRadius: 12
                        )
                    )
                    .frame(width: 24, height: 24)
                    .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 0.8))
                    .shadow(color: .black.opacity(0.4), radius: 4)

                // Arm wand
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.95), Color(white: 0.72), Color(white: 0.85)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 4.5, height: 110)
                    .offset(y: 52)

                // Headshell cartridge over record groove
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(white: 0.25))
                    .frame(width: 8, height: 16)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color.white.opacity(0.3), lineWidth: 0.5))
                    .offset(y: 112)
            }
            .rotationEffect(.degrees(np.isPlaying ? 23 : 6), anchor: .top)
            .offset(x: 88, y: -90)
            .animation(.spring(response: 0.7, dampingFraction: 0.75), value: np.isPlaying)
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
    }
}
