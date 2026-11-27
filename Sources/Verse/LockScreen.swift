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
        // Top-right controls zone (Theme switcher, layout toggle, dismiss)
        let topControlsZone = NSRect(
            x: bounds.width - 380,
            y: bounds.height - 130,
            width: 360,
            height: 110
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
                let systemLocked = Self.isSystemLocked
                if systemLocked && !self.isLocked {
                    self.handleScreenLocked()
                } else if !systemLocked && self.isLocked {
                    self.handleScreenUnlocked()
                }
            }
        }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        heartbeatTimer = t
    }

    @objc func handleWorkspaceSessionResignActive(_ notification: Notification? = nil) {
        handleScreenLocked()
    }

    @objc func handleWorkspaceSessionBecomeActive(_ notification: Notification? = nil) {
        if !Self.isSystemLocked {
            handleScreenUnlocked()
        }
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
        updatePanelVisibility()
        startLockReorderTimer()
    }

    func handleScreenUnlocked() {
        guard isLocked else { return }
        isLocked = false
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
                if let p = self.lockPanel {
                    SkyLightManager.shared.adopt(p)
                }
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
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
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
            lockPanel?.isMovable = isPreviewing
            lockPanel?.isMovableByWindowBackground = isPreviewing
        }

        let sf = screen.frame
        lockPanel?.setFrame(sf, display: true)
        lockPanel?.orderFrontRegardless()
        if isLocked, let panel = lockPanel {
            SkyLightManager.shared.adopt(panel)
        }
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

// MARK: - Full-Screen Immersive Lyrics Canvas (Matching Video)

struct LockScreenFullScreenView: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !np.isPlaying)) { ctx in
            let pos = np.position(at: ctx.date) + lyrics.totalOffset
            let style = LStyle(
                font: "rounded",
                scale: 1.0,
                align: .center,
                upper: false,
                accent: tint,
                colors: np.colors.isEmpty ? [tint, .blue, .purple] : np.colors
            )

            ZStack {
                // 1. Full-Screen Cinematic Desaturated Artwork Background
                LockScreenBackgroundView(artwork: np.artwork, tint: tint)

                // 2. Diagonal Prismatic Sweeping Light Ray (CD/prism laser reflection)
                DiagonalPrismRayView(animated: np.isPlaying)

                // 3. Astrolabe Celestial Framing Border
                CelestialAstrolabeFrame()

                // 4. Top Header with Tracked Album Name (Centered under notch)
                VStack {
                    VStack(spacing: 4) {
                        Text(np.track?.album.uppercased() ?? "NOW PLAYING")
                            .font(.system(size: 13, weight: .bold, design: .serif))
                            .tracking(6)
                            .foregroundStyle(Color.white.opacity(0.72))
                        if let artist = np.track?.artist, !artist.isEmpty {
                            Text(artist.uppercased())
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .tracking(3)
                                .foregroundStyle(Color.white.opacity(0.42))
                        }
                    }
                    .shadow(color: .black.opacity(0.7), radius: 8)
                    .padding(.top, 42)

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
                                s: style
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
                                s: style
                            )
                        }
                    }
                }

                // 6. Top-Right Floating Controls (Theme Selector & Layout Toggle)
                VStack {
                    HStack {
                        Spacer()
                        LockScreenControlsBar()
                            .padding(.top, 40)
                            .padding(.trailing, 46)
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

    struct ConstellationWordNode: Identifiable {
        let id: Int
        let text: String
        let pt: CGPoint
        let isCurrent: Bool
        let isPast: Bool
        let hasDiamondStar: Bool
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let curTime = animated ? (NowPlaying.shared.position(at: ctx.date) + LyricsStore.shared.totalOffset) : pos
            let t = ctx.date.timeIntervalSinceReferenceDate

            GeometryReader { geo in
                let sz = geo.size
                if sz.width > 50 && sz.height > 50 {
                    // 1. Calculate active line & word positions
                    let curLine = (index >= 0 && index < lines.count) ? lines[index] : nil
                    let nextTime = (index + 1 < lines.count) ? lines[index + 1].time : ((curLine?.time ?? curTime) + 4.0)
                    let duration = max(1.2, nextTime - (curLine?.time ?? curTime))
                    let elapsed = max(0, curTime - (curLine?.time ?? curTime))
                    let lineProgress = min(1.0, max(0.0, elapsed / (duration * 0.94)))

                    let rawWords = curLine?.text.split(separator: " ").map(String.init) ?? []
                    let curWords = rawWords.isEmpty ? ["♪"] : rawWords
                    let totalWords = curWords.count
                    let wordProgress = lineProgress * Double(totalWords)
                    let activeWordIdx = min(totalWords - 1, max(0, Int(wordProgress)))
                    let activeWord = curWords[activeWordIdx]

                    // Gather constellation nodes:
                    // Previous line (up to 4 words), Current line (all words), Next line (up to 4 words)
                    let nodes = buildNodes(lines: lines, index: index, curWords: curWords, activeWordIdx: activeWordIdx, in: sz)
                    let activeNode = nodes.first(where: { $0.isCurrent }) ?? nodes.first

                    ZStack {
                        // Canvas for constellation lines, chords, star sparkles, and node markers
                        Canvas { c, canvasSize in
                            // Draw connecting lines between nodes
                            drawConstellationLines(c: c, nodes: nodes, activeWordIdx: activeWordIdx, accent: accent, size: canvasSize, t: t)

                            // Draw node vertices and diamond star sparkles
                            drawNodeVertices(c: c, nodes: nodes, accent: accent, size: canvasSize, t: t)

                            // Draw non-active words at their node coordinates
                            drawSurroundingWords(c: c, nodes: nodes, accent: accent, size: canvasSize)
                        }

                        // Active Hero Typography:
                        // Rendered in massive bold glowing white text anchored to the active node position
                        if let activeNode = activeNode {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(activeWord.lowercased())
                                    .font(.system(size: heroFontSize(word: activeWord, in: sz), weight: .black, design: .default))
                                    .foregroundStyle(Color.white)
                                    .shadow(color: Color.white.opacity(0.92), radius: 14)
                                    .shadow(color: accent.opacity(0.65), radius: 30)
                            }
                            .position(heroWordPosition(nodePt: activeNode.pt, in: sz))
                            .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeWordIdx)
                            .transition(.scale(scale: 0.88).combined(with: .opacity))
                        }

                        // Traveling Crosshair Reticle (Target Ring)
                        if let activeNode = activeNode {
                            CrosshairReticleView(accent: accent)
                                .position(activeNode.pt)
                                .animation(.spring(response: 0.45, dampingFraction: 0.78), value: activeWordIdx)
                        }
                    }
                }
            }
        }
    }

    private func heroFontSize(word: String, in sz: CGSize) -> CGFloat {
        if word.count > 10 {
            return min(52, sz.height * 0.082)
        } else if word.count > 6 {
            return min(60, sz.height * 0.096)
        } else {
            return min(68, sz.height * 0.11)
        }
    }

    private func heroWordPosition(nodePt: CGPoint, in sz: CGSize) -> CGPoint {
        let posX = min(sz.width * 0.76, max(sz.width * 0.24, nodePt.x))
        let posY = min(sz.height * 0.66, nodePt.y + 36)
        return CGPoint(x: posX, y: posY)
    }

    private func buildNodes(lines: [LyricLine], index: Int, curWords: [String], activeWordIdx: Int, in sz: CGSize) -> [ConstellationWordNode] {
        var result: [ConstellationWordNode] = []

        // Previous line nodes (up to 4 words)
        if index > 0 && index - 1 < lines.count {
            let prevWords = lines[index - 1].text.split(separator: " ").map(String.init)
            let takeCount = min(4, prevWords.count)
            let startIdx = max(0, prevWords.count - takeCount)
            if takeCount > 0 && startIdx < prevWords.count {
                for k in startIdx..<prevWords.count {
                    let w = prevWords[k]
                    let pt = nodePosition(lineOffset: -1, wordIdx: k - startIdx, totalWords: takeCount, word: w, in: sz)
                    let seed = abs((-1 * 1000 + k).hashValue ^ w.hashValue)
                    result.append(ConstellationWordNode(
                        id: (index - 1) * 1000 + k,
                        text: w,
                        pt: pt,
                        isCurrent: false,
                        isPast: true,
                        hasDiamondStar: (seed % 5 == 0)
                    ))
                }
            }
        }

        // Current line nodes (all words)
        for (k, w) in curWords.enumerated() {
            let pt = nodePosition(lineOffset: 0, wordIdx: k, totalWords: curWords.count, word: w, in: sz)
            let seed = abs((index * 1000 + k).hashValue ^ w.hashValue)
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
                    let pt = nodePosition(lineOffset: 1, wordIdx: k, totalWords: takeCount, word: w, in: sz)
                    let seed = abs((1 * 1000 + k).hashValue ^ w.hashValue)
                    result.append(ConstellationWordNode(
                        id: (index + 1) * 1000 + k,
                        text: w,
                        pt: pt,
                        isCurrent: false,
                        isPast: false,
                        hasDiamondStar: (seed % 6 == 0)
                    ))
                }
            }
        }

        return result
    }

    private func nodePosition(lineOffset: Int, wordIdx: Int, totalWords: Int, word: String, in sz: CGSize) -> CGPoint {
        let seed = abs((lineOffset * 1000 + wordIdx).hashValue ^ word.hashValue)
        let u = Double(wordIdx) / Double(max(1, totalWords - 1))
        let jx = Double((seed % 1000)) / 1000.0
        let jy = Double(((seed / 1000) % 1000)) / 1000.0

        let minX = sz.width * 0.18
        let maxX = sz.width * 0.82
        let baseX = minX + (maxX - minX) * (CGFloat(u) * 0.74 + CGFloat(jx) * 0.26)

        let baseY: CGFloat
        switch lineOffset {
        case -1:
            baseY = sz.height * (0.33 + 0.13 * CGFloat(jy))
        case 0:
            let wave = sin(u * .pi * 2.0) * 0.08
            baseY = sz.height * (0.44 + CGFloat(wave) + 0.14 * CGFloat(jy))
        default:
            baseY = sz.height * (0.57 + 0.11 * CGFloat(jy))
        }

        return CGPoint(x: baseX, y: baseY)
    }

    private func drawConstellationLines(c: GraphicsContext, nodes: [ConstellationWordNode], activeWordIdx: Int, accent: Color, size: CGSize, t: Double) {
        guard nodes.count > 1 else { return }

        // 1. Sequential paths
        for i in 0..<(nodes.count - 1) {
            let p0 = nodes[i].pt
            let p1 = nodes[i + 1].pt

            var path = Path()
            path.move(to: p0)
            path.addLine(to: p1)

            let isLeadingToCurrent = nodes[i + 1].isCurrent
            if isLeadingToCurrent {
                // Glowing active energy path leading to active word
                c.stroke(path, with: .color(accent.opacity(0.60)), lineWidth: 3.8)
                c.stroke(path, with: .linearGradient(
                    Gradient(colors: [accent.opacity(0.9), Color.white.opacity(0.98)]),
                    startPoint: p0,
                    endPoint: p1
                ), lineWidth: 1.8)
            } else {
                c.stroke(path, with: .color(Color.white.opacity(0.38)), lineWidth: 1.2)
            }
        }

        // 2. Chords and Triangulations for celestial network effect
        if nodes.count >= 3 {
            for i in 0..<(nodes.count - 2) {
                for j in (i + 2)..<nodes.count {
                    let p0 = nodes[i].pt
                    let p1 = nodes[j].pt
                    let dx = p1.x - p0.x
                    let dy = p1.y - p0.y
                    let dist = sqrt(dx * dx + dy * dy)
                    if dist < size.width * 0.38 {
                        var chord = Path()
                        chord.move(to: p0)
                        chord.addLine(to: p1)
                        c.stroke(chord, with: .color(Color.white.opacity(0.22)), lineWidth: 0.9)
                    }
                }
            }
        }
    }

    private func drawNodeVertices(c: GraphicsContext, nodes: [ConstellationWordNode], accent: Color, size: CGSize, t: Double) {
        for node in nodes {
            let pt = node.pt

            // Small circular vertex dot
            c.fill(Path(ellipseIn: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5)),
                   with: .color(Color.white.opacity(0.95)))

            // 4-point diamond star sparkle on select nodes
            if node.hasDiamondStar {
                let flareLen: CGFloat = 15 + 4 * CGFloat(sin(t * 2.2 + Double(node.id % 100)))
                let flareW: CGFloat = 2.0

                var hStar = Path()
                hStar.move(to: CGPoint(x: pt.x - flareLen, y: pt.y))
                hStar.addLine(to: CGPoint(x: pt.x, y: pt.y - flareW))
                hStar.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y))
                hStar.addLine(to: CGPoint(x: pt.x, y: pt.y + flareW))
                hStar.closeSubpath()
                c.fill(hStar, with: .color(Color.white.opacity(0.92)))

                var vStar = Path()
                vStar.move(to: CGPoint(x: pt.x, y: pt.y - flareLen))
                vStar.addLine(to: CGPoint(x: pt.x - flareW, y: pt.y))
                vStar.addLine(to: CGPoint(x: pt.x, y: pt.y + flareLen))
                vStar.addLine(to: CGPoint(x: pt.x + flareW, y: pt.y))
                vStar.closeSubpath()
                c.fill(vStar, with: .color(Color.white.opacity(0.92)))
            }
        }
    }

    private func drawSurroundingWords(c: GraphicsContext, nodes: [ConstellationWordNode], accent: Color, size: CGSize) {
        for node in nodes {
            // Active word is drawn in high-res hero typography in SwiftUI ZStack
            if node.isCurrent { continue }

            let text = Text(node.text.lowercased())
                .font(.system(size: 15, weight: .semibold, design: .default))
                .foregroundColor(Color.white.opacity(node.isPast ? 0.75 : 0.52))

            let at = CGPoint(x: node.pt.x, y: node.pt.y + 12)
            c.drawLayer { l in
                l.addFilter(.shadow(color: Color.black.opacity(0.7), radius: 4))
                l.draw(text, at: at, anchor: .top)
            }
        }
    }
}

// MARK: - Traveling Crosshair Target Reticle

struct CrosshairReticleView: View {
    let accent: Color

    var body: some View {
        ZStack {
            // Glow halo
            Circle()
                .stroke(Color.white.opacity(0.32), lineWidth: 3)
                .frame(width: 44, height: 44)
                .blur(radius: 4)

            // Outer reticle ring
            Circle()
                .stroke(Color.white.opacity(0.88), lineWidth: 1.4)
                .frame(width: 44, height: 44)

            // Crosshair horizontal tick marks
            Path { p in
                p.move(to: CGPoint(x: -28, y: 0))
                p.addLine(to: CGPoint(x: -8, y: 0))
                p.move(to: CGPoint(x: 8, y: 0))
                p.addLine(to: CGPoint(x: 28, y: 0))
            }
            .stroke(Color.white.opacity(0.88), lineWidth: 1.2)

            // Crosshair vertical tick marks
            Path { p in
                p.move(to: CGPoint(x: 0, y: -28))
                p.addLine(to: CGPoint(x: 0, y: -8))
                p.move(to: CGPoint(x: 0, y: 8))
                p.addLine(to: CGPoint(x: 0, y: 28))
            }
            .stroke(Color.white.opacity(0.88), lineWidth: 1.2)

            // Center target dot
            Circle()
                .fill(Color.white)
                .frame(width: 4.5, height: 4.5)
        }
    }
}

// MARK: - Diagonal Sweeping Prismatic Light Ray

struct DiagonalPrismRayView: View {
    var animated: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let sweep = sin(t * 0.35) * 65

            GeometryReader { geo in
                let sz = geo.size
                let len = max(sz.width, sz.height) * 2.4

                ZStack {
                    // 1. Soft atmospheric light leak / diffuse glow
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.clear,
                                    Color.white.opacity(0.10),
                                    Color.clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 110, height: len)
                        .blur(radius: 24)

                    // 2. Chromatic aberration fringes (Cyan on top-left, Magenta on bottom-right)
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.20, green: 0.85, blue: 1.0).opacity(0.0),
                                    Color(red: 0.20, green: 0.85, blue: 1.0).opacity(0.68),
                                    Color.clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 10, height: len)
                        .offset(x: -4)
                        .blur(radius: 2.2)

                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.clear,
                                    Color(red: 1.0, green: 0.20, blue: 0.75).opacity(0.68),
                                    Color(red: 1.0, green: 0.20, blue: 0.75).opacity(0.0)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 10, height: len)
                        .offset(x: 4)
                        .blur(radius: 2.2)

                    // 3. Central bright white laser ray core
                    Rectangle()
                        .fill(Color.white.opacity(0.96))
                        .frame(width: 4.2, height: len)
                        .shadow(color: Color.white.opacity(0.95), radius: 8)
                        .shadow(color: Color(red: 0.20, green: 0.85, blue: 1.0).opacity(0.8), radius: 16)
                }
                .rotationEffect(.degrees(-48))
                .position(x: sz.width * 0.58 + sweep, y: sz.height * 0.44)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Celestial Astrolabe HUD Framing

struct CelestialAstrolabeFrame: View {
    var body: some View {
        GeometryReader { geo in
            let sz = geo.size
            let inset: CGFloat = 32
            let bracketLen: CGFloat = 28

            ZStack {
                // Outer boundary frame
                Path { p in
                    p.addRect(CGRect(x: inset, y: inset, width: sz.width - inset * 2, height: sz.height - inset * 2))
                }
                .stroke(Color.white.opacity(0.12), lineWidth: 1)

                // Corner L-brackets
                Path { p in
                    // Top-Left
                    p.move(to: CGPoint(x: inset, y: inset + bracketLen))
                    p.addLine(to: CGPoint(x: inset, y: inset))
                    p.addLine(to: CGPoint(x: inset + bracketLen, y: inset))

                    // Top-Right
                    p.move(to: CGPoint(x: sz.width - inset - bracketLen, y: inset))
                    p.addLine(to: CGPoint(x: sz.width - inset, y: inset))
                    p.addLine(to: CGPoint(x: sz.width - inset, y: inset + bracketLen))

                    // Bottom-Left
                    p.move(to: CGPoint(x: inset, y: sz.height - inset - bracketLen))
                    p.addLine(to: CGPoint(x: inset, y: sz.height - inset))
                    p.addLine(to: CGPoint(x: inset + bracketLen, y: sz.height - inset))

                    // Bottom-Right
                    p.move(to: CGPoint(x: sz.width - inset - bracketLen, y: sz.height - inset))
                    p.addLine(to: CGPoint(x: sz.width - inset, y: sz.height - inset))
                    p.addLine(to: CGPoint(x: sz.width - inset, y: sz.height - inset - bracketLen))
                }
                .stroke(Color.white.opacity(0.45), lineWidth: 1.5)

                // Midpoint edge tick marks
                Path { p in
                    let midX = sz.width / 2
                    let midY = sz.height / 2
                    let tickLen: CGFloat = 6

                    // Top
                    p.move(to: CGPoint(x: midX, y: inset - tickLen))
                    p.addLine(to: CGPoint(x: midX, y: inset + tickLen))
                    // Bottom
                    p.move(to: CGPoint(x: midX, y: sz.height - inset - tickLen))
                    p.addLine(to: CGPoint(x: midX, y: sz.height - inset + tickLen))
                    // Left
                    p.move(to: CGPoint(x: inset - tickLen, y: midY))
                    p.addLine(to: CGPoint(x: inset + tickLen, y: midY))
                    // Right
                    p.move(to: CGPoint(x: sz.width - inset - tickLen, y: midY))
                    p.addLine(to: CGPoint(x: sz.width - inset + tickLen, y: midY))
                }
                .stroke(Color.white.opacity(0.30), lineWidth: 1)

                // Subtle astronomical coordinates labels at corners
                VStack {
                    HStack {
                        Text("✦ ASTRO-GRAPH 2.2")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.24))
                            .padding(.leading, inset + 8)
                            .padding(.top, inset + 6)
                        Spacer()
                    }
                    Spacer()
                    HStack {
                        Text("DEC +42° 18'")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.24))
                            .padding(.leading, inset + 8)
                            .padding(.bottom, inset + 6)
                        Spacer()
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Fullscreen Background View

struct LockScreenBackgroundView: View {
    var artwork: NSImage?
    var tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black

                if let art = artwork {
                    Image(nsImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .grayscale(1.0)
                        .contrast(1.24)
                        .brightness(-0.16)
                        .blur(radius: 1.5)
                        .clipped()
                } else {
                    LinearGradient(
                        colors: [
                            Color(white: 0.08),
                            Color(white: 0.03),
                            Color.black
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }

                // Dark radial vignette overlay
                RadialGradient(
                    colors: [
                        Color.clear,
                        Color.black.opacity(0.82)
                    ],
                    center: .center,
                    startRadius: 180,
                    endRadius: max(geo.size.width, geo.size.height) * 0.72
                )

                // Subtle dark scrim
                Color.black.opacity(0.32)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Floating Controls Bar (Theme Selector & Layout Toggle)

struct LockScreenControlsBar: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared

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
            Button {
                lock.cycleTheme()
            } label: {
                LockScreenCompactTurntableDeck()
                    .frame(width: 280, height: 250)
            }
            .buttonStyle(.plain)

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
                .fill(Color.black.opacity(0.52))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.25), Color.white.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            // Spinning Vinyl Record
            RecordView(size: 215)
                .shadow(color: .black.opacity(0.4), radius: 12, y: 6)

            // Tactile Tonearm with physical spring mechanics
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.95), Color(white: 0.7)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 5, height: 125)
                .rotationEffect(.degrees(np.isPlaying ? 23 : 5), anchor: .top)
                .offset(x: 100, y: -58)
                .shadow(color: .black.opacity(0.4), radius: 4, x: 2, y: 2)
                .animation(.spring(response: 0.7, dampingFraction: 0.7), value: np.isPlaying)

            // Tonearm pivot base
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(white: 0.85), Color(white: 0.4)],
                        center: .center,
                        startRadius: 0,
                        endRadius: 10
                    )
                )
                .frame(width: 20, height: 20)
                .offset(x: 100, y: -116)
                .shadow(color: .black.opacity(0.3), radius: 3)
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
    }
}
