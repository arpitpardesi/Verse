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

final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        return true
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

/// Lock Screen integration matching Needle:
/// Displays a live, animated, interactive record player, album artwork, or Cotodama kinetic lyrics
/// directly on the macOS lock screen under the system clock.
@MainActor
final class LockScreenController: ObservableObject {
    static let shared = LockScreenController()

    @Published var isLocked: Bool = false
    @Published var isPreviewing: Bool = false
    @Published var mode: LockDisplayMode = .record

    private var lockPanel: NSPanel?
    private var bag = Set<AnyCancellable>()
    private var heartbeatTimer: Timer?
    private var lockReorderTimer: Timer?
    private var notifyTokens: [Int32] = []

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
        let savedStyle = UserDefaults.standard.string(forKey: "lockScreenStyle") ?? "turntable"
        self.mode = LockDisplayMode(rawValue: savedStyle) ?? .record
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
        // 1. Native Darwin LibNotify C dispatch directly onto main queue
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

        // 2. Distributed notifications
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

        // 3. Workspace Console Session changes
        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(handleWorkspaceSessionResignActive(_:)),
                        name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        wnc.addObserver(self, selector: #selector(handleWorkspaceSessionBecomeActive(_:)),
                        name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)

        // 4. Continuous heartbeat timer to guarantee transitions are never missed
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
        // Wallpaper is no longer modified or overridden, keeping user's dynamic Aerials pristine
    }

    func togglePreview() {
        isPreviewing.toggle()
        updatePanelVisibility()
    }

    // MARK: - Interactive Overlay Panel (FirstClick Enabled)

    private var primaryScreen: NSScreen? {
        NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main ?? NSScreen.screens.first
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

            let host = FirstClickHostingView(rootView: LockScreenPlayerView())
            p.contentView = host
            lockPanel = p
        } else {
            lockPanel?.canBecomeVisibleWithoutLogin = true
            lockPanel?.level = targetLevel
            lockPanel?.isMovable = isPreviewing
            lockPanel?.isMovableByWindowBackground = isPreviewing
        }

        let sf = screen.frame
        let w: CGFloat = 380
        let h: CGFloat = 470
        // Positioned in the sweet spot under the macOS lock screen clock (46% from top)
        let centerYFromBottom = sf.height * (1.0 - 0.46)
        let y = max(80, centerYFromBottom - h / 2)
        let frame = NSRect(x: sf.midX - w / 2, y: y, width: w, height: h)

        lockPanel?.setFrame(frame, display: true)
        lockPanel?.orderFrontRegardless()
        if isLocked, let panel = lockPanel {
            SkyLightManager.shared.adopt(panel)
        }
    }

    func cycleMode() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            switch mode {
            case .record: mode = .artwork
            case .artwork: mode = .lyrics
            case .lyrics: mode = .record
            }
        }
        UserDefaults.standard.set(mode.rawValue, forKey: "lockScreenStyle")
        updatePanelVisibility()
    }
}

// MARK: - Interactive Overlay Player (FirstClick Enabled with COTODAMA Lyric Sync)

struct LockScreenPlayerView: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        VStack(spacing: 12) {
            // Top Bar: Mode Switcher & Dismiss (when previewing)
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

                // Mode picker capsules
                HStack(spacing: 4) {
                    ForEach(LockScreenController.LockDisplayMode.allCases, id: \.self) { m in
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                                lock.mode = m
                            }
                            UserDefaults.standard.set(m.rawValue, forKey: "lockScreenStyle")
                        } label: {
                            Image(systemName: m.icon)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(lock.mode == m ? .white : .white.opacity(0.5))
                                .frame(width: 28, height: 28)
                                .background(lock.mode == m ? tint.opacity(0.75) : Color.white.opacity(0.06), in: Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 0.8))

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

            // Center Interactive Content (Vinyl Turntable, Art, or COTODAMA Lyrics Engine)
            Button {
                lock.cycleMode()
            } label: {
                ZStack {
                    switch lock.mode {
                    case .record:
                        VStack(spacing: 10) {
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
                                    .frame(width: 280, height: 250)

                                // Spinning Vinyl Record (synced to audio timeline)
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
                            .frame(width: 280, height: 250)
                            .shadow(color: .black.opacity(0.45), radius: 24, y: 12)

                            Text("Tap to view artwork")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .transition(.scale(scale: 0.94).combined(with: .opacity))

                    case .artwork:
                        VStack(spacing: 10) {
                            CoverView(art: np.artwork, size: 240, radius: 24)
                                .shadow(color: tint.opacity(0.4), radius: 24, y: 8)
                                .shadow(color: .black.opacity(0.4), radius: 14, y: 6)
                            Text("Tap to view Cotodama lyrics")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .transition(.scale(scale: 0.94).combined(with: .opacity))

                    case .lyrics:
                        VStack(spacing: 10) {
                            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !np.isPlaying)) { ctx in
                                let pos = np.position(at: ctx.date) + lyrics.totalOffset
                                let style = LStyle(
                                    font: "rounded",
                                    scale: 0.68,
                                    align: .center,
                                    upper: false,
                                    accent: tint,
                                    colors: np.colors.isEmpty ? [tint, .blue, .purple] : np.colors
                                )

                                ZStack {
                                    // Ambient Cotodama motion background
                                    CotodamaEngineBackground(
                                        tint: tint,
                                        secondary: np.colors.count > 1 ? np.colors[1] : .blue,
                                        animated: np.isPlaying
                                    )
                                    .opacity(0.35)
                                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

                                    // Full Cotodama Lyric Sync Engine with dynamic mood adaptation
                                    if case .synced(let lines) = lyrics.state, !lines.isEmpty {
                                        let idx = lineIndex(lines, pos)
                                        CotodamaEngineView(
                                            lines: lines,
                                            index: idx,
                                            pos: pos,
                                            accent: tint,
                                            animated: np.isPlaying,
                                            s: style
                                        )
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                    } else {
                                        // Instrumental or preparing: Geometric Visualizer with radar & waveform
                                        CotodamaGeometricVisualizer(
                                            tint: tint,
                                            secondary: np.colors.count > 1 ? np.colors[1] : .blue,
                                            animated: np.isPlaying,
                                            standalone: false
                                        )
                                        .padding(12)
                                    }
                                }
                                .frame(width: 320, height: 250)
                                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .stroke(
                                            LinearGradient(
                                                colors: [Color.white.opacity(0.24), tint.opacity(0.35), Color.white.opacity(0.08)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 1
                                        )
                                )
                                .shadow(color: tint.opacity(0.35), radius: 18, y: 6)
                                .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
                            }

                            Text("Tap to view vinyl turntable")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                    }
                }
                .contentShape(Rectangle())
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

            // Playback controls with FirstClick responsive areas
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
