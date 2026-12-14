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

@_silgen_name("notify_register_check")
private func notify_register_check(
    _ name: UnsafePointer<CChar>,
    _ out_token: UnsafeMutablePointer<Int32>
) -> UInt32

@_silgen_name("notify_get_state")
private func notify_get_state(
    _ token: Int32,
    _ out_state: UnsafeMutablePointer<UInt64>
) -> UInt32

@_silgen_name("notify_cancel")
private func notify_cancel(_ token: Int32) -> UInt32

final class LockInteractivePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override var canBecomeVisibleWithoutLogin: Bool {
        get { true }
        set { super.canBecomeVisibleWithoutLogin = newValue }
    }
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

func lockLog(_ msg: String) {
    let line = "[\(Date())] \(msg)\n"
    if let data = line.data(using: .utf8) {
        if let handle = FileHandle(forWritingAtPath: "/tmp/verse_lock.log") {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            FileManager.default.createFile(atPath: "/tmp/verse_lock.log", contents: data)
        }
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
            lockLog("SkyLightManager: dlopen SkyLight failed")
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
            lockLog("SkyLightManager: dlsym failed")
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
        let resLevel = setLevel(cid, sp, 0x190) // 400 - above lock screen desktop space
        let resShow = showSpaces(cid, [sp] as CFArray)
        self.isAvailable = true
        lockLog("SkyLightManager initialized: cid=\(cid), space=\(sp), setLevel=\(resLevel), showSpaces=\(resShow)")
    }

    func adopt(_ window: NSWindow) {
        guard isAvailable, let add = addWindowsFn else { return }
        let winNum = Int32(window.windowNumber)
        guard winNum > 0 else { return }
        let res = add(connection, space, [winNum] as CFArray, 7)
        lockLog("SkyLightManager: adopted window \(winNum), res=\(res)")
    }
}

/// Lock Screen integration:
/// Displays a live, animated, interactive fullscreen or compact lyrics experience
/// directly on the macOS lock screen matching the COTODAMA Lyric Speaker aesthetics.
@MainActor
final class LockScreenController: ObservableObject {
    static let shared = LockScreenController()
    static weak var current: LockScreenController?
    static var activeInstance: LockScreenController {
        current ?? shared
    }

    @Published var isLocked: Bool = false
    @Published var isPreviewing: Bool = false
    @Published var layout: LockLayout = .fullscreen
    @Published var theme: LockTheme = .stars
    @Published var edgeLightEnabled: Bool = true
    @Published var edgeLightStyle: LockEdgeStyle = .border
    @Published var edgeLightColor: LockEdgeColor = .artwork
    @Published var edgeLightIntensity: Double = 0.85
    @Published var backgroundMode: LockScreenBackgroundMode = .cinematicClock
    @Published var artEffect: ArtEffect = .cinematic

    enum LockEdgeStyle: String, CaseIterable, Identifiable {
        case border = "border"   // Perimeter atmospheric aura
        case rim = "rim"         // Circulating radiant orbital beam
        case aurora = "aurora"   // Aurora borealis rising glow
        case spectrum = "spectrum" // Music spectrum bars
        case corners = "corners" // Ambient corner blooms
        case laser = "laser"     // Dual counter-propagating laser sweep
        case plasma = "plasma"   // Undulating solar plasma eddies
        case stardust = "stardust" // Cosmic embers and starlight drift

        var id: String { rawValue }
        var title: String {
            switch self {
            case .border: return "Atmospheric Bloom"
            case .rim: return "Orbital Beam"
            case .aurora: return "Aurora Borealis"
            case .spectrum: return "Spectrum Pulse"
            case .corners: return "Corner Blooms"
            case .laser: return "Laser Pulse"
            case .plasma: return "Plasma Flow"
            case .stardust: return "Cosmic Embers"
            }
        }
        var icon: String {
            switch self {
            case .border: return "square"
            case .rim: return "circle.dashed"
            case .aurora: return "waveform.path"
            case .spectrum: return "chart.bar.fill"
            case .corners: return "sparkles"
            case .laser: return "bolt.horizontal.fill"
            case .plasma: return "flame.fill"
            case .stardust: return "sun.snow.fill"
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
    private var originalWallpaperURL: URL?
    private let savedWallpaperKey = "verseSavedOriginalWallpaperURL"
    private var isRenderingWallpaper = false
    private var hasAppliedLockWallpaper = false
    private var lastAppliedTrackKey: Int?

    enum LockScreenBackgroundMode: String, CaseIterable, Identifiable {
        case cinematicClock = "cinematicClock" // Merged Lock Screen: Cinematic artwork wallpaper + Native macOS clock & UI
        case artwork = "artwork"               // High-contrast monochrome album artwork backdrop
        case transparent = "transparent"       // Native Lock Screen integration (clock, avatar, wallpaper visible together!)
        case dark = "dark"                     // OLED blackout

        var id: String { rawValue }
        var title: String {
            switch self {
            case .cinematicClock: return "Default Lock Screen + Cinematic Art"
            case .artwork: return "Album Artwork (Backdrop)"
            case .transparent: return "Seamless (Desktop Wallpaper)"
            case .dark: return "Deep Black"
            }
        }

        var icon: String {
            switch self {
            case .cinematicClock: return "macwindow.on.rectangle"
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
        // --- Reel & Full-Screen Signatures ---
        case newspaper = "newspaper"
        case bookHighlight = "bookHighlight"
        case acidPop = "acidPop"
        case watermarkEcho = "watermarkEcho"
        case editorialFlip = "editorialFlip"
        case kineticNeon = "kineticNeon"
        case appleMaps = "appleMaps"
        case imessage = "imessage"
        case audioCorona = "audioCorona"
        case kineticGrid = "kineticGrid"
        case zeroGravity = "zeroGravity"
        case hyperTunnel = "hyperTunnel"
        case stars = "stars"

        // --- Core Verse Themes ---
        case horizon = "horizon"
        case neon = "neon"
        case karaoke = "karaoke"
        case synthwave = "synthwave"
        case matrix = "matrix"
        case terminal = "terminal"
        case minimal = "minimal"
        case aura = "aura"
        case ipod = "ipod"
        case subtle = "subtle"
        case cotodamaFlow = "cotodamaFlow"
        case cotodamaBeat = "cotodamaBeat"
        case cotodamaCanvas = "cotodamaCanvas"
        case turntable = "turntable"
        case artwork = "artwork"

        var id: String { rawValue }

        var title: String {
            switch self {
            case .newspaper: return "Daily Newspaper"
            case .bookHighlight: return "Book Page Highlighter"
            case .acidPop: return "Acid Lime & Cobalt"
            case .watermarkEcho: return "Frost Watermark Echo"
            case .editorialFlip: return "Editorial Polarity Flip"
            case .kineticNeon: return "Kinetic Neon Cascade"
            case .appleMaps: return "Apple Maps Live Activity"
            case .imessage: return "iMessage Chat Bubbles"
            case .audioCorona: return "Audio Corona Orb"
            case .kineticGrid: return "Full-Screen Kinetic Poster"
            case .zeroGravity: return "Zero-Gravity Word Float"
            case .hyperTunnel: return "Hyperdrive 3D Warp Tunnel"
            case .stars: return "Stars (Constellation)"
            case .horizon: return "Celestial Horizon"
            case .neon: return "Neon Studio"
            case .karaoke: return "Karaoke"
            case .synthwave: return "Synthwave"
            case .matrix: return "Matrix"
            case .terminal: return "Terminal"
            case .minimal: return "Minimal"
            case .aura: return "Aura"
            case .ipod: return "Classic Pod"
            case .subtle: return "Subtle Lyrics"
            case .cotodamaFlow: return "Cotodama Flow"
            case .cotodamaBeat: return "Cotodama Kinetic"
            case .cotodamaCanvas: return "Kinetic Canvas"
            case .turntable: return "Vinyl Turntable"
            case .artwork: return "Album Artwork"
            }
        }

        var icon: String {
            switch self {
            case .newspaper: return "newspaper.fill"
            case .bookHighlight: return "highlighter"
            case .acidPop: return "bolt.badge.a.fill"
            case .watermarkEcho: return "text.magnifyingglass"
            case .editorialFlip: return "circle.lefthalf.filled"
            case .kineticNeon: return "bolt.horizontal.fill"
            case .appleMaps: return "map.fill"
            case .imessage: return "message.fill"
            case .audioCorona: return "circle.circle.fill"
            case .kineticGrid: return "square.grid.3x3.fill"
            case .zeroGravity: return "bubbles.and.sparkles.fill"
            case .hyperTunnel: return "speedometer"
            case .stars: return "sparkles"
            case .horizon: return "sun.horizon.fill"
            case .neon: return "lightbulb.fill"
            case .karaoke: return "mic.fill"
            case .synthwave: return "waveform.path"
            case .matrix: return "qrcode"
            case .terminal: return "terminal.fill"
            case .minimal: return "text.alignleft"
            case .aura: return "aqi.medium"
            case .ipod: return "ipod"
            case .subtle: return "text.quote"
            case .cotodamaFlow: return "wind"
            case .cotodamaBeat: return "bolt.fill"
            case .cotodamaCanvas: return "square.grid.2x2"
            case .turntable: return "record.circle"
            case .artwork: return "photo"
            }
        }

        var asLyricTheme: LyricTheme? {
            LyricTheme(rawValue: self.rawValue)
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
        var token: Int32 = 0
        if notify_register_check("com.apple.screenIsLocked", &token) == 0 {
            var state: UInt64 = 0
            _ = notify_get_state(token, &state)
            _ = notify_cancel(token)
            if state != 0 { return true }
        }
        if notify_register_check("com.apple.loginwindow.sessionLocked", &token) == 0 {
            var state: UInt64 = 0
            _ = notify_get_state(token, &state)
            _ = notify_cancel(token)
            if state != 0 { return true }
        }
        if let dict = CGSessionCopyCurrentDictionary() as? [String: Any] {
            if let b = dict["CGSSessionScreenIsLocked"] as? Bool { return b }
            if let num = dict["CGSSessionScreenIsLocked"] as? NSNumber { return num.boolValue }
            if let num = dict["CGSSessionScreenIsLocked"] as? Int { return num != 0 }
        }
        return false
    }

    init() {
        Self.current = self
        let savedLayout = UserDefaults.standard.string(forKey: "lockScreenLayout") ?? "fullscreen"
        self.layout = LockLayout(rawValue: savedLayout) ?? .fullscreen

        let savedTheme = UserDefaults.standard.string(forKey: "lockScreenTheme") ?? "stars"
        self.theme = LockTheme(rawValue: savedTheme) ?? .stars

        self.edgeLightEnabled = true
        UserDefaults.standard.set(true, forKey: "lockScreenEdgeLight")

        let savedStyle = UserDefaults.standard.string(forKey: "lockScreenEdgeStyle") ?? "border"
        self.edgeLightStyle = LockEdgeStyle(rawValue: savedStyle) ?? .border
        let savedColor = UserDefaults.standard.string(forKey: "lockScreenEdgeColor") ?? "artwork"
        self.edgeLightColor = LockEdgeColor(rawValue: savedColor) ?? .artwork
        let savedIntensity = UserDefaults.standard.object(forKey: "lockScreenEdgeIntensity") as? Double ?? 0.85
        self.edgeLightIntensity = savedIntensity

        let savedBg = UserDefaults.standard.string(forKey: "lockScreenBackground") ?? "cinematicClock"
        let chosenBg: LockScreenBackgroundMode = LockScreenBackgroundMode(rawValue: savedBg) ?? .cinematicClock
        self.backgroundMode = chosenBg
        UserDefaults.standard.set(chosenBg.rawValue, forKey: "lockScreenBackground")

        let savedArtEffect = UserDefaults.standard.string(forKey: "artEffect") ?? "cinematic"
        self.artEffect = ArtEffect(rawValue: savedArtEffect) ?? .cinematic
        UserDefaults.standard.set(self.artEffect.rawValue, forKey: "artEffect")

        self.isLocked = Self.isSystemLocked
        if UserDefaults.standard.object(forKey: "lockScreenEnabled") == nil {
            UserDefaults.standard.set(true, forKey: "lockScreenEnabled")
        }
        if UserDefaults.standard.object(forKey: "lockScreenArt") == nil {
            UserDefaults.standard.set(true, forKey: "lockScreenArt")
        }
        restoreOriginalWallpaperIfSaved()
        _ = SkyLightManager.shared
        lockLog("LockScreenController initialized: isLocked=\(self.isLocked)")

        setupSystemObservers()

        // React to playback changes
        NowPlaying.shared.$track
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.syncWallpaperState()
                self.updatePanelVisibility()
                self.objectWillChange.send()
            }
            .store(in: &bag)

        NowPlaying.shared.$artwork
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.syncWallpaperState()
                self.objectWillChange.send()
            }
            .store(in: &bag)

        NowPlaying.shared.$isPlaying
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.syncWallpaperState()
                self.updatePanelVisibility()
                self.objectWillChange.send()
            }
            .store(in: &bag)

        if isLocked {
            syncWallpaperState()
            updatePanelVisibility()
            startLockReorderTimer()
        }
    }

    private func setupSystemObservers() {
        var t1: Int32 = 0
        if notify_register_dispatch("com.apple.screenIsLocked", &t1, .main, { [weak self] _ in
            lockLog("notify_register_dispatch: com.apple.screenIsLocked")
            self?.handleScreenLocked()
        }) == 0 { notifyTokens.append(t1) }

        var t2: Int32 = 0
        if notify_register_dispatch("com.apple.screenIsUnlocked", &t2, .main, { [weak self] _ in
            lockLog("notify_register_dispatch: com.apple.screenIsUnlocked")
            self?.handleScreenUnlocked()
        }) == 0 { notifyTokens.append(t2) }

        var t3: Int32 = 0
        if notify_register_dispatch("com.apple.loginwindow.sessionLocked", &t3, .main, { [weak self] _ in
            lockLog("notify_register_dispatch: com.apple.loginwindow.sessionLocked")
            self?.handleScreenLocked()
        }) == 0 { notifyTokens.append(t3) }

        var t4: Int32 = 0
        if notify_register_dispatch("com.apple.loginwindow.sessionUnlocked", &t4, .main, { [weak self] _ in
            lockLog("notify_register_dispatch: com.apple.loginwindow.sessionUnlocked")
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
        let t = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                if self.isLocked {
                    // Watchdog: while screen is locked, ensure panel remains frontmost and adopted on space 0x190
                    if let panel = self.lockPanel {
                        panel.orderFrontRegardless()
                        SkyLightManager.shared.adopt(panel)
                    }
                }
            }
        }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        heartbeatTimer = t
    }

    @objc func handleWorkspaceSessionResignActive(_ notification: Notification? = nil) {
        lockLog("handleWorkspaceSessionResignActive fired")
        handleScreenLocked()
    }

    @objc func handleWorkspaceSessionBecomeActive(_ notification: Notification? = nil) {
        lockLog("handleWorkspaceSessionBecomeActive fired")
        handleScreenUnlocked()
    }

    @objc func handleScreenLockedNotification(_ notification: Notification? = nil) {
        lockLog("handleScreenLockedNotification fired")
        handleScreenLocked()
    }

    @objc func handleScreenUnlockedNotification(_ notification: Notification? = nil) {
        lockLog("handleScreenUnlockedNotification fired")
        handleScreenUnlocked()
    }

    func handleScreenLocked() {
        lockLog("handleScreenLocked() entered. Current isLocked=\(isLocked)")
        guard !isLocked else { return }
        isLocked = true
        AppDelegate.shared?.hideDesktopPanelsForLock()
        syncWallpaperState()
        AudioReactor.shared.start()
        NSCursor.hide()
        updatePanelVisibility()
        startLockReorderTimer()
    }

    func handleScreenUnlocked() {
        lockLog("handleScreenUnlocked() entered. Current isLocked=\(isLocked)")
        guard isLocked else { return }
        isLocked = false
        restoreOriginalWallpaper()
        NSCursor.unhide()
        stopLockReorderTimer()
        AppDelegate.shared?.restoreDesktopPanelsAfterUnlock()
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

            let host = FirstClickHostingView(rootView: LockScreenRootView(lock: self))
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
        if isLocked, let panel = lockPanel {
            SkyLightManager.shared.adopt(panel)
        }
        lockLog("updatePanelVisibility(): displayed on screen frame \(sf), isLocked=\(isLocked), level=\(targetLevel.rawValue)")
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

    /// Determines whether the lock screen wallpaper should be applied.
    /// MUST satisfy ALL conditions:
    /// 1. Screen is locked (never applied on desktop!)
    /// 2. Lock screen feature is enabled
    /// 3. Background mode is cinematicClock
    /// 4. "Show Album Art on Lock Screen" setting is enabled (defaults to true)
    /// 5. A track is active and high-res album artwork is present
    var canApplyLockWallpaper: Bool {
        guard isLocked else { return false }
        let lockEnabled = UserDefaults.standard.object(forKey: "lockScreenEnabled") as? Bool ?? true
        guard lockEnabled else { return false }
        guard backgroundMode == .cinematicClock || backgroundMode == .artwork else { return false }
        let lockArtOption = UserDefaults.standard.object(forKey: "lockScreenArt") as? Bool ?? true
        guard lockArtOption else { return false }
        guard let t = NowPlaying.shared.track else { return false }
        guard NowPlaying.shared.artwork != nil else { return false }
        guard NowPlaying.shared.artworkTrack == t else { return false }
        return true
    }

    /// Determines whether album art should be displayed on the lock screen overlay in .artwork mode.
    var canShowAlbumArt: Bool {
        let lockEnabled = UserDefaults.standard.object(forKey: "lockScreenEnabled") as? Bool ?? true
        guard lockEnabled else { return false }
        let lockArtOption = UserDefaults.standard.object(forKey: "lockScreenArt") as? Bool ?? true
        guard lockArtOption else { return false }
        if isPreviewing { return true }
        guard let t = NowPlaying.shared.track else { return false }
        guard NowPlaying.shared.artwork != nil else { return false }
        return NowPlaying.shared.artworkTrack == t
    }

    func syncWallpaperState() {
        if canApplyLockWallpaper {
            applyLockScreenWallpaper()
        } else {
            let lockArtOption = UserDefaults.standard.object(forKey: "lockScreenArt") as? Bool ?? true
            let lockEnabled = UserDefaults.standard.object(forKey: "lockScreenEnabled") as? Bool ?? true
            let shouldRestore = !isLocked || !lockEnabled || backgroundMode != .cinematicClock || !lockArtOption || NowPlaying.shared.track == nil || !NowPlaying.shared.isPlaying
            if shouldRestore {
                restoreOriginalWallpaper()
            }
        }
        updatePanelVisibility()
    }

    func cycleBackgroundMode() {
        let all = LockScreenBackgroundMode.allCases
        if let idx = all.firstIndex(of: backgroundMode) {
            let next = all[(idx + 1) % all.count]
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                backgroundMode = next
            }
            UserDefaults.standard.set(next.rawValue, forKey: "lockScreenBackground")
            syncWallpaperState()
        }
    }

    func setBackgroundMode(_ mode: LockScreenBackgroundMode) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            backgroundMode = mode
        }
        UserDefaults.standard.set(mode.rawValue, forKey: "lockScreenBackground")
        syncWallpaperState()
    }

    func setArtEffect(_ e: ArtEffect) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            artEffect = e
        }
        UserDefaults.standard.set(e.rawValue, forKey: "artEffect")
        UserDefaults.standard.set(e.rawValue, forKey: K.artEffect)
        syncWallpaperState()
    }

    // MARK: - Native Lock Screen Wallpaper Integration

    func applyLockScreenWallpaper() {
        guard canApplyLockWallpaper else {
            return
        }
        guard !isRenderingWallpaper else { return }
        guard let screen = primaryScreen else { return }
        guard let t = NowPlaying.shared.track,
              let art = NowPlaying.shared.artwork,
              NowPlaying.shared.artworkTrack == t else { return }

        let currentEffect = artEffect.rawValue
        let artId = ObjectIdentifier(art).hashValue
        let trackKey = abs("\(t.title)_\(t.artist)_\(currentEffect)_\(artId)".hashValue)

        if hasAppliedLockWallpaper && lastAppliedTrackKey == trackKey {
            return
        }

        // Save original wallpaper URL if not already captured
        if originalWallpaperURL == nil {
            if let currentURL = NSWorkspace.shared.desktopImageURL(for: screen) {
                if !currentURL.path.contains("VerseLockWallpapers") && !currentURL.path.contains("LockWallpapers") {
                    originalWallpaperURL = currentURL
                    UserDefaults.standard.set(currentURL.absoluteString, forKey: savedWallpaperKey)
                    lockLog("applyLockScreenWallpaper: captured original wallpaper \(currentURL.path)")
                }
            }
        }

        isRenderingWallpaper = true
        let sf = screen.frame

        let composition = LockScreenCinematicWallpaperView(
            artwork: art,
            size: sf.size,
            colors: NowPlaying.shared.colors,
            effect: currentEffect
        )
        .frame(width: sf.width, height: sf.height)

        let renderer = ImageRenderer(content: composition)
        renderer.proposedSize = .init(sf.size)
        renderer.scale = 2.0 // Render at Retina 2x fidelity

        guard let renderedImage = renderer.nsImage else {
            isRenderingWallpaper = false
            return
        }

        let dir = supportDir().appendingPathComponent("VerseLockWallpapers")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let fileURL = dir.appendingPathComponent("lock_art_\(trackKey).png")

        if let tiff = renderedImage.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let data = rep.representation(using: .png, properties: [:]) {
            do {
                try data.write(to: fileURL)
                if canApplyLockWallpaper {
                    for s in NSScreen.screens {
                        try? NSWorkspace.shared.setDesktopImageURL(fileURL, for: s, options: [:])
                    }
                    hasAppliedLockWallpaper = true
                    lastAppliedTrackKey = trackKey
                    lockLog("applyLockScreenWallpaper: applied wallpaper \(fileURL.path)")
                } else {
                    restoreOriginalWallpaper()
                }
            } catch {
                lockLog("applyLockScreenWallpaper: failed to set wallpaper: \(error)")
            }
        }

        isRenderingWallpaper = false
    }

    func restoreOriginalWallpaper() {
        guard hasAppliedLockWallpaper || originalWallpaperURL != nil || UserDefaults.standard.string(forKey: savedWallpaperKey) != nil else {
            return
        }
        let wasApplied = hasAppliedLockWallpaper
        hasAppliedLockWallpaper = false
        lastAppliedTrackKey = nil

        let targetURL = originalWallpaperURL ?? (UserDefaults.standard.string(forKey: savedWallpaperKey).flatMap { URL(string: $0) })
        let fallbackURL = URL(fileURLWithPath: "/System/Library/CoreServices/DefaultDesktop.heic")
        let restoreURL: URL
        if let target = targetURL,
           !target.path.contains("VerseLockWallpapers"),
           !target.path.contains("LockWallpapers") {
            restoreURL = target
        } else {
            restoreURL = fallbackURL
        }

        for s in NSScreen.screens {
            if let current = NSWorkspace.shared.desktopImageURL(for: s) {
                let isVerseWallpaper = current.path.contains("VerseLockWallpapers") || current.path.contains("LockWallpapers")
                if isVerseWallpaper || wasApplied {
                    do {
                        try NSWorkspace.shared.setDesktopImageURL(restoreURL, for: s, options: [:])
                        lockLog("restoreOriginalWallpaper: restored \(restoreURL.path)")
                    } catch {
                        lockLog("restoreOriginalWallpaper: failed to restore: \(error)")
                    }
                }
            }
        }

        originalWallpaperURL = nil
        if UserDefaults.standard.string(forKey: savedWallpaperKey) != nil {
            UserDefaults.standard.removeObject(forKey: savedWallpaperKey)
        }
    }

    func restoreOriginalWallpaperIfSaved() {
        guard let screen = primaryScreen else { return }
        let current = NSWorkspace.shared.desktopImageURL(for: screen)
        let isVerseWallpaper = current?.path.contains("VerseLockWallpapers") == true || current?.path.contains("LockWallpapers") == true
        let savedURL = UserDefaults.standard.string(forKey: savedWallpaperKey).flatMap { URL(string: $0) }

        if isVerseWallpaper || savedURL != nil {
            let fallbackURL = URL(fileURLWithPath: "/System/Library/CoreServices/DefaultDesktop.heic")
            let restoreURL: URL
            if let saved = savedURL,
               !saved.path.contains("VerseLockWallpapers"),
               !saved.path.contains("LockWallpapers") {
                restoreURL = saved
            } else {
                restoreURL = fallbackURL
            }
            try? NSWorkspace.shared.setDesktopImageURL(restoreURL, for: screen, options: [:])
            UserDefaults.standard.removeObject(forKey: savedWallpaperKey)
            originalWallpaperURL = nil
            lockLog("restoreOriginalWallpaperIfSaved: cleaned up and restored \(restoreURL.path)")
        }
    }
}

// MARK: - Root Lock Screen View

struct LockScreenRootView: View {
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance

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
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance

    var glowColors: [Color] {
        switch lock.edgeLightColor {
        case .artwork:
            let c = NowPlaying.shared.colors
            return c.isEmpty ? [tint, tint.opacity(0.7), tint] : c
        case .amber:
            return [Color(red: 1.0, green: 0.84, blue: 0.45), Color(red: 1.0, green: 0.65, blue: 0.30), Color(red: 1.0, green: 0.92, blue: 0.60)]
        case .white:
            return [Color(white: 0.95), Color(white: 0.85), Color(white: 0.90)]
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
            return BeatSample(ages: ages, level: snap.level, low: snap.low, mid: snap.mid, high: snap.high, transient: snap.transient)
        } else {
            let songPos = NowPlaying.shared.position(at: date)
            let period = 60.0 / 120.0
            let ph = songPos.truncatingRemainder(dividingBy: period)
            let kick = exp(-ph * 8.0)
            let offbeat = exp(-abs(ph - period * 0.5) * 11.0) * 0.4
            let lowE = min(1.0, kick * 0.95 + offbeat * 0.4)
            return BeatSample(ages: [ph, ph + period], level: 0.28 + 0.68 * lowE, low: lowE, mid: 0.40 + 0.35 * sin(t * 2.4), high: 0.35 + 0.35 * sin(t * 3.6), transient: kick)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let sz = geo.size
            Canvas { c, _ in
                GlowRenderer.draw(
                    &c,
                    size: sz,
                    style: lock.edgeLightStyle.rawValue,
                    cols: glowColors,
                    smp: smp,
                    t: t,
                    intensity: lock.edgeLightIntensity,
                    width: 7.0
                )
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}

// MARK: - Cinematic Wallpaper Composition for macOS Lock Screen

struct LockScreenCinematicWallpaperView: View {
    let artwork: NSImage
    let size: CGSize
    let colors: [Color]
    let effect: String

    var body: some View {
        ZStack {
            Color.black

            // 1. Render the selected ArtEffect (Cinematic, Aura, Blur, Full, Duotone, Split, Ken Burns)
            ArtBackground(
                art: artwork,
                colors: colors,
                effect: effect,
                dim: 0.16,
                animated: false
            )
            .frame(width: size.width, height: size.height)

            // 2. Top subtle scrim: protects native macOS clock and date legibility
            VStack {
                LinearGradient(
                    stops: [
                        .init(color: Color.black.opacity(0.38), location: 0.0),
                        .init(color: Color.black.opacity(0.14), location: 0.60),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 190)
                Spacer()
            }

            // 3. Bottom subtle scrim: protects user avatar and Touch ID / password prompt legibility
            VStack {
                Spacer()
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: Color.black.opacity(0.18), location: 0.40),
                        .init(color: Color.black.opacity(0.48), location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 230)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}

// MARK: - Lock Screen Clock Header View (Matching Reference Video)

struct LockScreenClockHeaderView: View {
    let date: Date
    let album: String?
    let artist: String?
    let topPad: CGFloat

    var dateString: String {
        let f = DateFormatter()
        f.dateFormat = "EEE MMM d"
        return f.string(from: date)
    }

    var timeString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm"
        return f.string(from: date)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                Text(dateString)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .shadow(color: Color.black.opacity(0.65), radius: 8, x: 0, y: 2)

                Text(timeString)
                    .font(.system(size: 84, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .shadow(color: Color.black.opacity(0.70), radius: 12, x: 0, y: 3)

                if let alb = album, !alb.isEmpty {
                    VStack(spacing: 2) {
                        Text(alb.uppercased())
                            .font(.system(size: 11, weight: .bold, design: .serif))
                            .tracking(6)
                            .foregroundStyle(Color.white.opacity(0.88))
                        if let artist, !artist.isEmpty {
                            Text(artist.uppercased())
                                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                .tracking(3)
                                .foregroundStyle(Color.white.opacity(0.65))
                        }
                    }
                    .shadow(color: Color.black.opacity(0.90), radius: 6, x: 0, y: 2)
                    .padding(.top, 4)
                }
            }
            .padding(.top, topPad)

            Spacer()
        }
    }
}

// MARK: - Full-Screen Immersive Lyrics Canvas (Matching Video)

struct LockScreenFullScreenView: View {
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let pos = np.position(at: ctx.date) + lyrics.totalOffset
            let smp = LockScreenEdgeLightView.sampleBeat(ctx.date)
            let pal = AdaptiveLyricsPalette.resolve(
                artwork: np.artwork,
                colors: np.colors,
                backgroundMode: lock.backgroundMode.rawValue,
                effect: lock.artEffect.rawValue,
                isLockScreen: true
            )
            let style = LStyle(
                font: "rounded",
                scale: 1.0,
                align: .center,
                upper: false,
                accent: tint,
                colors: np.colors.isEmpty ? [tint, .blue, .purple] : np.colors,
                palette: pal
            )

            let notchH = NotchInfo.hasNotch ? NotchInfo.height : (NSScreen.main?.safeAreaInsets.top ?? 0)
            let topPad = max(notchH + 14, 38)

            ZStack {
                // 1. Seamless Background Layer:
                // In cinematicClock mode, when locked, the background is transparent (Color.clear)
                // because macOS itself displays the cinematic album art as the lockscreen wallpaper!
                // The native macOS clock, date, avatar, and password field are naturally visible
                // and merged as one with the artwork!
                // When previewing on desktop, we render the artwork in the panel so the user can preview it.
                switch lock.backgroundMode {
                case .cinematicClock, .artwork:
                    if lock.isPreviewing && lock.canShowAlbumArt {
                        LockScreenBackgroundView(artwork: np.artwork, tint: tint, t: t)
                    } else {
                        Color.clear
                    }
                case .transparent:
                    Color.clear
                case .dark:
                    Color.black
                }

                // 2. Video-Matching Perimeter Luminous Edge Light
                if lock.edgeLightEnabled {
                    LockScreenEdgeLightView(tint: tint, t: t, smp: smp, animated: np.isPlaying)
                }

                // 3. Top Header: Clock Header ONLY during desktop preview in cinematicClock mode;
                // on actual lock screen, macOS's native clock is naturally visible!
                if lock.backgroundMode == .cinematicClock && lock.isPreviewing {
                    LockScreenClockHeaderView(
                        date: ctx.date,
                        album: np.track?.album,
                        artist: np.track?.artist,
                        topPad: topPad
                    )
                } else {
                    VStack {
                        VStack(spacing: 3) {
                            Text(np.track?.album.uppercased() ?? "NOW PLAYING")
                                .font(.system(size: 11, weight: .bold, design: .serif))
                                .tracking(6)
                                .foregroundStyle(Color.white.opacity(0.90))
                            if let artist = np.track?.artist, !artist.isEmpty {
                                Text(artist.uppercased())
                                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                    .tracking(3)
                                    .foregroundStyle(Color.white.opacity(0.65))
                            }
                        }
                        .shadow(color: Color.black.opacity(0.95), radius: 6, x: 0, y: 2)
                        .padding(.top, topPad)

                        Spacer()
                    }
                }

                // 4. Center Dynamic Lyric Theme Content
                Group {
                    if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                        let idx = lineIndex(lines, pos)
                        switch lock.theme {
                        case .kineticNeon:
                            KineticNeonCascadeView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .appleMaps:
                            AppleMapsCardView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .imessage:
                            IMessageLyricsView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .audioCorona:
                            AudioCoronaOrbView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .subtle:
                            LockScreenSubtleLyricsView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .stars:
                            StarLyricsConstellationView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style,
                                t: t,
                                palette: pal
                            )
                        case .horizon:
                            HorizonThemeView(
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
                            let p = computeWordPacing(lines: lines, index: idx, pos: pos, words: cur.split(separator: " ").map(String.init)).spokenProgress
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
                        case .cotodamaBeat:
                            let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                            let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""
                            let p = computeWordPacing(lines: lines, index: idx, pos: pos, words: cur.split(separator: " ").map(String.init)).spokenProgress
                            CotodamaBeatView(
                                cur: cur,
                                next: next,
                                index: idx,
                                progress: p,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .cotodamaCanvas:
                            let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                            let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""
                            let p = computeWordPacing(lines: lines, index: idx, pos: pos, words: cur.split(separator: " ").map(String.init)).spokenProgress
                            CotodamaCanvasView(
                                cur: cur,
                                next: next,
                                index: idx,
                                progress: p,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .turntable:
                            LockScreenFullscreenTurntableView(
                                lines: lines,
                                index: idx,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .artwork:
                            LockScreenFullscreenArtworkThemeView(
                                artwork: np.artwork,
                                colors: np.colors,
                                tint: tint,
                                t: t,
                                animated: np.isPlaying
                            )
                        default:
                            if let mapped = lock.theme.asLyricTheme {
                                let lockOverlay = !lock.isPreviewing && (lock.backgroundMode == .cinematicClock || lock.backgroundMode == .transparent)
                                SyncedLyrics(
                                    theme: mapped,
                                    lines: lines,
                                    index: idx,
                                    pos: pos,
                                    s: style,
                                    animated: np.isPlaying,
                                    isLockOverlay: lockOverlay
                                )
                            } else {
                                LockScreenSubtleLyricsView(
                                    lines: lines,
                                    index: idx,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            }
                        }
                    } else {
                        // Instrumental or awaiting lyrics: show Constellation waiting chart or Visualizer
                        switch lock.theme {
                        case .turntable:
                            LockScreenFullscreenTurntableView(
                                lines: [],
                                index: -1,
                                pos: pos,
                                accent: tint,
                                animated: np.isPlaying,
                                s: style
                            )
                        case .artwork:
                            LockScreenFullscreenArtworkThemeView(
                                artwork: np.artwork,
                                colors: np.colors,
                                tint: tint,
                                t: t,
                                animated: np.isPlaying
                            )
                        default:
                            if lock.theme == .subtle {
                                LockScreenSubtleLyricsView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if lock.theme == .horizon {
                                HorizonThemeView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if lock.theme == .kineticNeon {
                                KineticNeonCascadeView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if lock.theme == .appleMaps {
                                AppleMapsCardView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if lock.theme == .imessage {
                                IMessageLyricsView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if lock.theme == .audioCorona {
                                AudioCoronaOrbView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style
                                )
                            } else if let mapped = lock.theme.asLyricTheme {
                                let lockOverlay = !lock.isPreviewing && (lock.backgroundMode == .cinematicClock || lock.backgroundMode == .transparent)
                                SyncedLyrics(
                                    theme: mapped,
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    s: style,
                                    animated: np.isPlaying,
                                    isLockOverlay: lockOverlay
                                )
                            } else {
                                StarLyricsConstellationView(
                                    lines: [],
                                    index: -1,
                                    pos: pos,
                                    accent: tint,
                                    animated: np.isPlaying,
                                    s: style,
                                    t: t,
                                    palette: pal
                                )
                            }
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

                // 7. Bottom-Right Mini Spinning Album Disc (Matching Reference Reel)
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        if let art = np.artwork {
                            HStack(spacing: 8) {
                                Image(nsImage: art)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 38, height: 38)
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.85), lineWidth: 1.2)
                                    )
                                    .shadow(color: tint.opacity(0.80), radius: 8)
                                    .shadow(color: Color.black.opacity(0.75), radius: 6, x: 0, y: 2)
                                    .rotationEffect(.degrees(np.isPlaying ? (t * 40).truncatingRemainder(dividingBy: 360) : 0))
                            }
                            .padding(.trailing, 36)
                            .padding(.bottom, 32)
                        }
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - The "Star Theme" (Dynamic Celestial Physics Constellation) matching Video

struct StarLyricsConstellationView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    var t: Double = Date().timeIntervalSinceReferenceDate
    var palette: AdaptiveLyricsPalette? = nil

    struct Node: Identifiable {
        let id: Int
        let text: String
        var pt: CGPoint
        let lineDiff: Int // -1: prev, 0: current, 1: next
        let wordIdx: Int
        let isCurrent: Bool
        let isPast: Bool
        let isNext: Bool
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
        let pal = palette ?? s.palette ?? AdaptiveLyricsPalette.resolve(
            artwork: NowPlaying.shared.artwork,
            colors: NowPlaying.shared.colors,
            backgroundMode: LockScreenController.shared.backgroundMode.rawValue,
            effect: LockScreenController.shared.artEffect.rawValue,
            isLockScreen: true
        )

        GeometryReader { geo in
            let sz = geo.size
            if sz.width > 50 && sz.height > 50 {
                let computed = computeConstellationNodes(in: sz, curTime: curTime)
                let nodes = computed.nodes
                let activeNode = computed.activeNode
                let activeWord = computed.activeWord
                let wordFraction = computed.wordFraction
                let activeWordKey = computed.activeKey

                ZStack {
                    // 1. Ambient celestial micro-stars (subtle background depth)
                    Canvas { c, canvasSize in
                        for i in 1..<32 {
                            let seedX = Double((i * 4919) % 940 + 30) / 1000.0
                            let seedY = Double((i * 84729) % 940 + 30) / 1000.0
                            let spd = 0.8 + 1.0 * Double((i * 37) % 50) / 50.0
                            let tw = 0.2 + 0.8 * (0.5 + 0.5 * sin(t * spd + Double(i)))
                            let r: CGFloat = (i % 6 == 0) ? 1.4 : 0.9
                            let starColor = pal.isLightBackground ? pal.heroColor.opacity(tw * 0.25) : Color.white.opacity(tw * 0.35)
                            c.fill(
                                Path(ellipseIn: CGRect(x: seedX * canvasSize.width - r, y: seedY * canvasSize.height - r, width: r * 2, height: r * 2)),
                                with: .color(starColor)
                            )
                        }
                    }

                    // 2. Constellation Network: dynamic lines, traveling photon beams, node vertices, and reticle
                    Canvas { c, canvasSize in
                        drawConstellationNetwork(
                            c: c,
                            nodes: nodes,
                            activeNode: activeNode,
                            accent: accent,
                            size: canvasSize,
                            t: t,
                            pal: pal,
                            wordFraction: wordFraction
                        )
                        drawNodeVertices(c: c, nodes: nodes, accent: accent, size: canvasSize, t: t, pal: pal)
                        drawSurroundingWords(c: c, nodes: nodes, accent: accent, size: canvasSize, pal: pal)
                        if let active = activeNode {
                            drawCelestialReticle(c: c, pt: active.pt, accent: accent, t: t, pal: pal, wordFraction: wordFraction)
                        }
                    }

                    // 3. Active Hero Typography: bold glowing lowercase text positioned directly adjacent to reticle
                    if let activeNode = activeNode, !activeWord.isEmpty {
                        let fSize = heroFontSize(word: activeWord, in: sz)
                        let boundedX = min(sz.width * 0.86, max(sz.width * 0.14, activeNode.pt.x))
                        let textY = activeNode.pt.y > sz.height * 0.70 ? (activeNode.pt.y - 38) : (activeNode.pt.y + 34)

                        Text(activeWord.lowercased())
                            .font(.system(size: fSize, weight: .black, design: .default))
                            .foregroundStyle(Color.white)
                            .shadow(color: Color.black.opacity(0.95), radius: 6, x: 0, y: 2)
                            .shadow(color: Color.black.opacity(0.85), radius: 14, x: 0, y: 0)
                            .shadow(color: pal.accentGlow, radius: 24)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: sz.width * 0.55)
                            .position(x: boundedX, y: textY)
                            .animation(.spring(response: 0.36, dampingFraction: 0.82), value: activeWordKey)
                            .id(activeWordKey)
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }

                    // 4. Idle / instrumental state indicator
                    if nodes.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 24, weight: .medium))
                                .foregroundStyle(pal.inactiveColor)
                            Text(NowPlaying.shared.track?.title ?? "Playing...")
                                .font(.system(size: 16, weight: .semibold, design: .default))
                                .foregroundStyle(pal.secondaryColor)
                        }
                        .shadow(color: pal.shadowColor, radius: 6)
                    }
                }
            }
        }
    }

    private func heroFontSize(word: String, in sz: CGSize) -> CGFloat {
        if word.count > 10 {
            return min(32, sz.height * 0.056)
        } else if word.count > 6 {
            return min(38, sz.height * 0.068)
        } else {
            return min(46, sz.height * 0.082)
        }
    }

    private func computeConstellationNodes(in sz: CGSize, curTime: Double) -> (nodes: [Node], activeNode: Node?, activeWord: String, wordFraction: Double, activeKey: Int) {
        guard !lines.isEmpty && index >= 0 && index < lines.count else {
            return ([], nil, "", 0.0, 0)
        }

        func isValidWord(_ str: String) -> Bool {
            !str.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)).isEmpty
        }

        let curLine = lines[index]
        let rawCurWords = curLine.text.split(separator: " ").map(String.init).filter(isValidWord)
        let curWords = rawCurWords.isEmpty ? curLine.text.split(separator: " ").map(String.init) : rawCurWords

        let pacing = computeWordPacing(lines: lines, index: index, pos: curTime, words: curWords)
        let curWordIdx = pacing.wordIndex
        let wordFraction = pacing.wordFraction
        let activeWord = curWordIdx < curWords.count ? curWords[curWordIdx] : ""
        let activeKey = index * 1000 + curWordIdx

        // Build list of sequential word items
        var allWordItems: [(lineDiff: Int, wordIdx: Int, text: String, lineIdx: Int)] = []

        // Previous line: last 2-3 words
        if index > 0 && index - 1 < lines.count {
            let prevWords = lines[index - 1].text.split(separator: " ").map(String.init).filter(isValidWord)
            let takeCount = min(3, prevWords.count)
            let startIdx = max(0, prevWords.count - takeCount)
            for k in startIdx..<prevWords.count {
                allWordItems.append((-1, k, prevWords[k], index - 1))
            }
        }

        // Current line: all words
        for (k, w) in curWords.enumerated() {
            allWordItems.append((0, k, w, index))
        }

        // Next line: first 2 words as upcoming beacons
        if index + 1 < lines.count {
            let nextWords = lines[index + 1].text.split(separator: " ").map(String.init).filter(isValidWord)
            let takeCount = min(2, nextWords.count)
            for k in 0..<takeCount {
                allWordItems.append((1, k, nextWords[k], index + 1))
            }
        }

        guard !allWordItems.isEmpty else {
            return ([], nil, "", 0.0, 0)
        }

        // Full-Screen Celestial Sky Bounds (uses left, right, upper flanks, lower flanks, and center!)
        let minX = sz.width * 0.08
        let maxX = sz.width * 0.92
        let minY = sz.height * 0.14
        let maxY = sz.height * 0.85

        // 1. Organic panoramic celestial distribution across the whole screen
        let totalCount = allWordItems.count
        var points: [CGPoint] = []

        for (i, item) in allWordItems.enumerated() {
            let u = Double(i) / Double(max(1, totalCount - 1))
            let seed = Self.deterministicSeed(item.lineIdx, item.wordIdx, item.text)
            let jx = (Double(seed % 1000) / 1000.0 - 0.5) * 0.14
            let jy = (Double((seed / 1000) % 1000) / 1000.0 - 0.5) * 0.30

            // Sweeping golden-angle + harmonic wave vertical spread spanning the whole canvas
            let wave = sin(u * .pi * 2.2 + Double(item.lineIdx % 5) * 1.35) * 0.36
            let driftX = animated ? sin(t * 0.42 + Double(seed % 97)) * 7.5 : 0.0
            let driftY = animated ? cos(t * 0.36 + Double((seed / 7) % 89)) * 6.5 : 0.0

            let baseX = minX + (maxX - minX) * CGFloat(min(1.0, max(0.0, u + jx))) + CGFloat(driftX)
            let baseY = minY + (maxY - minY) * CGFloat(min(1.0, max(0.0, 0.50 + wave + jy))) + CGFloat(driftY)

            points.append(CGPoint(x: baseX, y: baseY))
        }

        // 2. Anisotropic Spatial Repulsion + Safe-Zone Exclusion (Clock header & bottom login avatar)
        let minSepX = max(160.0, sz.width * 0.14)
        let minSepY = max(105.0, sz.height * 0.13)
        let clockExclusionCenter = CGPoint(x: sz.width * 0.5, y: sz.height * 0.13)
        let avatarExclusionCenter = CGPoint(x: sz.width * 0.5, y: sz.height * 0.88)

        for _ in 0..<12 {
            for a in 0..<points.count {
                var fx: CGFloat = 0
                var fy: CGFloat = 0

                // Inter-node elliptical repulsion so word labels never overlap
                for b in 0..<points.count where a != b {
                    let dx = points[a].x - points[b].x
                    let dy = points[a].y - points[b].y
                    let nx = dx / minSepX
                    let ny = dy / minSepY
                    let ellipDist = sqrt(nx * nx + ny * ny)
                    if ellipDist < 1.0 && ellipDist > 0.001 {
                        let overlap = 1.0 - ellipDist
                        fx += (nx / ellipDist) * overlap * minSepX * 0.48
                        fy += (ny / ellipDist) * overlap * minSepY * 0.48
                    }
                }

                // Softly steer clear of top-center macOS clock box without locking out upper-left/right sky
                let cdx = points[a].x - clockExclusionCenter.x
                let cdy = points[a].y - clockExclusionCenter.y
                let clockRx = sz.width * 0.18
                let clockRy = sz.height * 0.17
                let cNorm = sqrt(pow(cdx / max(1, clockRx), 2) + pow(cdy / max(1, clockRy), 2))
                if cNorm < 1.0 && cNorm > 0.001 {
                    let push = (1.0 - cNorm)
                    fx += (cdx / max(1, clockRx)) / cNorm * push * clockRx * 0.65
                    fy += (cdy / max(1, clockRy)) / cNorm * push * clockRy * 0.65
                }

                // Softly steer clear of bottom-center login avatar/password area without blocking lower flanks
                let adx = points[a].x - avatarExclusionCenter.x
                let ady = points[a].y - avatarExclusionCenter.y
                let avRx = sz.width * 0.17
                let avRy = sz.height * 0.16
                let aNorm = sqrt(pow(adx / max(1, avRx), 2) + pow(ady / max(1, avRy), 2))
                if aNorm < 1.0 && aNorm > 0.001 {
                    let push = (1.0 - aNorm)
                    fx += (adx / max(1, avRx)) / aNorm * push * avRx * 0.65
                    fy += (ady / max(1, avRy)) / aNorm * push * avRy * 0.65
                }

                points[a].x = min(maxX, max(minX, points[a].x + fx))
                points[a].y = min(maxY, max(minY, points[a].y + fy))
            }
        }

        // 3. Assemble Final Nodes
        var finalNodes: [Node] = []
        var activeNodeFound: Node? = nil

        for (i, item) in allWordItems.enumerated() {
            let isCurrent = (item.lineDiff == 0 && item.wordIdx == curWordIdx)
            let isPast = (item.lineDiff < 0) || (item.lineDiff == 0 && item.wordIdx < curWordIdx)
            let isNext = (item.lineDiff > 0) || (item.lineDiff == 0 && item.wordIdx > curWordIdx)

            let seed = Self.deterministicSeed(item.lineIdx, item.wordIdx, item.text)
            let node = Node(
                id: item.lineIdx * 1000 + item.wordIdx,
                text: item.text,
                pt: points[i],
                lineDiff: item.lineDiff,
                wordIdx: item.wordIdx,
                isCurrent: isCurrent,
                isPast: isPast,
                isNext: isNext,
                hasDiamondStar: isCurrent || (seed % 3 == 0)
            )
            finalNodes.append(node)
            if isCurrent {
                activeNodeFound = node
            }
        }

        return (finalNodes, activeNodeFound, activeWord, wordFraction, activeKey)
    }

    private func drawConstellationNetwork(
        c: GraphicsContext,
        nodes: [Node],
        activeNode: Node?,
        accent: Color,
        size: CGSize,
        t: Double,
        pal: AdaptiveLyricsPalette,
        wordFraction: Double
    ) {
        guard nodes.count > 1 else { return }

        let baseColor = pal.heroColor
        let activeIdx = nodes.firstIndex(where: { $0.isCurrent }) ?? -1

        // Sequential Connections & Dynamic Growing Photon Beam (Matching Reference Reel)
        for i in 0..<(nodes.count - 1) {
            let n0 = nodes[i]
            let n1 = nodes[i + 1]

            let isConnectingToActive = (activeIdx != -1 && i + 1 == activeIdx)
            let isPastLine = (activeIdx != -1 && i + 1 < activeIdx)
            let isFutureLine = (activeIdx != -1 && i >= activeIdx)

            if isPastLine {
                // Fully formed settled celestial filament (subtle graceful arc)
                let mid = CGPoint(
                    x: (n0.pt.x + n1.pt.x) * 0.5,
                    y: (n0.pt.y + n1.pt.y) * 0.5 + CGFloat(sin(Double(i) * 1.7 + t * 0.6)) * 12.0
                )
                var path = Path()
                path.move(to: n0.pt)
                path.addQuadCurve(to: n1.pt, control: mid)

                c.stroke(path, with: .color(Color.black.opacity(0.45)), lineWidth: 2.8)
                c.stroke(path, with: .color(baseColor.opacity(0.42)), lineWidth: 1.2)
            } else if isConnectingToActive {
                // DYNAMIC EXTENDING BEAM: Shoots from n0 to n1 as the active word begins!
                let growFrac = min(1.0, max(0.0, wordFraction * 2.6))
                let mid = CGPoint(
                    x: (n0.pt.x + n1.pt.x) * 0.5,
                    y: (n0.pt.y + n1.pt.y) * 0.5 + CGFloat(sin(Double(i) * 1.7 + t * 0.6)) * 12.0
                )
                let g = CGFloat(growFrac)
                let oneMinusG = 1.0 - g
                let currentHead = CGPoint(
                    x: oneMinusG * oneMinusG * n0.pt.x + 2 * oneMinusG * g * mid.x + g * g * n1.pt.x,
                    y: oneMinusG * oneMinusG * n0.pt.y + 2 * oneMinusG * g * mid.y + g * g * n1.pt.y
                )

                let subCtrl = CGPoint(
                    x: n0.pt.x + (mid.x - n0.pt.x) * g,
                    y: n0.pt.y + (mid.y - n0.pt.y) * g
                )
                var beamPath = Path()
                beamPath.move(to: n0.pt)
                beamPath.addQuadCurve(to: currentHead, control: subCtrl)

                // Dark obsidian backing stroke for guaranteed contrast
                c.stroke(beamPath, with: .color(Color.black.opacity(0.60)), lineWidth: 4.8)
                // Luminous accent glow
                c.stroke(beamPath, with: .color(accent.opacity(0.80)), lineWidth: 3.2)
                // White-hot filament core
                c.stroke(beamPath, with: .color(Color.white.opacity(0.95)), lineWidth: 1.8)

                // Traveling White-Hot Photon Particle at head of beam
                if growFrac < 1.0 {
                    let sparkR: CGFloat = 4.5
                    c.drawLayer { l in
                        l.addFilter(.shadow(color: accent, radius: 9))
                        l.fill(
                            Path(ellipseIn: CGRect(x: currentHead.x - sparkR, y: currentHead.y - sparkR, width: sparkR * 2, height: sparkR * 2)),
                            with: .color(Color.white)
                        )
                    }
                }
            } else if isFutureLine {
                // Faint starlight hint for upcoming connection
                let mid = CGPoint(
                    x: (n0.pt.x + n1.pt.x) * 0.5,
                    y: (n0.pt.y + n1.pt.y) * 0.5 + CGFloat(sin(Double(i) * 1.7 + t * 0.6)) * 12.0
                )
                var path = Path()
                path.move(to: n0.pt)
                path.addQuadCurve(to: n1.pt, control: mid)
                c.stroke(path, with: .color(baseColor.opacity(0.14)), lineWidth: 0.9)
            }
        }
    }

    private func drawNodeVertices(c: GraphicsContext, nodes: [Node], accent: Color, size: CGSize, t: Double, pal: AdaptiveLyricsPalette) {
        let baseColor = pal.heroColor

        for node in nodes {
            // The active word node is rendered exclusively by drawCelestialReticle
            if node.isCurrent { continue }

            let pt = node.pt
            let alpha: Double = node.isPast ? 0.85 : 0.40

            // Obsidian backing for vertex dot
            c.fill(
                Path(ellipseIn: CGRect(x: pt.x - 3.2, y: pt.y - 3.2, width: 6.4, height: 6.4)),
                with: .color(Color.black.opacity(0.85))
            )
            // Starlight vertex dot
            c.fill(
                Path(ellipseIn: CGRect(x: pt.x - 2.0, y: pt.y - 2.0, width: 4.0, height: 4.0)),
                with: .color(baseColor.opacity(alpha))
            )

            // Soft celestial radial starlight bloom for star nodes (clean circular star, no pointer crosshairs)
            let glowR: CGFloat = 4.8 + 1.2 * CGFloat(sin(t * 2.2 + Double(node.id % 50)))
            c.fill(
                Path(ellipseIn: CGRect(x: pt.x - glowR, y: pt.y - glowR, width: glowR * 2, height: glowR * 2)),
                with: .radialGradient(
                    Gradient(colors: [baseColor.opacity(alpha * 0.40), .clear]),
                    center: pt,
                    startRadius: 0,
                    endRadius: glowR
                )
            )
        }
    }

    private func drawSurroundingWords(c: GraphicsContext, nodes: [Node], accent: Color, size: CGSize, pal: AdaptiveLyricsPalette) {
        for node in nodes {
            // Active word is drawn in Hero Typography in SwiftUI ZStack
            if node.isCurrent { continue }

            let textColor = node.isPast ? pal.secondaryColor.opacity(0.80) : pal.inactiveColor.opacity(0.45)
            let text = Text(node.text.lowercased())
                .font(.system(size: 13, weight: .bold, design: .default))
                .foregroundColor(textColor)

            let at = CGPoint(x: node.pt.x, y: node.pt.y + 11)
            c.drawLayer { l in
                l.addFilter(.shadow(color: Color.black.opacity(0.95), radius: 4, x: 0, y: 1))
                l.addFilter(.shadow(color: Color.black.opacity(0.80), radius: 8, x: 0, y: 0))
                l.draw(text, at: at, anchor: .top)
            }
        }
    }

    /// Renders the complete celestial reticle strictly anchored at `pt` with zero top-left artifacts.
    private func drawCelestialReticle(
        c: GraphicsContext,
        pt: CGPoint,
        accent: Color,
        t: Double,
        pal: AdaptiveLyricsPalette,
        wordFraction: Double
    ) {
        let ringR: CGFloat = 22.0
        let ringColor = Color.white
        let glowColor = pal.accentGlow

        // 1. Concentric acoustic gravitational shockwave on beat
        let pulseProg = wordFraction.truncatingRemainder(dividingBy: 1.0)
        let waveR = ringR + CGFloat(pulseProg) * 28.0
        let waveAlpha = max(0.0, 1.0 - pulseProg) * 0.45
        c.stroke(
            Path(ellipseIn: CGRect(x: pt.x - waveR, y: pt.y - waveR, width: waveR * 2, height: waveR * 2)),
            with: .color(ringColor.opacity(waveAlpha)),
            lineWidth: 1.0
        )

        // 2. Radiant glow halo
        c.stroke(
            Path(ellipseIn: CGRect(x: pt.x - ringR, y: pt.y - ringR, width: ringR * 2, height: ringR * 2)),
            with: .color(glowColor),
            lineWidth: 4.5
        )

        // 3. Clean circular celestial ring with obsidian drop shadow
        c.stroke(
            Path(ellipseIn: CGRect(x: pt.x - ringR, y: pt.y - ringR, width: ringR * 2, height: ringR * 2)),
            with: .color(Color.black.opacity(0.85)),
            lineWidth: 3.2
        )
        c.stroke(
            Path(ellipseIn: CGRect(x: pt.x - ringR, y: pt.y - ringR, width: ringR * 2, height: ringR * 2)),
            with: .color(ringColor.opacity(0.95)),
            lineWidth: 1.4
        )

        // 4. Precision Crosshair Ticks (Anchored directly to pt.x and pt.y)
        let tickInner: CGFloat = 8.0
        let tickOuter: CGFloat = 28.0
        var ticks = Path()
        // Horizontal left
        ticks.move(to: CGPoint(x: pt.x - tickOuter, y: pt.y))
        ticks.addLine(to: CGPoint(x: pt.x - tickInner, y: pt.y))
        // Horizontal right
        ticks.move(to: CGPoint(x: pt.x + tickInner, y: pt.y))
        ticks.addLine(to: CGPoint(x: pt.x + tickOuter, y: pt.y))
        // Vertical top
        ticks.move(to: CGPoint(x: pt.x, y: pt.y - tickOuter))
        ticks.addLine(to: CGPoint(x: pt.x, y: pt.y - tickInner))
        // Vertical bottom
        ticks.move(to: CGPoint(x: pt.x, y: pt.y + tickInner))
        ticks.addLine(to: CGPoint(x: pt.x, y: pt.y + tickOuter))

        c.stroke(ticks, with: .color(Color.black.opacity(0.85)), lineWidth: 3.2)
        c.stroke(ticks, with: .color(ringColor.opacity(0.95)), lineWidth: 1.4)

        // 5. Center 4-Point Diamond Celestial Star Flare (✦) (Anchored to pt.x, pt.y)
        let flareLen: CGFloat = 11.0 + 2.5 * CGFloat(sin(t * 3.5))
        let flareW: CGFloat = 2.2
        var starFlare = Path()
        // Horizontal flare
        starFlare.move(to: CGPoint(x: pt.x - flareLen, y: pt.y))
        starFlare.addLine(to: CGPoint(x: pt.x, y: pt.y - flareW))
        starFlare.addLine(to: CGPoint(x: pt.x + flareLen, y: pt.y))
        starFlare.addLine(to: CGPoint(x: pt.x, y: pt.y + flareW))
        starFlare.closeSubpath()
        // Vertical flare
        starFlare.move(to: CGPoint(x: pt.x, y: pt.y - flareLen))
        starFlare.addLine(to: CGPoint(x: pt.x - flareW, y: pt.y))
        starFlare.addLine(to: CGPoint(x: pt.x, y: pt.y + flareLen))
        starFlare.addLine(to: CGPoint(x: pt.x + flareW, y: pt.y))
        starFlare.closeSubpath()

        c.drawLayer { l in
            l.addFilter(.shadow(color: Color.black.opacity(0.90), radius: 3))
            l.fill(starFlare, with: .color(Color.white))
        }

        // Center pinpoint star core
        c.fill(
            Path(ellipseIn: CGRect(x: pt.x - 2.2, y: pt.y - 2.2, width: 4.4, height: 4.4)),
            with: .color(Color.white)
        )
    }
}

// MARK: - Fullscreen Integrated Album Artwork Background (Matching Video)

struct LockScreenBackgroundView: View {
    var artwork: NSImage?
    var tint: Color
    var t: Double = Date().timeIntervalSinceReferenceDate
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance
    @ObservedObject var np: NowPlaying = NowPlaying.shared

    var body: some View {
        GeometryReader { geo in
            let sz = geo.size
            let currentArt = (np.artworkTrack == np.track ? np.artwork : nil) ?? artwork ?? (lock.isPreviewing ? placeholderArt(np.colors) : nil)
            let lum = currentArt?.averageLuminance() ?? 0.25
            let centerLum = currentArt?.centerLuminance() ?? 0.25
            let maxLum = max(lum, centerLum)
            let extraDim = max(0.12, min(0.40, maxLum * 0.45))

            ZStack {
                Color.black

                // 1. Fullscreen Album Artwork with selected ArtEffect (Cinematic, Aura, Blur, Ken Burns, etc.)
                if let art = currentArt {
                    ArtBackground(
                        art: art,
                        colors: np.colors,
                        effect: lock.artEffect.rawValue,
                        dim: extraDim,
                        animated: true
                    )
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

                // Adaptive Center Scrim guaranteeing lyric contrast across all artwork brightness levels
                RadialGradient(
                    stops: [
                        .init(color: Color.black.opacity(max(0.18, min(0.58, maxLum * 0.70))), location: 0.0),
                        .init(color: Color.black.opacity(max(0.08, min(0.32, maxLum * 0.38))), location: 0.50),
                        .init(color: .clear, location: 0.85)
                    ],
                    center: .center,
                    startRadius: 60,
                    endRadius: max(sz.width, sz.height) * 0.55
                )

                // 2. Subtle bottom scrim preserving macOS loginwindow (password, avatar, Touch ID)
                VStack {
                    Spacer()
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.0),
                            .init(color: Color.black.opacity(0.18), location: 0.40),
                            .init(color: Color.black.opacity(0.48), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: sz.height * 0.28)
                }

                // 3. Ultra-subtle top scrim for notch and lockscreen clock legibility
                VStack {
                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(0.30), location: 0.0),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 80)
                    Spacer()
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Floating Controls Bar (Theme Selector & Layout Toggle)

struct LockScreenControlsBar: View {
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance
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
                            lock.setBackgroundMode(bg)
                        } label: {
                            Label(bg.title, systemImage: bg.icon)
                        }
                    }
                }

                if lock.backgroundMode == .cinematicClock || lock.backgroundMode == .artwork {
                    Section("Album Art Effect") {
                        ForEach(ArtEffect.allCases) { eff in
                            Button {
                                lock.setArtEffect(eff)
                            } label: {
                                HStack {
                                    Text(eff.title)
                                    if lock.artEffect == eff {
                                        Spacer()
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Reel & Full-Screen Signatures") {
                    ForEach([
                        LockScreenController.LockTheme.newspaper,
                        LockScreenController.LockTheme.bookHighlight,
                        LockScreenController.LockTheme.acidPop,
                        LockScreenController.LockTheme.watermarkEcho,
                        LockScreenController.LockTheme.editorialFlip,
                        LockScreenController.LockTheme.kineticNeon,
                        LockScreenController.LockTheme.appleMaps,
                        LockScreenController.LockTheme.imessage,
                        LockScreenController.LockTheme.audioCorona,
                        LockScreenController.LockTheme.kineticGrid,
                        LockScreenController.LockTheme.zeroGravity,
                        LockScreenController.LockTheme.hyperTunnel,
                        LockScreenController.LockTheme.stars
                    ]) { th in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                lock.theme = th
                            }
                            UserDefaults.standard.set(th.rawValue, forKey: "lockScreenTheme")
                        } label: {
                            HStack {
                                Label(th.title, systemImage: th.icon)
                                if lock.theme == th {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }

                Section("More Themes") {
                    ForEach(LockScreenController.LockTheme.allCases.filter { th in
                        th != .newspaper && th != .bookHighlight && th != .acidPop && th != .watermarkEcho && th != .editorialFlip && th != .kineticNeon && th != .appleMaps && th != .imessage && th != .audioCorona && th != .kineticGrid && th != .zeroGravity && th != .hyperTunnel && th != .stars
                    }) { th in
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                lock.theme = th
                            }
                            UserDefaults.standard.set(th.rawValue, forKey: "lockScreenTheme")
                        } label: {
                            HStack {
                                Label(th.title, systemImage: th.icon)
                                if lock.theme == th {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                }
                            }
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
        .opacity(lock.isPreviewing ? 1.0 : (isHovered ? 1.0 : 0.28))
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
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance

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
    @ObservedObject var lock: LockScreenController = LockScreenController.activeInstance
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
                case .subtle:
                    Button {
                        lock.cycleTheme()
                    } label: {
                        LockScreenCompactSubtleLyricsView()
                    }
                    .buttonStyle(.plain)

                case .stars:
                    Button {
                        lock.cycleTheme()
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.black.opacity(0.48))
                                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))

                            if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
                                    let pos = np.position(at: ctx.date) + lyrics.totalOffset
                                    let idx = lineIndex(lines, pos)
                                    let style = LStyle(font: "rounded", scale: 0.82, align: .center, upper: false, accent: tint, colors: np.colors.isEmpty ? [tint, .blue] : np.colors)
                                    StarLyricsConstellationView(lines: lines, index: idx, pos: pos, accent: tint, animated: np.isPlaying, s: style)
                                        .clipped()
                                }
                            } else {
                                LockScreenCompactSubtleLyricsView()
                            }
                        }
                        .frame(width: 320, height: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                    .buttonStyle(.plain)

                case .horizon:
                    Button {
                        lock.cycleTheme()
                    } label: {
                        LockScreenCompactHorizonView()
                    }
                    .buttonStyle(.plain)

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
                    Button {
                        lock.cycleTheme()
                    } label: {
                        if let mapped = lock.theme.asLyricTheme, case .synced(let lines) = lyrics.state, !lines.isEmpty {
                            TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
                                let pos = np.position(at: ctx.date) + lyrics.totalOffset
                                let idx = lineIndex(lines, pos)
                                let style = LStyle(font: "rounded", scale: 0.78, align: .center, upper: false, accent: tint, colors: np.colors.isEmpty ? [tint, .blue] : np.colors)
                                ZStack {
                                    ThemeBackground(theme: mapped, setting: "auto", colors: style.colors, art: np.artwork, animated: np.isPlaying)
                                    SyncedLyrics(theme: mapped, lines: lines, index: idx, pos: pos, s: style, animated: np.isPlaying)
                                }
                            }
                            .frame(width: 320, height: 240)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
                        } else {
                            LockScreenCompactSubtleLyricsView()
                        }
                    }
                    .buttonStyle(.plain)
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

            // Progress Bar with current & remaining time
            if let dur = np.track?.duration, dur > 0 {
                let curPos = min(dur, max(0, np.position()))
                let progress = curPos / dur
                VStack(spacing: 4) {
                    GeometryReader { pGeo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.18))
                                .frame(height: 4)
                            Capsule()
                                .fill(tint)
                                .frame(width: max(4, pGeo.size.width * CGFloat(progress)), height: 4)
                                .shadow(color: tint.opacity(0.5), radius: 4)
                        }
                    }
                    .frame(height: 4)

                    HStack {
                        Text(formatLockTime(curPos))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.65))
                        Spacer()
                        Text("-" + formatLockTime(max(0, dur - curPos)))
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                .frame(width: 320)
            }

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

private func formatLockTime(_ sec: Double) -> String {
    let s = max(0, Int(sec))
    return String(format: "%d:%02d", s / 60, s % 60)
}

// MARK: - Fullscreen Subtle Synced Lyrics View

struct LockScreenSubtleLyricsView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !NowPlaying.shared.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let t = animated ? ctx.date.timeIntervalSinceReferenceDate : 0
            let prev2 = (index - 2 >= 0 && index - 2 < lines.count) ? lines[index - 2].text : ""
            let prev = (index - 1 >= 0 && index - 1 < lines.count) ? lines[index - 1].text : ""
            let cur = (index >= 0 && index < lines.count) ? lines[index].text : ""
            let next = (index + 1 < lines.count) ? lines[index + 1].text : ""
            let next2 = (index + 2 < lines.count) ? lines[index + 2].text : ""

            let curWords = cur.split(separator: " ").map(String.init)
            let pacing = computeWordPacing(lines: lines, index: index, pos: pos, words: curWords)

            GeometryReader { geo in
                let sz = geo.size
                let curFontSize = max(24, min(46, sz.height * 0.048)) * CGFloat(s.scale)
                let nearFontSize = max(16, min(26, sz.height * 0.028)) * CGFloat(s.scale)
                let farFontSize = max(13, min(20, sz.height * 0.022)) * CGFloat(s.scale)

                ZStack {
                    // Ambient audio-reactive glow behind center
                    Circle()
                        .fill(accent.opacity(0.14 + 0.12 * pulse))
                        .frame(width: min(sz.width * 0.6, 520), height: min(sz.width * 0.6, 520))
                        .blur(radius: 80)
                        .scaleEffect(1.0 + 0.08 * pulse)

                    VStack(spacing: max(18, sz.height * 0.032)) {
                        if !prev2.isEmpty {
                            Text(prev2)
                                .font(.system(size: farFontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.22))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .blur(radius: 0.8)
                                .offset(y: CGFloat(sin(t * 0.8) * 3))
                        }

                        if !prev.isEmpty {
                            Text(prev)
                                .font(.system(size: nearFontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .offset(y: CGFloat(sin(t * 0.9 + 1.0) * 2.5))
                        }

                        if !cur.isEmpty {
                            FlowLayout(spacing: 10) {
                                ForEach(0..<curWords.count, id: \.self) { wi in
                                    let isLit = wi <= pacing.wordIndex
                                    let isCurWord = wi == pacing.wordIndex
                                    Text(curWords[wi])
                                        .font(.system(size: curFontSize, weight: .bold, design: .rounded))
                                        .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.42))
                                        .shadow(color: isCurWord ? accent.opacity(0.85) : (isLit ? accent.opacity(0.45) : .clear), radius: isCurWord ? 14 : 6)
                                        .scaleEffect(isCurWord ? 1.05 : 1.0)
                                        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: pacing.wordIndex)
                                }
                            }
                            .frame(maxWidth: sz.width * 0.84)
                            .padding(.horizontal, 34)
                            .padding(.vertical, 16)
                            .background(
                                Capsule()
                                    .fill(accent.opacity(0.14 + 0.08 * pulse))
                                    .overlay(Capsule().stroke(accent.opacity(0.32 + 0.20 * pulse), lineWidth: 1.1))
                            )
                            .shadow(color: accent.opacity(0.25 + 0.15 * pulse), radius: 24)
                            .scaleEffect(1.0)
                            .id(index)
                            .transition(.scale(scale: 0.94).combined(with: .opacity))
                        }

                        if !next.isEmpty {
                            Text(next)
                                .font(.system(size: nearFontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.45))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .offset(y: CGFloat(sin(t * 0.9 + 2.0) * 2.5))
                        }

                        if !next2.isEmpty {
                            Text(next2)
                                .font(.system(size: farFontSize, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.22))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .blur(radius: 0.8)
                                .offset(y: CGFloat(sin(t * 0.8 + 3.0) * 3))
                        }
                    }
                    .frame(width: sz.width * 0.88)
                    .position(x: sz.width / 2, y: sz.height / 2)
                }
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: index)
        }
    }
}

// MARK: - Lock Screen Compact Subtle Synced Lyrics View

struct LockScreenCompactSubtleLyricsView: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared
    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ZStack {
            // Frosted dark glass container
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.black.opacity(0.52))
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.22), Color.white.opacity(0.06)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
                    let pos = np.position(at: ctx.date) + lyrics.totalOffset
                    let idx = lineIndex(lines, pos)
                    let prev = (idx > 0 && idx <= lines.count) ? lines[idx - 1].text : ""
                    let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""
                    let next = (idx + 1 < lines.count) ? lines[idx + 1].text : ""

                    VStack(spacing: 12) {
                        // Previous Line (dimmed, subtle)
                        if !prev.isEmpty {
                            Text(prev)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.38))
                                .lineLimit(1)
                                .multilineTextAlignment(.center)
                                .transition(.opacity)
                        } else {
                            Spacer().frame(height: 12)
                        }

                        // Active Line (prominent, bold, glowing with tint accent)
                        HStack(spacing: 8) {
                            Circle()
                                .fill(tint)
                                .frame(width: 5, height: 5)
                                .shadow(color: tint, radius: 4)

                            Text(cur.isEmpty ? "..." : cur)
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.white)
                                .shadow(color: tint.opacity(0.45), radius: 8)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .scaleEffect(1.03)

                            Circle()
                                .fill(tint)
                                .frame(width: 5, height: 5)
                                .shadow(color: tint, radius: 4)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(tint.opacity(0.12))
                                .overlay(Capsule().stroke(tint.opacity(0.25), lineWidth: 0.8))
                        )
                        .animation(.spring(response: 0.24, dampingFraction: 0.80), value: idx)

                        // Next Line (preview)
                        if !next.isEmpty {
                            Text(next)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.35))
                                .lineLimit(1)
                                .multilineTextAlignment(.center)
                                .transition(.opacity)
                        } else {
                            Spacer().frame(height: 12)
                        }
                    }
                    .padding(.horizontal, 18)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                VStack(spacing: 12) {
                    if let art = np.artwork {
                        Image(nsImage: art)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: tint.opacity(0.4), radius: 10)
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 28))
                            .foregroundStyle(tint)
                    }

                    VStack(spacing: 4) {
                        Text(np.track?.title ?? "No Song Playing")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(np.track?.artist ?? "Play music in Music or Spotify")
                            .font(.system(size: 11, weight: .regular, design: .rounded))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }
                }
                .padding(20)
            }
        }
        .frame(width: 320, height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Lock Screen Compact Horizon View

struct LockScreenCompactHorizonView: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared
    var tint: Color { np.colors.first ?? .cyan }

    var body: some View {
        ZStack {
            HorizonBackground(animated: np.isPlaying, tint: tint)

            if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !np.isPlaying)) { ctx in
                    let pos = np.position(at: ctx.date) + lyrics.totalOffset
                    let idx = lineIndex(lines, pos)
                    let cur = (idx >= 0 && idx < lines.count) ? lines[idx].text : ""

                    VStack(spacing: 8) {
                        Text(cur.isEmpty ? "..." : cur)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white)
                            .shadow(color: tint.opacity(0.6), radius: 10)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 20)

                        Capsule()
                            .fill(tint)
                            .frame(width: 60, height: 2)
                            .shadow(color: tint, radius: 4)
                    }
                    .animation(.spring(response: 0.24, dampingFraction: 0.80), value: idx)
                }
            }
        }
        .frame(width: 320, height: 240)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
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

// MARK: - Fullscreen Animated Audiophile Turntable View

struct LockScreenFullscreenTurntableView: View {
    let lines: [LyricLine]
    let index: Int
    let pos: Double
    let accent: Color
    var animated: Bool = true
    let s: LStyle
    @ObservedObject var np = NowPlaying.shared

    var body: some View {
        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: !animated || !np.isPlaying)) { ctx in
            let lv = verseAudioLevels(at: ctx.date, animated: animated)
            let pulse = lv.low
            let dur = max(1.0, np.track?.duration ?? 180.0)
            let trackFrac = min(1.0, max(0.0, pos / dur))
            let armAngle = np.isPlaying ? (21.0 + 13.0 * trackFrac) : 5.0
            let prev = (index > 0 && index - 1 < lines.count) ? lines[index - 1].text : ""
            let cur = (index >= 0 && index < lines.count) ? lines[index].text : (np.track?.title ?? "Now Playing")
            let next = (index + 1 < lines.count) ? lines[index + 1].text : ""

            GeometryReader { geo in
                let sz = geo.size
                let platterSize = min(sz.width * 0.42, sz.height * 0.56)

                HStack(spacing: sz.width * 0.05) {
                    // Left Side: Full-Scale Spinning Audiophile Turntable Platter
                    ZStack {
                        // Audio-reactive halo under platter
                        Circle()
                            .fill(accent.opacity(0.24 + 0.20 * pulse))
                            .frame(width: platterSize * 1.18, height: platterSize * 1.18)
                            .blur(radius: 45)
                            .scaleEffect(1.0 + 0.05 * pulse)

                        // Turntable Deck Ring
                        Circle()
                            .stroke(
                                LinearGradient(colors: [Color.white.opacity(0.32), accent.opacity(0.4), Color.white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 2.0
                            )
                            .frame(width: platterSize * 1.05, height: platterSize * 1.05)

                        RecordView(size: platterSize, animated: animated)
                            .shadow(color: .black.opacity(0.65), radius: 28, y: 12)

                        // Precision Metallic Tonearm Tracking Song Progress
                        ZStack {
                            Circle()
                                .fill(RadialGradient(colors: [Color(white: 0.92), Color(white: 0.45)], center: .center, startRadius: 0, endRadius: platterSize * 0.07))
                                .frame(width: platterSize * 0.14, height: platterSize * 0.14)
                                .shadow(color: .black.opacity(0.5), radius: 6)

                            Capsule()
                                .fill(LinearGradient(colors: [Color.white, Color(white: 0.68)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(4, platterSize * 0.022), height: platterSize * 0.52)
                                .offset(y: platterSize * 0.25)

                            RoundedRectangle(cornerRadius: 3)
                                .fill(accent)
                                .frame(width: max(8, platterSize * 0.042), height: max(14, platterSize * 0.075))
                                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.white.opacity(0.6), lineWidth: 0.8))
                                .offset(y: platterSize * 0.52)
                        }
                        .rotationEffect(.degrees(armAngle), anchor: .top)
                        .offset(x: platterSize * 0.44, y: -platterSize * 0.42)
                        .animation(.spring(response: 0.8, dampingFraction: 0.78), value: np.isPlaying)
                    }

                    // Right Side: Floating Full-Height Synced Lyrics beside Turntable
                    VStack(alignment: .leading, spacing: 18) {
                        if !prev.isEmpty {
                            Text(prev)
                                .font(.system(size: max(15, sz.height * 0.024) * CGFloat(s.scale), weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.35))
                                .lineLimit(2)
                        }

                        Text(cur)
                            .font(.system(size: max(26, min(52, sz.height * 0.056)) * CGFloat(s.scale), weight: .black, design: .rounded))
                            .foregroundStyle(Color.white)
                            .shadow(color: Color.black.opacity(0.85), radius: 8, y: 3)
                            .shadow(color: accent.opacity(0.70), radius: 20)
                            .id(index)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .offset(y: 12)),
                                removal: .opacity.combined(with: .offset(y: -12))
                            ))

                        if !next.isEmpty {
                            Text(next)
                                .font(.system(size: max(15, sz.height * 0.024) * CGFloat(s.scale), weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.42))
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: sz.width * 0.42, alignment: .leading)
                }
                .frame(width: sz.width * 0.88, height: sz.height)
                .position(x: sz.width / 2, y: sz.height / 2)
            }
            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: index)
        }
    }
}

// MARK: - Fullscreen Animated Living Artwork Theme View

struct LockScreenFullscreenArtworkThemeView: View {
    let artwork: NSImage?
    let colors: [Color]
    let tint: Color
    var t: Double = Date().timeIntervalSinceReferenceDate
    var animated: Bool = true
    @ObservedObject var np: NowPlaying = NowPlaying.shared

    var body: some View {
        GeometryReader { geo in
            let sz = geo.size
            let snap = AudioReactor.shared.snapshot()
            let pulse = snap.active ? (snap.transient * 0.85 + snap.low * 0.45) : (0.5 + 0.5 * sin(t * 3.0))
            let bump = CGFloat(min(0.06, 0.045 * pulse))

            // 2.5D Cinematic camera coordinates
            let panX = CGFloat(sin(t * 0.16)) * 28.0
            let panY = CGFloat(cos(t * 0.12)) * 18.0
            let camScale = 1.08 + 0.035 * CGFloat(sin(t * 0.22)) + bump * 1.8
            let pitchDeg = sin(t * 0.18) * 3.2
            let yawDeg = cos(t * 0.14) * 3.8

            let artToRender = artwork ?? placeholderArt(colors)

            ZStack {
                Color.black

                // 1. Atmospheric Diffuse Color Halo
                Image(nsImage: artToRender)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: sz.width, height: sz.height)
                    .blur(radius: 80)
                    .saturation(1.75)
                    .scaleEffect(1.25)
                    .opacity(0.65)

                // 2. Full-Bleed 2.5D Living Artwork
                Image(nsImage: artToRender)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: sz.width, height: sz.height)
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

                // 3. Expanding Acoustic Shockwave Ripples on beat
                if pulse > 0.25 {
                    ForEach(0..<2, id: \.self) { ring in
                        let ringAge = (t * 1.1 + Double(ring) * 0.5).truncatingRemainder(dividingBy: 1.0)
                        let ringR = min(sz.width, sz.height) * 0.35 + CGFloat(ringAge) * (min(sz.width, sz.height) * 0.45)
                        Circle()
                            .stroke(
                                tint.opacity(max(0, 1.0 - ringAge) * 0.45),
                                lineWidth: 1.8
                            )
                            .frame(width: ringR * 2, height: ringR * 2)
                            .scaleEffect(1.0 + bump)
                    }
                }

                // 5. Floating Cosmic Stardust Embers Mapped to Album Palette
                Canvas { c, canvasSize in
                    for i in 0..<36 {
                        let id = Double(i)
                        let spd = 0.22 + 0.18 * Double((i * 13) % 10) / 10.0
                        let x = (sin(t * spd + id * 1.7) * 0.46 + 0.5) * canvasSize.width
                        let y = (cos(t * spd * 0.8 + id * 2.3) * 0.44 + 0.5) * canvasSize.height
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
                        .init(color: Color.black.opacity(0.35), location: 0.72),
                        .init(color: Color.black.opacity(0.75), location: 1.0)
                    ],
                    center: .center,
                    startRadius: min(sz.width, sz.height) * 0.30,
                    endRadius: max(sz.width, sz.height) * 0.75
                )

                // 7. Minimalist Track Metadata HUD with 16-bar Audio Spectrum (Bottom-Left)
                VStack {
                    Spacer()
                    HStack(alignment: .bottom, spacing: 20) {
                        VStack(alignment: .leading, spacing: 6) {
                            if let title = np.track?.title, !title.isEmpty {
                                Text(title)
                                    .font(.system(size: min(34, sz.height * 0.048), weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .shadow(color: Color.black.opacity(0.90), radius: 6, x: 0, y: 2)
                                    .shadow(color: tint.opacity(0.55), radius: 18)
                            }
                            if let artist = np.track?.artist, !artist.isEmpty {
                                Text(artist)
                                    .font(.system(size: min(18, sz.height * 0.026), weight: .medium, design: .default))
                                    .foregroundStyle(Color.white.opacity(0.85))
                                    .shadow(color: Color.black.opacity(0.80), radius: 4, x: 0, y: 1)
                            }
                            if let album = np.track?.album, !album.isEmpty {
                                Text(album.uppercased())
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .tracking(2.5)
                                    .foregroundStyle(tint.opacity(0.95))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.black.opacity(0.55), in: Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 0.8))
                            }
                        }

                        Spacer()

                        // 16-Bar Real-Time Audio Spectrum Visualizer
                        HStack(alignment: .bottom, spacing: 3.5) {
                            ForEach(0..<16, id: \.self) { bar in
                                let barHeight: CGFloat = {
                                    let base = sin(t * 3.5 + Double(bar) * 0.45) * 0.5 + 0.5
                                    let audioFactor: Double = {
                                        if snap.active {
                                            if bar < 4 { return Double(snap.low) * 1.2 }
                                            else if bar < 11 { return Double(snap.mid) * 1.0 }
                                            else { return Double(snap.high) * 0.9 }
                                        }
                                        return 0.35
                                    }()
                                    let val = min(1.0, max(0.10, base * 0.35 + audioFactor * 0.75))
                                    return CGFloat(val) * 44.0 + 4.0
                                }()

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(
                                        LinearGradient(
                                            colors: [tint, Color.white],
                                            startPoint: .bottom,
                                            endPoint: .top
                                        )
                                    )
                                    .frame(width: 4.5, height: barHeight)
                                    .shadow(color: tint.opacity(0.7), radius: 4)
                            }
                        }
                        .padding(.trailing, 10)
                        .padding(.bottom, 6)
                    }
                    .padding(.horizontal, max(sz.width * 0.06, 36))
                    .padding(.bottom, max(sz.height * 0.08, 48))
                }
            }
            .frame(width: sz.width, height: sz.height)
            .clipped()
        }
        .ignoresSafeArea()
    }
}
