import SwiftUI
import ServiceManagement

enum SettingsTab: String, CaseIterable, Identifiable {
    case general, themes, art, glow, island, lockScreen, wallpapers, typing, diary, about
    var id: String { rawValue }
    var title: String {
        switch self {
        case .general: return "General"
        case .themes: return "Lyric Themes"
        case .art: return "Album Art"
        case .glow: return "Beat Glow"
        case .island: return "Island"
        case .lockScreen: return "Lock Screen"
        case .wallpapers: return "Wallpapers"
        case .typing: return "Typing Buddy"
        case .diary: return "Diary"
        case .about: return "About"
        }
    }
    var icon: String {
        switch self {
        case .general: return "gearshape"
        case .themes: return "textformat"
        case .art: return "photo.on.rectangle.angled"
        case .glow: return "sparkles"
        case .island: return "capsule"
        case .lockScreen: return "lock.display"
        case .wallpapers: return "paintbrush.pointed"
        case .typing: return "keyboard"
        case .diary: return "chart.bar"
        case .about: return "info.circle"
        }
    }
}

struct SettingsView: View {
    @State private var tab: SettingsTab? = .general

    var body: some View {
        NavigationSplitView {
            List(SettingsTab.allCases, selection: $tab) { t in
                Label(t.title, systemImage: t.icon).tag(t)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 180, max: 200)
        } detail: {
            switch tab ?? .general {
            case .general: GeneralTab()
            case .themes: ThemesTab()
            case .art: ArtTab()
            case .glow: GlowTab()
            case .island: IslandTab()
            case .lockScreen: LockScreenTab()
            case .wallpapers: WallpapersTab()
            case .typing: TypingTab()
            case .diary: DiaryView()
            case .about: AboutTab()
            }
        }
        .frame(width: 780, height: 600)
    }
}

struct GeneralTab: View {
    @AppStorage(K.mode) private var mode = "island"
    @AppStorage(K.glow) private var glow = false
    @AppStorage(K.glowStyle) private var glowStyle = "rim"
    @AppStorage(K.glowWidth) private var glowWidth = 6.0
    @AppStorage(K.record) private var record = false
    @AppStorage(K.recordStyle) private var recordStyle = "turntable"
    @AppStorage("keepScreenAwake") private var keepScreenAwake = true
    @State private var login = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section("Display") {
                Picker("View", selection: $mode) {
                    Text("Island (notch)").tag("island")
                    Text("Lyrics window").tag("lyrics")
                    Text("Full screen").tag("fullscreen")
                    Text("Desktop lyrics").tag("desktop")
                    Text("Hidden").tag("hidden")
                }
                Toggle("Launch at login", isOn: $login)
                    .onChange(of: login) { _, on in
                        if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                    }
                Toggle("Keep screen awake while lyrics play", isOn: $keepScreenAwake)
                    .onChange(of: keepScreenAwake) { _, _ in
                        ScreenWakeManager.shared.evaluate()
                    }
            }
            Section("Desktop extras") {
                Toggle("Edge glow (cover-coloured light around the screen)", isOn: $glow)
                if glow {
                    Picker("Glow style", selection: $glowStyle) {
                        Text("Border Glow (Atmospheric)").tag("border")
                        Text("Orbital Beam (Needle wave)").tag("rim")
                        Text("Spectrum Bars").tag("spectrum")
                        Text("Corner Flares").tag("corners")
                        Text("Aurora Borealis").tag("aurora")
                        Text("Laser Pulse").tag("laser")
                        Text("Plasma Flow").tag("plasma")
                        Text("Cosmic Embers").tag("stardust")
                    }
                    HStack {
                        Text("Glow thickness")
                        Slider(value: $glowWidth, in: 1...30, step: 1)
                        Text("\(Int(glowWidth)) pt").monospacedDigit().frame(width: 45)
                    }
                }
                Toggle("Record widget on desktop", isOn: $record)
                if record {
                    Picker("Widget style", selection: $recordStyle) {
                        Text("Turntable").tag("turntable")
                        Text("Record sleeve").tag("sleeve")
                        Text("Aura cover").tag("aura")
                    }
                }
            }
            Section("Tools") {
                Button("Copy lyric card of the current line") { Sharing.copyCard() }
                Button("Set wallpaper from album colours") { Sharing.setWallpaper() }
            }
            Section("Software Updates (OTA)") {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Verse v\(UpdateManager.shared.currentVersion)")
                            .font(.system(size: 13, weight: .semibold))
                        if case .updateAvailable(let rel, _) = UpdateManager.shared.status {
                            Text("Update Available: \(rel.tag_name)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.pink)
                        } else {
                            Text("Zero-friction Over-The-Air releases from GitHub")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Check Now") {
                        UpdateManager.shared.checkForUpdates()
                    }
                    .controlSize(.small)
                }
                Toggle("Automatically check for updates", isOn: Binding(
                    get: { UpdateManager.shared.autoCheck },
                    set: { UpdateManager.shared.autoCheck = $0 }
                ))
            }
        }
        .formStyle(.grouped)
    }
}

struct ThemeTile: View {
    let theme: LyricTheme
    let selected: Bool
    static let sample = [
        LyricLine(id: 0, time: 0, text: "Somewhere only we know"),
        LyricLine(id: 1, time: 4, text: "This could be the end"),
        LyricLine(id: 2, time: 8, text: "Of everything we've been")
    ]
    var body: some View {
        ZStack {
            ThemeBackground(theme: theme, setting: "auto", colors: [.purple, .blue, .pink], art: nil, animated: false)
            SyncedLyrics(theme: theme, lines: Self.sample, index: 1, pos: 6, s: LStyle(scale: 0.3), animated: false)
                .foregroundStyle(.white)
        }
        .frame(height: 96)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(selected ? Color.accentColor : Color.white.opacity(0.1), lineWidth: selected ? 3 : 1))
        .overlay(alignment: .bottomLeading) {
            Text(theme.title).font(.caption2.bold()).foregroundStyle(.white).padding(7)
        }
        .contentShape(Rectangle())
    }
}

struct ThemesTab: View {
    @AppStorage(K.theme) private var theme = LyricTheme.bigWord.rawValue
    @AppStorage(K.background) private var bg = "auto"
    @AppStorage(K.font) private var font = "rounded"
    @AppStorage(K.align) private var align = "center"
    @AppStorage(K.accent) private var accent = "cover"
    @AppStorage(K.upper) private var upper = false
    @AppStorage(K.scale) private var scale = 1.0
    @AppStorage(K.scatter) private var scatter = 0.5
    @AppStorage(K.lean) private var lean = 0.5
    @AppStorage("globalOffset") private var globalOffset = 0.0

    var body: some View {
        Form {
            Section("Theme") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                    ForEach(LyricTheme.allCases) { th in
                        ThemeTile(theme: th, selected: theme == th.rawValue).onTapGesture { theme = th.rawValue }
                    }
                }
                .padding(.vertical, 4)
            }
            Section("Style") {
                Picker("Background", selection: $bg) {
                    Text("Theme default").tag("auto"); Text("Black").tag("black")
                    Text("Blurred cover").tag("cover"); Text("Glass").tag("glass")
                }
                Picker("Font", selection: $font) {
                    Text("Rounded").tag("rounded"); Text("Serif").tag("serif")
                    Text("Mono").tag("mono"); Text("System").tag("default")
                }
                Picker("Alignment", selection: $align) { Text("Center").tag("center"); Text("Left").tag("left") }
                Picker("Accent", selection: $accent) {
                    Text("From album art").tag("cover"); Text("Pink").tag("pink"); Text("Cyan").tag("cyan")
                    Text("Green").tag("green"); Text("Orange").tag("orange"); Text("White").tag("white")
                }
                Toggle("UPPERCASE", isOn: $upper)
                HStack { Text("Text size"); Slider(value: $scale, in: 0.6...1.6) }
                HStack { Text("Scatter"); Slider(value: $scatter, in: 0...1) }
                HStack { Text("Lean"); Slider(value: $lean, in: 0...1) }
            }
            Section("Sync") {
                HStack {
                    Text("Global lyrics delay")
                    Slider(value: $globalOffset, in: -5...5, step: 0.1)
                    Text(String(format: "%+.1fs", globalOffset)).monospacedDigit().frame(width: 52)
                }
                Text("Applies to every song. Use it for Bluetooth headphones or if all lyrics are early/late.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct ArtTab: View {
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.artLyrics) private var artOn = true
    @AppStorage(K.artIsland) private var artIsland = true
    @AppStorage(K.artEffect) private var effect = "aura"
    @AppStorage(K.artDim) private var dim = 0.45
    @AppStorage(K.animateCover) private var animateCover = true

    var body: some View {
        let art = np.artwork ?? placeholderArt(np.colors)
        Form {
            Section("Album cover motion") {
                Toggle("Animate album art itself (Living Cover)", isOn: $animateCover)
                Text("Brings album covers to life with subtle 3D gyroscopic tilt, holographic lacquer sheen sweeps, and audio-reactive bass breathing on lock screen and desktop.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Show album art") {
                Toggle("Behind the lyrics (window and full screen)", isOn: $artOn)
                Toggle("Behind the expanded island", isOn: $artIsland)
            }
            Section("Background effect") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                    ForEach(ArtEffect.allCases) { e in
                        ZStack {
                            Color.black
                            ArtBackground(art: art, colors: np.colors, effect: e.rawValue, dim: dim, animated: false)
                        }
                        .frame(height: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(effect == e.rawValue ? Color.accentColor : Color.white.opacity(0.1),
                                    lineWidth: effect == e.rawValue ? 3 : 1))
                        .overlay(alignment: .bottomLeading) {
                            Text(e.title).font(.caption2.bold()).foregroundStyle(.white).padding(7)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { effect = e.rawValue }
                    }
                }
                .padding(.vertical, 4)
                HStack { Text("Darkness"); Slider(value: $dim, in: 0.1...0.9) }
                Text(np.artwork == nil ? "Previews use a sample cover until a song is playing." : "Previews use the current cover.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .disabled(!artOn && !artIsland)
        }
        .formStyle(.grouped)
    }
}

struct IslandTab: View {
    @AppStorage(K.shape) private var shape = "classic"
    @AppStorage(K.hover) private var hover = true
    @AppStorage(K.city) private var city = ""
    @AppStorage(K.unit) private var unit = "c"

    var body: some View {
        Form {
            Section("Island") {
                Picker("Shape", selection: $shape) {
                    Text("Notch (attached to top)").tag("classic")
                    Text("Floating pill").tag("floating")
                }
                Toggle("Expand when the mouse hovers over it", isOn: $hover)
            }
            Section("Weather (free, via Open-Meteo)") {
                TextField("City, e.g. Indore", text: $city)
                Picker("Units", selection: $unit) { Text("°C").tag("c"); Text("°F").tag("f") }
                    .pickerStyle(.segmented)
            }
        }
        .formStyle(.grouped)
    }
}

struct LockScreenTab: View {
    @AppStorage("lockScreenEnabled") private var lockScreenEnabled = true
    @AppStorage("lockScreenArt") private var lockScreenArt = true
    @AppStorage("lockScreenLayout") private var lockScreenLayout = "fullscreen"
    @AppStorage("lockScreenTheme") private var lockScreenTheme = "stars"
    @AppStorage("lockScreenEdgeLight") private var lockScreenEdgeLight = true
    @AppStorage("lockScreenEdgeStyle") private var lockScreenEdgeStyle = "rim"
    @AppStorage("lockScreenEdgeColor") private var lockScreenEdgeColor = "artwork"
    @AppStorage("lockScreenEdgeIntensity") private var lockScreenEdgeIntensity = 0.85
    @AppStorage("lockScreenBackground") private var lockScreenBackground = "cinematicClock"
    @AppStorage("artEffect") private var artEffect = "cinematic"
    @ObservedObject private var lock = LockScreenController.shared
    @ObservedObject private var faceUnlock = FaceUnlockManager.shared
    @State private var passwordInput: String = ""

    var body: some View {
        Form {
            Section("Lock Screen Player") {
                Toggle("Show album player on Lock Screen", isOn: $lockScreenEnabled)
                if lockScreenEnabled {
                    Toggle("Show Album Art on Lock Screen", isOn: $lockScreenArt)
                        .onChange(of: lockScreenArt) { _, _ in
                            lock.syncWallpaperState()
                        }
                    Picker("Layout Mode", selection: $lockScreenLayout) {
                        Text("Full Screen (Immersive Canvas)").tag("fullscreen")
                        Text("Compact Card (Center Widget)").tag("compact")
                    }
                    .onChange(of: lockScreenLayout) { _, val in
                        if let lay = LockScreenController.LockLayout(rawValue: val) {
                            lock.layout = lay
                            lock.updatePanelVisibility()
                        }
                    }

                    Picker("Lyric Theme", selection: $lockScreenTheme) {
                        ForEach(LockScreenController.LockTheme.allCases) { th in
                            Text(th.title).tag(th.rawValue)
                        }
                    }
                    .onChange(of: lockScreenTheme) { _, val in
                        if let th = LockScreenController.LockTheme(rawValue: val) {
                            lock.theme = th
                        }
                    }

                    Toggle("Show Edge Light on Lock Screen", isOn: $lockScreenEdgeLight)
                        .onChange(of: lockScreenEdgeLight) { _, val in
                            lock.edgeLightEnabled = val
                        }

                    if lockScreenEdgeLight {
                        Picker("Edge Glow Style", selection: $lockScreenEdgeStyle) {
                            ForEach(LockScreenController.LockEdgeStyle.allCases) { s in
                                Text(s.title).tag(s.rawValue)
                            }
                        }
                        .onChange(of: lockScreenEdgeStyle) { _, val in
                            if let s = LockScreenController.LockEdgeStyle(rawValue: val) {
                                lock.setEdgeLightStyle(s)
                            }
                        }

                        Picker("Edge Glow Palette", selection: $lockScreenEdgeColor) {
                            ForEach(LockScreenController.LockEdgeColor.allCases) { c in
                                Text(c.title).tag(c.rawValue)
                            }
                        }
                        .onChange(of: lockScreenEdgeColor) { _, val in
                            if let c = LockScreenController.LockEdgeColor(rawValue: val) {
                                lock.setEdgeLightColor(c)
                            }
                        }

                        HStack {
                            Text("Edge Glow Intensity")
                            Slider(value: $lockScreenEdgeIntensity, in: 0.2...1.0)
                                .onChange(of: lockScreenEdgeIntensity) { _, val in
                                    lock.setEdgeLightIntensity(val)
                                }
                            Text("\(Int(lockScreenEdgeIntensity * 100))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 38)
                        }
                    }

                    Picker("Background Style", selection: $lockScreenBackground) {
                        ForEach(LockScreenController.LockScreenBackgroundMode.allCases) { bg in
                            Text(bg.title).tag(bg.rawValue)
                        }
                    }
                    .onChange(of: lockScreenBackground) { _, val in
                        if let bg = LockScreenController.LockScreenBackgroundMode(rawValue: val) {
                            lock.backgroundMode = bg
                            lock.syncWallpaperState()
                        }
                    }

                    if lockScreenBackground == "cinematicClock" || lockScreenBackground == "artwork" {
                        Picker("Album Art Effect", selection: $artEffect) {
                            ForEach(ArtEffect.allCases) { eff in
                                Text(eff.title).tag(eff.rawValue)
                            }
                        }
                        .onChange(of: artEffect) { _, val in
                            if let eff = ArtEffect(rawValue: val) {
                                lock.setArtEffect(eff)
                            }
                        }
                    }

                    Text("Tip: You can also switch themes, toggle edge light, and toggle fullscreen live directly on the lock screen using the floating controls.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Button {
                                lock.togglePreview()
                            } label: {
                                Label(lock.isPreviewing ? "Dismiss Desktop Preview" : "Preview on Desktop",
                                      systemImage: lock.isPreviewing ? "eye.slash" : "macwindow")
                            }
                            .buttonStyle(.bordered)

                            Button {
                                lock.restoreOriginalWallpaper()
                            } label: {
                                Label("Restore Wallpaper", systemImage: "arrow.counterclockwise")
                            }
                            .buttonStyle(.bordered)
                            .help("Restores default macOS desktop/lock screen wallpaper")

                            Button {
                                lock.lockScreenImmediately()
                            } label: {
                                Label("Lock Mac to Test (⌃⌘Q)", systemImage: "lock.fill")
                            }
                            .buttonStyle(.borderedProminent)
                        }

                        if lock.isPreviewing {
                            Text("Preview is currently open on your desktop. Click 'Dismiss Desktop Preview' to close it, or click 'Lock Mac to Test' to view it on your lock screen.")
                                .font(.caption)
                                .foregroundStyle(Color.accentColor)
                        } else {
                            Text("Click 'Preview on Desktop' to interact with the full-screen canvas right now, or 'Lock Mac to Test' to lock your Mac and see it live.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 4)
                }
            }

            Section("Needle Desktop Turntable") {
                Toggle("Show rotating vinyl player on Desktop (Needle style)", isOn: Binding(
                    get: { UserDefaults.standard.bool(forKey: K.record) },
                    set: {
                        UserDefaults.standard.set($0, forKey: K.record)
                        NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: nil)
                    }
                ))
                Text("Pins an interactive tactile turntable with spinning vinyl and swinging tonearm directly to your desktop wallpaper.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Face Unlock (Beta)") {
                Toggle("Enable Face Unlock via FaceTime Camera", isOn: $faceUnlock.isEnabled)

                HStack {
                    Text("Status:")
                    Spacer()
                    Text(faceUnlock.statusText)
                        .foregroundStyle(faceUnlock.isEnabled ? Color.accentColor : Color.secondary)
                }

                if faceUnlock.isEnabled {
                    if faceUnlock.hasSavedPassword {
                        HStack {
                            Label("Password saved securely in Keychain", systemImage: "checkmark.shield.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            Spacer()
                            Button("Remove", role: .destructive) {
                                faceUnlock.deletePassword()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Set Mac Password for Automatic Unlock:")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            HStack {
                                SecureField("Enter your macOS user password", text: $passwordInput)
                                    .textFieldStyle(.roundedBorder)
                                Button("Save") {
                                    guard !passwordInput.isEmpty else { return }
                                    faceUnlock.savePassword(passwordInput)
                                    passwordInput = ""
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(passwordInput.isEmpty)
                            }
                            Text("Your password never leaves this machine. It is stored exclusively in your local encrypted macOS Keychain and used by Vision framework to unlock upon recognizing your face.")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct WallpapersTab: View {
    var body: some View {
        ScrollView {
            WallpaperGalleryView()
                .padding(20)
        }
    }
}

struct TypingTab: View {
    @ObservedObject private var buddy = TypingBuddy.shared
    @AppStorage("typingBuddyEnabled") private var enabled = false
    @AppStorage("typingBuddySoundpack") private var soundpack = "mechanical"

    var body: some View {
        Form {
            Section("Michael (Typing Buddy)") {
                HStack(spacing: 20) {
                    MichaelKeycapView(size: 72)
                        .padding(.vertical, 8)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Michael counts your typing speed in real time and animates keystroke bounces with mechanical tactile sound effects.")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 16) {
                            HStack(spacing: 4) {
                                Text("Live Speed:")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\(buddy.wpm) WPM")
                                    .font(.caption.bold())
                            }
                            HStack(spacing: 4) {
                                Text("Key Presses:")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\(buddy.totalKeystrokes)")
                                    .font(.caption.bold())
                            }
                        }
                    }
                }

                Toggle("Enable Keyboard Sound Effects & Typing Monitor", isOn: $enabled)
                    .onChange(of: enabled) { _, val in
                        buddy.isEnabled = val
                    }

                if enabled {
                    Picker("Soundpack", selection: $soundpack) {
                        Text("Mechanical Tactile Switch").tag("mechanical")
                        Text("Vintage Typewriter").tag("typewriter")
                        Text("Retro Terminal Click").tag("retro")
                        Text("Silent (Haptic / Animation only)").tag("silent")
                    }
                    .onChange(of: soundpack) { _, val in
                        buddy.soundpack = val
                    }
                }
            }

            Section("Privacy Guarantee") {
                Label("Verse never logs, records, transmits, or stores typed characters. Keystroke timing is counted ephemerally in-memory solely to compute instantaneous WPM.", systemImage: "hand.raised.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct DiaryView: View {
    @ObservedObject var diary = Diary.shared

    func hm(_ s: Double) -> String {
        let m = Int(s) / 60
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m"
    }

    func stat(_ label: String, _ v: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(hm(v)).font(.title.bold())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(14)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }

    func section(_ title: String, _ rows: [(String, Double)]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            if rows.isEmpty { Text("Play some music and it will show up here.").foregroundStyle(.secondary) }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(r.0).lineLimit(1); Spacer(); Text(hm(r.1)).foregroundStyle(.secondary) }
                    ProgressView(value: r.1, total: max(rows.first?.1 ?? 1, 1))
                }
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) { stat("Today", diary.today); stat("This week", diary.week); stat("All time", diary.total) }
                section("Top artists", diary.topArtists(5))
                section("Top songs", diary.topTracks(5))
                Text("Stored only on this Mac in ~/Library/Application Support/Verse.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(20)
        }
    }
}

struct AboutFeatureItem: View {
    let icon: String
    let gradient: [Color]
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AboutTab: View {
    @ObservedObject var power = PowerOptimizer.shared

    private var appIcon: NSImage? {
        if let icon = NSApp.applicationIconImage, icon.isValid, icon.size.width > 32 {
            return icon
        }
        if let path = Bundle.main.path(forResource: "AppIcon", ofType: "icns"),
           let img = NSImage(contentsOfFile: path), img.isValid {
            return img
        }
        if let resURL = Bundle.main.resourceURL?.appendingPathComponent("AppIcon.icns"),
           let img = NSImage(contentsOf: resURL), img.isValid {
            return img
        }
        for rel in ["Resources/AppIcon-1024.png", "Resources/AppIcon.icns", "AppIcon-1024.png"] {
            if FileManager.default.fileExists(atPath: rel), let img = NSImage(contentsOfFile: rel), img.isValid {
                return img
            }
        }
        return NSApp.applicationIconImage
    }

    @ViewBuilder
    private var iconView: some View {
        if let icon = appIcon {
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
                .shadow(color: .black.opacity(0.22), radius: 10, y: 5)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [Color.pink, Color.purple, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "music.note.list")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 84, height: 84)
            .shadow(color: Color.purple.opacity(0.35), radius: 10, y: 5)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                // Header with App Icon, Title & Live Power Badge
                HStack(alignment: .center, spacing: 20) {
                    iconView

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("Verse").font(.system(size: 28, weight: .bold, design: .rounded))
                            Text("v\(UpdateManager.shared.currentVersion)").font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.tint.opacity(0.15), in: Capsule())
                                .foregroundStyle(.tint)
                            Text("Universal").font(.system(size: 11, weight: .medium))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(.quaternary, in: Capsule())
                                .foregroundStyle(.secondary)
                        }

                        Text("Real-time synchronized lyrics, notch player & ambient visualizer for Mac")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)

                        // Live System & Power Indicator
                        HStack(spacing: 12) {
                            HStack(spacing: 5) {
                                Image(systemName: "apple.logo")
                                    .font(.system(size: 11))
                                Text("macOS 14+")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundStyle(.secondary)

                            Text("•").foregroundStyle(.tertiary)

                            HStack(spacing: 5) {
                                Image(systemName: power.isLowPowerMode ? "leaf.fill" : (power.isOnBattery ? "battery.75" : "bolt.fill"))
                                    .font(.system(size: 11))
                                    .foregroundStyle(power.isLowPowerMode ? .yellow : (power.isOnBattery ? .orange : .green))
                                Text(power.isLowPowerMode ? "Low Power (24 FPS)" : (power.isOnBattery ? "Battery \(power.batteryLevel)% (30 FPS)" : "AC Connected (60 FPS)"))
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.top, 2)
                    }
                }

                Divider()

                // Over-The-Air Update Section
                UpdateCardView()

                Divider()

                // Key Features Showcase with Icons
                VStack(alignment: .leading, spacing: 14) {
                    Text("Highlights").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary).textCase(.uppercase)

                    Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 16) {
                        GridRow {
                            AboutFeatureItem(icon: "quote.bubble.fill",
                                             gradient: [.purple, .pink],
                                             title: "Synced Lyrics Engine",
                                             subtitle: "Line-by-line synchronized LRC lyrics with zero-latency timing.")
                            AboutFeatureItem(icon: "display",
                                             gradient: [.blue, .cyan],
                                             title: "MacBook Notch Player",
                                             subtitle: "Hardware 22pt curved corners hugging Liquid Retina displays.")
                        }
                        GridRow {
                            AboutFeatureItem(icon: "bolt.batteryblock.fill",
                                             gradient: [.green, .teal],
                                             title: "Battery Optimizer",
                                             subtitle: "Dynamic frame throttling with 0% CPU consumption when paused.")
                            AboutFeatureItem(icon: "waveform.path.badge.plus",
                                             gradient: [.orange, .pink],
                                             title: "Audio-Reactive Glow",
                                             subtitle: "Sub-bass DSP beat detection lighting your MacBook display edges.")
                        }
                        GridRow {
                            AboutFeatureItem(icon: "record.circle.fill",
                                             gradient: [.indigo, .purple],
                                             title: "Vinyl & Lock Screen",
                                             subtitle: "Interactive spinning turntable, picture disc art, and lyrics preview.")
                            AboutFeatureItem(icon: "lock.shield.fill",
                                             gradient: [.teal, .blue],
                                             title: "100% Private & Local",
                                             subtitle: "Runs entirely on-device with zero telemetry, tracking, or accounts.")
                        }
                    }
                }

                Divider()

                // Developer Card
                VStack(alignment: .leading, spacing: 10) {
                    Text("Developer").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary).textCase(.uppercase)
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(colors: [Color.pink, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 44, height: 44)
                            Image(systemName: "person.fill")
                                .font(.system(size: 20, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Arpit Pardesi").font(.system(size: 15, weight: .bold))
                            Text("Creator & Developer").font(.system(size: 12)).foregroundStyle(.secondary)
                        }

                        Spacer()

                        HStack(spacing: 8) {
                            if let githubURL = URL(string: "https://github.com/arpitpardesi") {
                                Link(destination: githubURL) {
                                    Label("GitHub", systemImage: "arrow.up.right.square")
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }

                            if let emailURL = URL(string: "mailto:arpit.pardesi6@gmail.com") {
                                Link(destination: emailURL) {
                                    Label("Contact", systemImage: "envelope.fill")
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                    }
                    .padding(14)
                    .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
                }

                // Project & Community Links with Icons
                VStack(alignment: .leading, spacing: 10) {
                    Text("Project Links").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary).textCase(.uppercase)
                    HStack(spacing: 10) {
                        if let repoURL = URL(string: "https://github.com/arpitpardesi/Verse") {
                            Link(destination: repoURL) {
                                Label("Source Code", systemImage: "chevron.left.forwardslash.chevron.right")
                            }
                        }
                        if let issuesURL = URL(string: "https://github.com/arpitpardesi/Verse/issues") {
                            Link(destination: issuesURL) {
                                Label("Report an Issue", systemImage: "ladybug.fill")
                            }
                        }
                        if let releasesURL = URL(string: "https://github.com/arpitpardesi/Verse/releases") {
                            Link(destination: releasesURL) {
                                Label("Releases", systemImage: "sparkles")
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                // Acknowledgements & Data Sources with Icons
                VStack(alignment: .leading, spacing: 10) {
                    Text("Powered By").font(.system(size: 11, weight: .semibold)).foregroundStyle(.tertiary).textCase(.uppercase)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Image(systemName: "quote.bubble.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(.purple)
                                .frame(width: 18)
                            Text("Lyrics:")
                                .font(.system(size: 12, weight: .semibold))
                            Link("LRCLIB", destination: URL(string: "https://lrclib.net")!)
                                .font(.system(size: 12, weight: .medium))
                            Text("— free community-powered synchronized lyrics").font(.system(size: 12)).foregroundStyle(.secondary)
                        }

                        HStack(spacing: 10) {
                            Image(systemName: "cloud.sun.rain.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(.blue)
                                .frame(width: 18)
                            Text("Weather:")
                                .font(.system(size: 12, weight: .semibold))
                            Link("Open-Meteo", destination: URL(string: "https://open-meteo.com")!)
                                .font(.system(size: 12, weight: .medium))
                            Text("— open-source weather forecasting API").font(.system(size: 12)).foregroundStyle(.secondary)
                        }

                        HStack(spacing: 10) {
                            Image(systemName: "music.note")
                                .font(.system(size: 13))
                                .foregroundStyle(.pink)
                                .frame(width: 18)
                            Text("Now Playing:")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Apple Music & Spotify integration via AppleEvents & ScriptingBridge").font(.system(size: 12)).foregroundStyle(.secondary)
                        }

                        HStack(spacing: 10) {
                            Image(systemName: "waveform")
                                .font(.system(size: 13))
                                .foregroundStyle(.orange)
                                .frame(width: 18)
                            Text("Audio DSP:")
                                .font(.system(size: 12, weight: .semibold))
                            Text("ScreenCaptureKit & CoreAudio low-latency hardware stream tapping").font(.system(size: 12)).foregroundStyle(.secondary)
                        }
                    }
                    .font(.system(size: 12))
                }

                // Privacy & Open Source Badge with Icon
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "hand.raised.square.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.teal)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("100% Local & Private • Open Source (MIT)")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Verse never collects analytics, telemetry, or personal data. Everything runs locally on your Mac.")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))

                Spacer(minLength: 16)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
