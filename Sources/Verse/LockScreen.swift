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

/// Lock Screen integration matching Needle:
/// Displays an interactive record player, artwork, or live lyrics under the macOS lock screen clock.
@MainActor
final class LockScreenController: ObservableObject {
    static let shared = LockScreenController()

    @Published var isLocked: Bool = false
    @Published var isPreviewing: Bool = false
    @Published var mode: LockDisplayMode = .record

    private var lockPanel: NSPanel?
    private var bag = Set<AnyCancellable>()
    private var lockReorderTimer: Timer?
    private var heartbeatTimer: Timer?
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
            .sink { [weak self] _ in self?.updatePanelVisibility() }
            .store(in: &bag)

        NowPlaying.shared.$isPlaying
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updatePanelVisibility() }
            .store(in: &bag)

        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updatePanelVisibility() }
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
        wnc.addObserver(self, selector: #selector(handleScreensDidSleep(_:)),
                        name: NSWorkspace.screensDidSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(handleScreensDidWake(_:)),
                        name: NSWorkspace.screensDidWakeNotification, object: nil)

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
                } else if self.isLocked && self.shouldShow {
                    self.lockPanel?.orderFrontRegardless()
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
        } else {
            updatePanelVisibility()
            lockPanel?.orderFrontRegardless()
        }
    }

    @objc func handleScreensDidSleep(_ notification: Notification? = nil) {
        // Display asleep during lock
    }

    @objc func handleScreensDidWake(_ notification: Notification? = nil) {
        if Self.isSystemLocked || isLocked {
            handleScreenLocked()
        }
    }

    @objc func handleScreenLockedNotification(_ notification: Notification? = nil) {
        handleScreenLocked()
    }

    @objc func handleScreenUnlockedNotification(_ notification: Notification? = nil) {
        handleScreenUnlocked()
    }

    func handleScreenLocked() {
        guard !isLocked else {
            updatePanelVisibility()
            lockPanel?.orderFrontRegardless()
            return
        }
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

        // Rapid burst of re-assertions to stay in front of loginwindow/screensaver layer
        for delay in [0.03, 0.1, 0.25, 0.5, 0.9, 1.4, 2.0, 3.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self, self.isLocked else { return }
                self.updatePanelVisibility()
                self.lockPanel?.orderFrontRegardless()
            }
        }

        let t = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                if !Self.isSystemLocked && self.isLocked {
                    self.handleScreenUnlocked()
                    return
                }
                guard self.isLocked else { return }
                self.lockPanel?.orderFrontRegardless()
            }
        }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        lockReorderTimer = t
    }

    private func stopLockReorderTimer() {
        lockReorderTimer?.invalidate()
        lockReorderTimer = nil
    }

    func lockScreenImmediately() {
        // Prepare panel state immediately before display server transitions
        handleScreenLocked()

        // Try SACLockScreenImmediate dynamically from login.framework
        if let handle = dlopen("/System/Library/PrivateFrameworks/login.framework/Versions/Current/login", RTLD_LAZY) {
            defer { dlclose(handle) }
            typealias LockFunc = @convention(c) () -> Int32
            if let sym = dlsym(handle, "SACLockScreenImmediate") {
                let fn = unsafeBitCast(sym, to: LockFunc.self)
                _ = fn()
                return
            }
        }
        // Fallback: keystroke Command-Control-Q via System Events
        let script = "tell application \"System Events\" to keystroke \"q\" using {command down, control down}"
        NSAppleScript(source: script)?.executeAndReturnError(nil)
    }

    func togglePreview() {
        isPreviewing.toggle()
        updatePanelVisibility()
    }

    var shouldShow: Bool {
        let enabled = UserDefaults.standard.object(forKey: "lockScreenEnabled") as? Bool ?? true
        return enabled && (isLocked || isPreviewing)
    }

    func updatePanelVisibility() {
        guard shouldShow else {
            lockPanel?.orderOut(nil)
            return
        }

        // Target primary display (origin == .zero has the lock screen clock and login UI)
        guard let screen = NSScreen.screens.first(where: { $0.frame.origin == .zero })
                ?? NSScreen.main
                ?? NSScreen.screens.first else { return }

        // Window level specifically tailored for screenSaver / lock screen surface: level 1001
        let targetLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) + 1)

        if lockPanel == nil {
            let p = NSPanel(
                contentRect: .zero,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            // CRITICAL: WindowServer permission to show at loginwindow/lockscreen
            p.canBecomeVisibleWithoutLogin = true
            p.level = targetLevel
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
            p.sharingType = .none
            p.hidesOnDeactivate = false
            p.canHide = false
            p.isMovable = false
            p.isMovableByWindowBackground = false
            p.isReleasedWhenClosed = false
            p.isExcludedFromWindowsMenu = true
            p.ignoresMouseEvents = false

            let host = NSHostingView(rootView: LockScreenPlayerView())
            p.contentView = host
            lockPanel = p
        } else {
            lockPanel?.canBecomeVisibleWithoutLogin = true
            lockPanel?.level = targetLevel
        }

        let sf = screen.frame
        let w: CGFloat = 380
        let h: CGFloat = 460
        // Positioned neatly between the lock screen clock and user login avatar
        let y = max(80, sf.midY - h / 2 + 25)
        let frame = NSRect(x: sf.midX - w / 2, y: y, width: w, height: h)

        lockPanel?.setFrame(frame, display: true)
        lockPanel?.orderFrontRegardless()
    }

    func cycleMode() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            switch mode {
            case .record: mode = .artwork
            case .artwork: mode = .lyrics
            case .lyrics: mode = .record
            }
        }
    }
}

/// Interactive Lock Screen view: clicking flips between Vinyl, Artwork, and Synced Lyrics.
struct LockScreenPlayerView: View {
    @ObservedObject var lock = LockScreenController.shared
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared

    var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        VStack(spacing: 12) {
            // Top Bar: Preview pill & Mode Switcher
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

            // Center Interactive Content (Vinyl Turntable, Art, or Lyrics)
            ZStack {
                switch lock.mode {
                case .record:
                    VStack(spacing: 10) {
                        ZStack {
                            // Frosted glass turntable deck
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .fill(Color.black.opacity(0.45))
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                )
                                .frame(width: 280, height: 250)

                            // Spinning Vinyl
                            RecordView(size: 215)
                                .shadow(color: .black.opacity(0.4), radius: 12, y: 6)

                            // Tactile Tonearm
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
                        Text("Tap to view synced lyrics")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .transition(.scale(scale: 0.94).combined(with: .opacity))

                case .lyrics:
                    VStack(spacing: 10) {
                        TimelineView(.periodic(from: .now, by: np.isPlaying ? 0.15 : 2.0)) { ctx in
                            let pos = np.position(at: ctx.date) + lyrics.totalOffset
                            if case .synced(let lines) = lyrics.state {
                                let idx = lineIndex(lines, pos)
                                VStack(spacing: 10) {
                                    if idx >= 0, idx < lines.count {
                                        Text(lines[idx].text)
                                            .font(.system(size: 20, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .multilineTextAlignment(.center)
                                            .shadow(color: tint.opacity(0.7), radius: 10)
                                    }
                                    if idx + 1 < lines.count {
                                        Text(lines[idx + 1].text)
                                            .font(.system(size: 14, weight: .medium, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.4))
                                            .multilineTextAlignment(.center)
                                    }
                                }
                                .padding(24)
                                .frame(width: 310, height: 240)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
                            } else {
                                VStack(spacing: 8) {
                                    Image(systemName: "music.note")
                                        .font(.system(size: 34))
                                        .foregroundStyle(tint)
                                    Text("Enjoying the music...")
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                .frame(width: 310, height: 240)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 1))
                            }
                        }
                        Text("Tap to view vinyl turntable")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                lock.cycleMode()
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
                Button { np.command("previous track") } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .buttonStyle(.plain)

                Button { np.command("playpause") } label: {
                    Image(systemName: np.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(tint.opacity(0.85), in: Circle())
                        .shadow(color: tint.opacity(0.5), radius: 8)
                }
                .buttonStyle(.plain)

                Button { np.command("next track") } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.85))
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
