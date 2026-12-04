import SwiftUI
import ServiceManagement

// MARK: - Studio UI Primitives

/// Unified header banner for every Verse Studio settings pane.
struct StudioHeader: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.85), tint.opacity(0.45)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 42, height: 42)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 0.9))
                    .shadow(color: tint.opacity(0.35), radius: 10, y: 3)

                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.60))
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(.bottom, 4)
    }
}

/// Frosted obsidian card container shared across all Verse Studio panes.
struct StudioCard<Content: View>: View {
    let title: String
    var tint: Color = .accentColor
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.3)
                .foregroundStyle(tint.opacity(0.95))

            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .font(.system(size: 13))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.14), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.9
                )
        )
    }
}

// MARK: - Settings Navigation Model

enum SettingsTab: String, CaseIterable, Identifiable {
    case general, themes, art, glow, island, lockScreen, wallpapers, typing, diary, about
    var id: String { rawValue }
    var title: String {
        switch self {
        case .general: return "Display & System"
        case .themes: return "Lyric Themes"
        case .art: return "Album Art"
        case .glow: return "Beat Glow"
        case .island: return "Dynamic Island"
        case .lockScreen: return "Lock Screen"
        case .wallpapers: return "Wallpapers"
        case .typing: return "Typing Buddy"
        case .diary: return "Diary"
        case .about: return "About & Updates"
        }
    }
    var icon: String {
        switch self {
        case .general: return "slider.horizontal.3"
        case .themes: return "sparkles.rectangle.stack"
        case .art: return "photo.on.rectangle.angled"
        case .glow: return "sparkles"
        case .island: return "capsule.portrait.fill"
        case .lockScreen: return "lock.display"
        case .wallpapers: return "paintbrush.pointed"
        case .typing: return "keyboard"
        case .diary: return "chart.bar.fill"
        case .about: return "info.circle"
        }
    }
}

// MARK: - Main Studio Settings Window

struct SettingsView: View {
    @State private var tab: SettingsTab = .themes
    @ObservedObject var np = NowPlaying.shared

    private var tint: Color { np.colors.first ?? Color(red: 1.0, green: 0.28, blue: 0.58) }

    private let studioSections: [(label: String, tabs: [SettingsTab])] = [
        ("Studio", [.themes, .art, .glow, .lockScreen]),
        ("Workspace", [.general, .island, .wallpapers]),
        ("Extras", [.typing, .diary, .about])
    ]

    var body: some View {
        HStack(spacing: 0) {
            // Left Frosted Sidebar
            VStack(alignment: .leading, spacing: 14) {
                // Brand Header (clears macOS traffic lights cleanly)
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [tint, tint.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 26, height: 26)
                        Image(systemName: "music.note.list")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }

                    Text("Verse Studio")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Spacer()

                    Text("v\(UpdateManager.shared.currentVersion)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(tint.opacity(0.16), in: Capsule())
                }
                .padding(.top, 36)
                .padding(.horizontal, 14)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(studioSections, id: \.label) { sec in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(sec.label.uppercased())
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .tracking(1.2)
                                    .foregroundStyle(.white.opacity(0.35))
                                    .padding(.horizontal, 12)
                                    .padding(.bottom, 2)

                                ForEach(sec.tabs) { t in
                                    sidebarRow(t)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                }

                Spacer(minLength: 0)

                // Live Track Status Pill at Bottom of Sidebar
                HStack(spacing: 9) {
                    CoverView(art: np.artwork, size: 34, radius: 8)
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 0.7))

                    VStack(alignment: .leading, spacing: 1) {
                        Text(np.track?.title ?? "Nothing Playing")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(np.track?.artist ?? "Play music to preview")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)

                    Button {
                        np.command("playpause")
                    } label: {
                        Image(systemName: np.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(tint.opacity(0.85), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(10)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 0.8))
                .padding(.horizontal, 12)
                .padding(.bottom, 14)
            }
            .frame(width: 222)
            .background(
                ZStack {
                    Color(red: 0.065, green: 0.068, blue: 0.092).opacity(0.96)
                    LinearGradient(
                        colors: [tint.opacity(0.10), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            )

            Divider().overlay(Color.white.opacity(0.08))

            // Right Detail Canvas
            ZStack {
                Color(red: 0.048, green: 0.050, blue: 0.068)
                RadialGradient(
                    colors: [tint.opacity(0.13), .clear],
                    center: .topTrailing,
                    startRadius: 20,
                    endRadius: 520
                )
                .allowsHitTesting(false)

                Group {
                    switch tab {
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
                .padding(.top, 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .preferredColorScheme(.dark)
        .frame(minWidth: 820, minHeight: 580)
    }

    private func sidebarRow(_ t: SettingsTab) -> some View {
        let active = (tab == t)
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) {
                tab = t
            }
        } label: {
            HStack(spacing: 9) {
                Image(systemName: t.icon)
                    .font(.system(size: 12.5, weight: active ? .bold : .medium))
                    .foregroundStyle(active ? .white : .white.opacity(0.55))
                    .frame(width: 18)

                Text(t.title)
                    .font(.system(size: 12.5, weight: active ? .semibold : .medium, design: .rounded))
                    .foregroundStyle(active ? .white : .white.opacity(0.75))

                Spacer()

                if t == .themes {
                    Text("\(LyricTheme.allCases.count)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(active ? .white : .white.opacity(0.45))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(active ? 0.22 : 0.08), in: Capsule())
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7.5)
            .background(
                Group {
                    if active {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(LinearGradient(colors: [tint.opacity(0.80), tint.opacity(0.52)], startPoint: .leading, endPoint: .trailing))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.24), lineWidth: 0.8))
                            .shadow(color: tint.opacity(0.32), radius: 8, y: 2)
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - General / Display & System Tab

struct GeneralTab: View {
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.mode) private var mode = "island"
    @AppStorage(K.glow) private var glow = false
    @AppStorage(K.glowStyle) private var glowStyle = "rim"
    @AppStorage(K.glowWidth) private var glowWidth = 6.0
    @AppStorage(K.record) private var record = false
    @AppStorage(K.recordStyle) private var recordStyle = "turntable"
    @AppStorage("keepScreenAwake") private var keepScreenAwake = true
    @State private var login = SMAppService.mainApp.status == .enabled

    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Display & System",
                    subtitle: "Control how Verse appears on your desktop, notch, and startup behavior",
                    icon: "slider.horizontal.3",
                    tint: tint
                )

                StudioCard(title: "Presentation Surface", tint: tint) {
                    HStack {
                        Text("Active Display Mode")
                        Spacer()
                        Picker("", selection: $mode) {
                            Text("Island (Notch)").tag("island")
                            Text("Lyrics Window").tag("lyrics")
                            Text("Full Screen").tag("fullscreen")
                            Text("Desktop Canvas").tag("desktop")
                            Text("Hidden").tag("hidden")
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    Toggle("Launch Verse automatically at login", isOn: $login)
                        .toggleStyle(.switch)
                        .onChange(of: login) { _, on in
                            if on { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
                        }

                    Toggle("Keep Mac display awake while lyrics play", isOn: $keepScreenAwake)
                        .toggleStyle(.switch)
                        .onChange(of: keepScreenAwake) { _, _ in
                            ScreenWakeManager.shared.evaluate()
                        }
                }

                StudioCard(title: "Desktop Enhancements", tint: tint) {
                    Toggle("Edge Beat Glow around display bezel", isOn: $glow)
                        .toggleStyle(.switch)

                    if glow {
                        HStack {
                            Text("Glow Style")
                            Spacer()
                            Picker("", selection: $glowStyle) {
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
                            Text("Thickness")
                            Slider(value: $glowWidth, in: 1...30, step: 1)
                            Text("\(Int(glowWidth)) pt").monospacedDigit().frame(width: 46, alignment: .trailing)
                        }
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    Toggle("Desktop Vinyl Turntable Widget", isOn: $record)
                        .toggleStyle(.switch)

                    if record {
                        HStack {
                            Text("Widget Look")
                            Spacer()
                            Picker("", selection: $recordStyle) {
                                Text("Turntable").tag("turntable")
                                Text("Record sleeve").tag("sleeve")
                                Text("Aura cover").tag("aura")
                            }
                            .labelsHidden()
                            .frame(width: 190)
                        }
                    }
                }

                StudioCard(title: "Quick Utilities & Updates", tint: tint) {
                    HStack(spacing: 10) {
                        Button {
                            Sharing.copyCard()
                        } label: {
                            Label("Copy Lyric Share Card", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            Sharing.setWallpaper()
                        } label: {
                            Label("Generate Album Wallpaper", systemImage: "photo.artframe")
                        }
                    }
                    .buttonStyle(.bordered)

                    Divider().overlay(Color.white.opacity(0.08))

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Verse v\(UpdateManager.shared.currentVersion)")
                                .font(.system(size: 13, weight: .semibold))
                            if case .updateAvailable(let rel, _) = UpdateManager.shared.status {
                                Text("Update available: \(rel.tag_name)")
                                    .font(.caption.bold())
                                    .foregroundStyle(tint)
                            } else {
                                Text("Zero-friction Over-The-Air GitHub updates")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button("Check for Updates") {
                            UpdateManager.shared.checkForUpdates()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }

                    Toggle("Automatically check for OTA updates", isOn: Binding(
                        get: { UpdateManager.shared.autoCheck },
                        set: { UpdateManager.shared.autoCheck = $0 }
                    ))
                    .toggleStyle(.switch)
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Themes Studio Tab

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
            SyncedLyrics(theme: theme, lines: Self.sample, index: 1, pos: 6, s: LStyle(scale: 0.34), animated: false)
                .foregroundStyle(.white)
        }
        .frame(height: 104)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(selected ? Color.accentColor : Color.white.opacity(0.14), lineWidth: selected ? 2.8 : 1)
        )
        .overlay(alignment: .topTrailing) {
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white, Color.accentColor)
                    .padding(7)
            }
        }
        .overlay(alignment: .bottomLeading) {
            HStack(spacing: 4) {
                Image(systemName: theme.icon)
                    .font(.system(size: 9, weight: .bold))
                Text(theme.title)
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.72), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 0.6))
            .padding(7)
        }
        .shadow(color: selected ? Color.accentColor.opacity(0.30) : Color.black.opacity(0.25), radius: selected ? 10 : 4, y: 3)
        .contentShape(Rectangle())
    }
}

struct ThemesTab: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared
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

    @State private var selectedCategory: LyricTheme.Category? = nil
    @State private var searchText: String = ""

    private var activeTheme: LyricTheme { LyricTheme(rawValue: theme) ?? .bigWords }
    private var tint: Color { np.colors.first ?? Color(red: 1.0, green: 0.28, blue: 0.58) }

    private var filteredThemes: [LyricTheme] {
        LyricTheme.allCases.filter { th in
            let matchesCategory = (selectedCategory == nil || th.category == selectedCategory)
            let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesSearch = q.isEmpty || th.title.localizedCaseInsensitiveContains(q) || th.category.rawValue.localizedCaseInsensitiveContains(q)
            return matchesCategory && matchesSearch
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Lyric Themes",
                    subtitle: "Choose from \(LyricTheme.allCases.count) live full-screen lyric experiences across every mode",
                    icon: "sparkles.rectangle.stack",
                    tint: tint
                )

                // Live Interactive Stage Banner of Currently Selected Theme
                ZStack(alignment: .bottomLeading) {
                    ZStack {
                        ThemeBackground(theme: activeTheme, setting: bg, colors: np.colors, art: np.artwork, animated: true)
                        TimelineView(.animation(minimumInterval: PowerOptimizer.shared.animationInterval, paused: false)) { ctx in
                            let pos = np.isPlaying ? (np.position(at: ctx.date) + lyrics.totalOffset) : 6.0
                            let liveLines: [LyricLine] = {
                                if case .synced(let l) = lyrics.state, !l.isEmpty { return l }
                                return ThemeTile.sample
                            }()
                            let idx = lineIndex(liveLines, pos)
                            let pal = AdaptiveLyricsPalette.resolve(artwork: np.artwork, colors: np.colors, backgroundMode: "lyrics", effect: "aura", isLockScreen: false)
                            let st = LStyle(font: font, scale: min(0.75, scale * 0.65), align: align == "left" ? .leading : .center,
                                            upper: upper, accent: verseAccent(accent, np.colors), colors: np.colors,
                                            scatter: scatter, lean: lean, palette: pal)
                            SyncedLyrics(theme: activeTheme, lines: liveLines, index: idx >= 0 ? idx : 1, pos: idx >= 0 ? pos : 6.0, s: st, animated: true)
                        }
                    }
                    .frame(height: 185)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))

                    HStack(spacing: 8) {
                        Image(systemName: activeTheme.icon)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(tint)
                        Text(activeTheme.title)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Text("•")
                            .foregroundStyle(.white.opacity(0.4))
                        Text(activeTheme.category.rawValue)
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.72), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.20), lineWidth: 0.8))
                    .padding(12)
                }

                // Filter & Search Toolbar
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        HStack(spacing: 7) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.5))
                            TextField("Search \(LyricTheme.allCases.count) themes (e.g. Newspaper, Book, Acid, Stars)...", text: $searchText)
                                .textFieldStyle(.plain)
                                .font(.system(size: 12.5))
                            if !searchText.isEmpty {
                                Button { searchText = "" } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.12), lineWidth: 0.8))

                        Button {
                            if let pick = LyricTheme.allCases.filter({ $0.rawValue != theme }).randomElement() {
                                withAnimation(.spring(response: 0.3)) { theme = pick.rawValue }
                            }
                        } label: {
                            Label("Surprise Me", systemImage: "shuffle")
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        }
                        .buttonStyle(.bordered)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 7) {
                            categoryChip(title: "All (\(LyricTheme.allCases.count))", cat: nil)
                            ForEach(LyricTheme.Category.allCases) { cat in
                                categoryChip(title: cat.rawValue, cat: cat)
                            }
                        }
                    }
                }

                // Responsive Theme Grid
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 158), spacing: 12)], spacing: 12) {
                    ForEach(filteredThemes) { th in
                        ThemeTile(theme: th, selected: theme == th.rawValue)
                            .onTapGesture {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                    theme = th.rawValue
                                }
                            }
                    }
                }

                // Style & Timing Controls
                StudioCard(title: "Typography & Styling", tint: tint) {
                    HStack {
                        Text("Background Override")
                        Spacer()
                        Picker("", selection: $bg) {
                            Text("Theme default").tag("auto")
                            Text("Pure Black").tag("black")
                            Text("Blurred Cover").tag("cover")
                            Text("Frosted Glass").tag("glass")
                        }
                        .labelsHidden()
                        .frame(width: 170)
                    }

                    HStack {
                        Text("Typeface")
                        Spacer()
                        Picker("", selection: $font) {
                            Text("Rounded").tag("rounded")
                            Text("Serif").tag("serif")
                            Text("Mono").tag("mono")
                            Text("System").tag("default")
                        }
                        .labelsHidden()
                        .frame(width: 170)
                    }

                    HStack {
                        Text("Alignment & Accent")
                        Spacer()
                        Picker("", selection: $align) {
                            Text("Center").tag("center")
                            Text("Left").tag("left")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 130)

                        Picker("", selection: $accent) {
                            Text("Album Art").tag("cover")
                            Text("Pink").tag("pink")
                            Text("Cyan").tag("cyan")
                            Text("Green").tag("green")
                            Text("Orange").tag("orange")
                            Text("White").tag("white")
                        }
                        .labelsHidden()
                        .frame(width: 120)
                    }

                    Toggle("Force UPPERCASE Lyrics", isOn: $upper)
                        .toggleStyle(.switch)

                    Divider().overlay(Color.white.opacity(0.08))

                    HStack { Text("Text Scale"); Slider(value: $scale, in: 0.6...1.6); Text(String(format: "%.1fx", scale)).monospacedDigit().frame(width: 44, alignment: .trailing) }
                    HStack { Text("Spatial Scatter"); Slider(value: $scatter, in: 0...1); Text("\(Int(scatter * 100))%").monospacedDigit().frame(width: 44, alignment: .trailing) }
                    HStack { Text("Expressive Tilt"); Slider(value: $lean, in: 0...1); Text("\(Int(lean * 100))%").monospacedDigit().frame(width: 44, alignment: .trailing) }
                }

                StudioCard(title: "Global Audio Latency Sync", tint: tint) {
                    HStack {
                        Text("Global Lyrics Offset")
                        Slider(value: $globalOffset, in: -5...5, step: 0.1)
                        Text(String(format: "%+.1fs", globalOffset))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .frame(width: 54, alignment: .trailing)
                    }
                    Text("Compensates globally for Bluetooth headphones or audio hardware latency.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
    }

    private func categoryChip(title: String, cat: LyricTheme.Category?) -> some View {
        let isSelected = (selectedCategory == cat)
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedCategory = cat
            }
        } label: {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .rounded))
                .foregroundStyle(isSelected ? .white : .white.opacity(0.72))
                .padding(.horizontal, 11)
                .padding(.vertical, 5.5)
                .background(isSelected ? tint.opacity(0.85) : Color.white.opacity(0.07), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(isSelected ? 0.30 : 0.10), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Album Art Tab

struct ArtTab: View {
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.artLyrics) private var artOn = true
    @AppStorage(K.artIsland) private var artIsland = true
    @AppStorage(K.artEffect) private var effect = "aura"
    @AppStorage(K.artDim) private var dim = 0.45
    @AppStorage(K.animateCover) private var animateCover = true

    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        let art = np.artwork ?? placeholderArt(np.colors)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Album Art Studio",
                    subtitle: "Configure 3D Living Cover motion and ambient canvas visualizers",
                    icon: "photo.on.rectangle.angled",
                    tint: tint
                )

                StudioCard(title: "Living Cover & Surfaces", tint: tint) {
                    Toggle("Animate Album Cover (3D tilt, sheen & bass breathing)", isOn: $animateCover)
                        .toggleStyle(.switch)
                    Toggle("Show artwork backdrop behind Lyrics Window & Full Screen", isOn: $artOn)
                        .toggleStyle(.switch)
                    Toggle("Show artwork inside Expanded Dynamic Island", isOn: $artIsland)
                        .toggleStyle(.switch)
                }

                StudioCard(title: "Backdrop Visualizer Effect", tint: tint) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12)], spacing: 12) {
                        ForEach(ArtEffect.allCases) { e in
                            let sel = (effect == e.rawValue)
                            ZStack {
                                Color.black
                                ArtBackground(art: art, colors: np.colors, effect: e.rawValue, dim: dim, animated: false)
                            }
                            .frame(height: 94)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(sel ? Color.accentColor : Color.white.opacity(0.12), lineWidth: sel ? 2.8 : 1))
                            .overlay(alignment: .bottomLeading) {
                                Text(e.title)
                                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Color.black.opacity(0.70), in: Capsule())
                                    .padding(7)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { effect = e.rawValue }
                        }
                    }

                    HStack {
                        Text("Backdrop Dimming")
                        Slider(value: $dim, in: 0.1...0.9)
                        Text("\(Int(dim * 100))%").monospacedDigit().frame(width: 44, alignment: .trailing)
                    }
                }
                .disabled(!artOn && !artIsland)
            }
            .padding(24)
        }
    }
}

// MARK: - Island Tab

struct IslandTab: View {
    @ObservedObject var np = NowPlaying.shared
    @AppStorage(K.shape) private var shape = "classic"
    @AppStorage(K.hover) private var hover = true
    @AppStorage(K.city) private var city = ""
    @AppStorage(K.unit) private var unit = "c"

    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Dynamic Island",
                    subtitle: "Hug your MacBook display notch or float cleanly on external displays",
                    icon: "capsule.portrait.fill",
                    tint: tint
                )

                StudioCard(title: "Geometry & Interaction", tint: tint) {
                    HStack {
                        Text("Island Shape")
                        Spacer()
                        Picker("", selection: $shape) {
                            Text("MacBook Notch").tag("classic")
                            Text("Floating Pill").tag("floating")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }

                    Toggle("Expand automatically on pointer hover", isOn: $hover)
                        .toggleStyle(.switch)
                }

                StudioCard(title: "Local Weather Pill (Open-Meteo)", tint: tint) {
                    HStack {
                        Text("City")
                        Spacer()
                        TextField("e.g. San Francisco, Indore, Tokyo", text: $city)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 220)
                    }
                    HStack {
                        Text("Temperature Unit")
                        Spacer()
                        Picker("", selection: $unit) {
                            Text("Celsius (°C)").tag("c")
                            Text("Fahrenheit (°F)").tag("f")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 220)
                    }
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Lock Screen Tab

struct LockScreenTab: View {
    @ObservedObject var np = NowPlaying.shared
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

    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Lock Screen Studio",
                    subtitle: "Immersive lyrics, dynamic wallpapers, edge glow, and Face Unlock on macOS lock",
                    icon: "lock.display",
                    tint: tint
                )

                StudioCard(title: "Lock Screen Experience", tint: tint) {
                    Toggle("Show Verse player on macOS Lock Screen", isOn: $lockScreenEnabled)
                        .toggleStyle(.switch)

                    if lockScreenEnabled {
                        Toggle("Show Living Album Art wallpaper on Lock Screen", isOn: $lockScreenArt)
                            .toggleStyle(.switch)
                            .onChange(of: lockScreenArt) { _, _ in lock.syncWallpaperState() }

                        HStack {
                            Text("Layout")
                            Spacer()
                            Picker("", selection: $lockScreenLayout) {
                                Text("Full Screen").tag("fullscreen")
                                Text("Compact Widget").tag("compact")
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 220)
                            .onChange(of: lockScreenLayout) { _, val in
                                if let lay = LockScreenController.LockLayout(rawValue: val) {
                                    lock.layout = lay
                                    lock.updatePanelVisibility()
                                }
                            }
                        }

                        HStack {
                            Text("Lock Theme")
                            Spacer()
                            Picker("", selection: $lockScreenTheme) {
                                ForEach(LockScreenController.LockTheme.allCases) { th in
                                    Text(th.title).tag(th.rawValue)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 220)
                            .onChange(of: lockScreenTheme) { _, val in
                                if let th = LockScreenController.LockTheme(rawValue: val) {
                                    lock.theme = th
                                }
                            }
                        }

                        HStack {
                            Text("Wallpaper Blending")
                            Spacer()
                            Picker("", selection: $lockScreenBackground) {
                                ForEach(LockScreenController.LockScreenBackgroundMode.allCases) { bg in
                                    Text(bg.title).tag(bg.rawValue)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 220)
                            .onChange(of: lockScreenBackground) { _, val in
                                if let bg = LockScreenController.LockScreenBackgroundMode(rawValue: val) {
                                    lock.backgroundMode = bg
                                    lock.syncWallpaperState()
                                }
                            }
                        }

                        if lockScreenBackground == "cinematicClock" || lockScreenBackground == "artwork" {
                            HStack {
                                Text("Art Visualizer Effect")
                                Spacer()
                                Picker("", selection: $artEffect) {
                                    ForEach(ArtEffect.allCases) { eff in
                                        Text(eff.title).tag(eff.rawValue)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 220)
                                .onChange(of: artEffect) { _, val in
                                    if let eff = ArtEffect(rawValue: val) {
                                        lock.setArtEffect(eff)
                                    }
                                }
                            }
                        }

                        Divider().overlay(Color.white.opacity(0.08))

                        Toggle("Lock Screen Edge Beat Light", isOn: $lockScreenEdgeLight)
                            .toggleStyle(.switch)
                            .onChange(of: lockScreenEdgeLight) { _, val in lock.edgeLightEnabled = val }

                        if lockScreenEdgeLight {
                            HStack {
                                Text("Edge Style")
                                Spacer()
                                Picker("", selection: $lockScreenEdgeStyle) {
                                    ForEach(LockScreenController.LockEdgeStyle.allCases) { s in Text(s.title).tag(s.rawValue) }
                                }
                                .labelsHidden().frame(width: 170)
                                .onChange(of: lockScreenEdgeStyle) { _, val in
                                    if let s = LockScreenController.LockEdgeStyle(rawValue: val) { lock.setEdgeLightStyle(s) }
                                }

                                Picker("", selection: $lockScreenEdgeColor) {
                                    ForEach(LockScreenController.LockEdgeColor.allCases) { c in Text(c.title).tag(c.rawValue) }
                                }
                                .labelsHidden().frame(width: 130)
                                .onChange(of: lockScreenEdgeColor) { _, val in
                                    if let c = LockScreenController.LockEdgeColor(rawValue: val) { lock.setEdgeLightColor(c) }
                                }
                            }

                            HStack {
                                Text("Edge Intensity")
                                Slider(value: $lockScreenEdgeIntensity, in: 0.2...1.0)
                                    .onChange(of: lockScreenEdgeIntensity) { _, val in lock.setEdgeLightIntensity(val) }
                                Text("\(Int(lockScreenEdgeIntensity * 100))%").monospacedDigit().frame(width: 44, alignment: .trailing)
                            }
                        }

                        Divider().overlay(Color.white.opacity(0.08))

                        HStack(spacing: 10) {
                            Button {
                                lock.togglePreview()
                            } label: {
                                Label(lock.isPreviewing ? "Dismiss Preview" : "Preview on Desktop",
                                      systemImage: lock.isPreviewing ? "eye.slash" : "macwindow")
                            }
                            .buttonStyle(.bordered)

                            Button {
                                lock.restoreOriginalWallpaper()
                            } label: {
                                Label("Restore Wallpaper", systemImage: "arrow.counterclockwise")
                            }
                            .buttonStyle(.bordered)

                            Spacer()

                            Button {
                                lock.lockScreenImmediately()
                            } label: {
                                Label("Lock Mac Now (⌃⌘Q)", systemImage: "lock.fill")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }

                StudioCard(title: "Desktop Vinyl Deck", tint: tint) {
                    Toggle("Pin interactive vinyl turntable on Desktop wallpaper", isOn: Binding(
                        get: { UserDefaults.standard.bool(forKey: K.record) },
                        set: {
                            UserDefaults.standard.set($0, forKey: K.record)
                            NotificationCenter.default.post(name: UserDefaults.didChangeNotification, object: nil)
                        }
                    ))
                    .toggleStyle(.switch)
                }

                StudioCard(title: "Face Unlock (Vision Beta)", tint: tint) {
                    HStack {
                        Toggle("Enable FaceTime Camera Face Unlock", isOn: $faceUnlock.isEnabled)
                            .toggleStyle(.switch)
                        Spacer()
                        Text(faceUnlock.statusText)
                            .font(.caption.bold())
                            .foregroundStyle(faceUnlock.isEnabled ? tint : .secondary)
                    }

                    if faceUnlock.isEnabled {
                        if faceUnlock.hasSavedPassword {
                            HStack {
                                Label("Password stored in macOS Keychain", systemImage: "checkmark.shield.fill")
                                    .font(.caption).foregroundStyle(.green)
                                Spacer()
                                Button("Remove", role: .destructive) { faceUnlock.deletePassword() }
                                    .buttonStyle(.bordered).controlSize(.small)
                            }
                        } else {
                            HStack {
                                SecureField("Enter macOS login password", text: $passwordInput)
                                    .textFieldStyle(.roundedBorder)
                                Button("Save") {
                                    guard !passwordInput.isEmpty else { return }
                                    faceUnlock.savePassword(passwordInput)
                                    passwordInput = ""
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(passwordInput.isEmpty)
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
    }
}

// MARK: - Wallpapers, Typing, Diary & About Studio Tabs

struct WallpapersTab: View {
    @ObservedObject var np = NowPlaying.shared
    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Masterpiece Wallpapers",
                    subtitle: "Curated fine-art painted gradients synced cleanly with your desktop",
                    icon: "paintbrush.pointed",
                    tint: tint
                )
                StudioCard(title: "Curated Gallery", tint: tint) {
                    WallpaperGalleryView()
                }
            }
            .padding(24)
        }
    }
}

struct TypingTab: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject private var buddy = TypingBuddy.shared
    @AppStorage("typingBuddyEnabled") private var enabled = false
    @AppStorage("typingBuddySoundpack") private var soundpack = "mechanical"

    private var tint: Color { np.colors.first ?? .pink }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Typing Buddy",
                    subtitle: "Mechanical audio feedback and live WPM speed companion",
                    icon: "keyboard",
                    tint: tint
                )

                StudioCard(title: "Michael Keystroke Companion", tint: tint) {
                    HStack(spacing: 20) {
                        MichaelKeycapView(size: 72)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Animates every keystroke with tactile switch acoustics and real-time WPM pacing.")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.75))

                            HStack(spacing: 12) {
                                Label("\(buddy.wpm) WPM", systemImage: "gauge.medium")
                                    .padding(.horizontal, 9).padding(.vertical, 4)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                                Label("\(buddy.totalKeystrokes) Keys", systemImage: "command")
                                    .padding(.horizontal, 9).padding(.vertical, 4)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                            }
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                        }
                    }

                    Divider().overlay(Color.white.opacity(0.08))

                    Toggle("Enable keyboard sound effects & WPM monitor", isOn: $enabled)
                        .toggleStyle(.switch)
                        .onChange(of: enabled) { _, val in buddy.isEnabled = val }

                    if enabled {
                        HStack {
                            Text("Acoustic Profile")
                            Spacer()
                            Picker("", selection: $soundpack) {
                                Text("Mechanical Tactile Switch").tag("mechanical")
                                Text("Vintage Typewriter").tag("typewriter")
                                Text("Retro Terminal Click").tag("retro")
                                Text("Silent (Animation only)").tag("silent")
                            }
                            .labelsHidden()
                            .frame(width: 210)
                            .onChange(of: soundpack) { _, val in buddy.soundpack = val }
                        }
                    }
                }

                StudioCard(title: "Privacy", tint: tint) {
                    Label("Verse never logs, stores, or inspects what you type — keystrokes are only counted ephemerally in memory for WPM.", systemImage: "hand.raised.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
        }
    }
}

struct DiaryView: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var diary = Diary.shared
    private var tint: Color { np.colors.first ?? .pink }

    func hm(_ s: Double) -> String {
        let m = Int(s) / 60
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m"
    }

    func stat(_ label: String, _ v: Double, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon).font(.caption).foregroundStyle(tint)
                Spacer()
            }
            Text(hm(v)).font(.system(size: 26, weight: .bold, design: .rounded))
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 0.8))
    }

    func section(_ title: String, _ rows: [(String, Double)]) -> some View {
        StudioCard(title: title, tint: tint) {
            if rows.isEmpty {
                Text("Play some music and your top stats will build here.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(r.0).font(.system(size: 13, weight: .medium)).lineLimit(1)
                        Spacer()
                        Text(hm(r.1)).font(.system(size: 12, weight: .bold, design: .monospaced)).foregroundStyle(tint)
                    }
                    ProgressView(value: r.1, total: max(rows.first?.1 ?? 1, 1))
                        .tint(tint)
                }
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioHeader(
                    title: "Listening Diary",
                    subtitle: "Private local playback stats saved on your Mac",
                    icon: "chart.bar.fill",
                    tint: tint
                )

                HStack(spacing: 12) {
                    stat("Today", diary.today, icon: "sun.max.fill")
                    stat("This Week", diary.week, icon: "calendar")
                    stat("All Time", diary.total, icon: "infinity")
                }

                section("Top Artists", diary.topArtists(5))
                section("Top Songs", diary.topTracks(5))
            }
            .padding(24)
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
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct AboutTab: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var power = PowerOptimizer.shared
    private var tint: Color { np.colors.first ?? .pink }

    private var appIcon: NSImage? {
        if let icon = NSApp.applicationIconImage, icon.isValid, icon.size.width > 32 { return icon }
        if let path = Bundle.main.path(forResource: "AppIcon", ofType: "icns"), let img = NSImage(contentsOfFile: path), img.isValid { return img }
        if let resURL = Bundle.main.resourceURL?.appendingPathComponent("AppIcon.icns"), let img = NSImage(contentsOf: resURL), img.isValid { return img }
        return NSApp.applicationIconImage
    }

    @ViewBuilder
    private var iconView: some View {
        if let icon = appIcon {
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 78, height: 78)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                .shadow(color: tint.opacity(0.35), radius: 14, y: 5)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [Color.pink, Color.purple, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "music.note.list")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 78, height: 78)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                StudioCard(title: "Verse Studio", tint: tint) {
                    HStack(alignment: .center, spacing: 18) {
                        iconView

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text("Verse").font(.system(size: 26, weight: .bold, design: .rounded))
                                Text("v\(UpdateManager.shared.currentVersion)")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(tint.opacity(0.20), in: Capsule())
                                    .foregroundStyle(tint)
                                Text("macOS Universal")
                                    .font(.system(size: 10.5, weight: .medium))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                            }

                            Text("Synchronized lyrics, notch Dynamic Island, Living Album Art & Lock Screen Studio")
                                .font(.system(size: 12.5))
                                .foregroundStyle(.secondary)

                            HStack(spacing: 10) {
                                Label(power.isLowPowerMode ? "Low Power (24 FPS)" : (power.isOnBattery ? "Battery \(power.batteryLevel)% (30 FPS)" : "AC Connected (60 FPS)"),
                                      systemImage: power.isLowPowerMode ? "leaf.fill" : (power.isOnBattery ? "battery.75" : "bolt.fill"))
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(power.isLowPowerMode ? .yellow : (power.isOnBattery ? .orange : .green))
                            }
                        }
                    }
                }

                UpdateCardView()

                StudioCard(title: "Studio Capabilities", tint: tint) {
                    Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 14) {
                        GridRow {
                            AboutFeatureItem(icon: "quote.bubble.fill", gradient: [.purple, .pink], title: "\(LyricTheme.allCases.count) Lyric Themes", subtitle: "Full-screen animated experiences with natural vocal pacing.")
                            AboutFeatureItem(icon: "display", gradient: [.blue, .cyan], title: "MacBook Notch Island", subtitle: "Hardware curved corners with AirPods, weather & mini lyrics.")
                        }
                        GridRow {
                            AboutFeatureItem(icon: "waveform.path.badge.plus", gradient: [.orange, .pink], title: "Audio-Reactive Edge Glow", subtitle: "Sub-bass DSP onset detection around display bezels.")
                            AboutFeatureItem(icon: "lock.shield.fill", gradient: [.teal, .blue], title: "100% Local & Private", subtitle: "Open source (MIT) with zero accounts or telemetry.")
                        }
                    }
                }

                StudioCard(title: "Developer & Links", tint: tint) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Arpit Pardesi").font(.system(size: 14, weight: .bold))
                            Text("Creator & Maintainer").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 8) {
                            if let repoURL = URL(string: "https://github.com/arpitpardesi/Verse") {
                                Link("Source", destination: repoURL)
                            }
                            if let releasesURL = URL(string: "https://github.com/arpitpardesi/Verse/releases") {
                                Link("Releases", destination: releasesURL)
                            }
                            if let issuesURL = URL(string: "https://github.com/arpitpardesi/Verse/issues") {
                                Link("Issues", destination: issuesURL)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
            .padding(24)
        }
    }
}
