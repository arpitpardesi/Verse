import SwiftUI

/// Redesigned Obsidian Liquid-Glass Menu Bar Studio Console for Verse.
struct MenuView: View {
    @ObservedObject var np = NowPlaying.shared
    @ObservedObject var lyrics = LyricsStore.shared
    @ObservedObject var updater = UpdateManager.shared
    @ObservedObject var lock = LockScreenController.shared

    @AppStorage(K.mode) private var mode = "island"
    @AppStorage(K.theme) private var theme = LyricTheme.bigWord.rawValue
    @AppStorage(K.artLyrics) private var artLyrics = true
    @AppStorage("lockScreenArt") private var lockScreenArt = true
    @AppStorage(K.artIsland) private var artIsland = true
    @AppStorage(K.artEffect) private var artEffect = "aura"
    @AppStorage(K.glow) private var glow = false
    @AppStorage(K.glowStyle) private var glowStyle = "rim"
    @AppStorage(K.glowWidth) private var glowWidth = 6.0
    @AppStorage(K.glowSync) private var glowSync = "audio"
    @AppStorage(K.record) private var record = false
    @AppStorage(K.recordStyle) private var recordStyle = "turntable"

    @State private var copiedCard = false
    @State private var wallpaperSet = false

    private var tint: Color { np.colors.first ?? Color(red: 1.0, green: 0.28, blue: 0.58) }
    private var activeTheme: LyricTheme { LyricTheme(rawValue: theme) ?? .bigWord }

    private let quickFeaturedThemes: [LyricTheme] = [
        .newspaper, .bookHighlight, .acidPop, .watermarkEcho, .editorialFlip,
        .stars, .kineticNeon, .cotodama, .horizon
    ]

    var body: some View {
        VStack(spacing: 11) {
            headerBar

            if updater.hasUpdate {
                updateBanner
            }

            nowPlayingCard

            displayModeSwitcher

            themeStudioCard

            visualsCard

            glowCard

            syncCard

            footerBar
        }
        .padding(14)
        .frame(width: 404)
        .background(
            ZStack {
                Color(red: 0.055, green: 0.058, blue: 0.080)
                    .opacity(0.96)
                RadialGradient(
                    colors: [tint.opacity(0.20), .clear],
                    center: .top,
                    startRadius: 0,
                    endRadius: 310
                )
            }
        )
        .preferredColorScheme(.dark)
    }

    // MARK: - Header Bar

    var headerBar: some View {
        HStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [tint, tint.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 22, height: 22)
                Image(systemName: "music.note.list")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text("Verse Studio")
                .font(.system(size: 14.5, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("v\(UpdateManager.shared.currentVersion)")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(tint)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(tint.opacity(0.16), in: Capsule())

            Spacer()

            HStack(spacing: 7) {
                if let track = np.track {
                    HStack(spacing: 4) {
                        Image(systemName: track.source == "Spotify" ? "waveform" : "apple.logo")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(track.source)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3.5)
                    .background(Color.white.opacity(0.08), in: Capsule())
                }

                Button {
                    lock.togglePreview()
                } label: {
                    Image(systemName: lock.isPreviewing ? "eye.slash.fill" : "lock.display")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(lock.isPreviewing ? tint : .white.opacity(0.75))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Toggle Lock Screen Desktop Preview")

                Button {
                    NotificationCenter.default.post(name: .verseSettings, object: nil)
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Open Verse Studio Settings")

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 24, height: 24)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Quit Verse")
            }
        }
    }

    // MARK: - OTA Update Banner

    var updateBanner: some View {
        Button {
            NotificationCenter.default.post(name: .verseSettings, object: nil)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(tint, in: Circle())

                VStack(alignment: .leading, spacing: 1) {
                    Text("Verse Update Ready")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                    Text("Click to install OTA update")
                        .font(.system(size: 10)).foregroundStyle(.white.opacity(0.68))
                }

                Spacer()

                Text("Install")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(tint, in: Capsule())
            }
            .foregroundStyle(.white)
            .padding(9)
            .background(tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(tint.opacity(0.45), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hero Now Playing Card

    var nowPlayingCard: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                CoverView(art: np.artwork, size: 56, radius: 12)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.24), lineWidth: 0.9))
                    .shadow(color: tint.opacity(0.35), radius: 10, y: 3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(np.track?.title ?? "Nothing playing")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(np.track?.artist ?? "Open Spotify or Apple Music")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(tint.opacity(0.95))
                        .lineLimit(1)

                    if let album = np.track?.album, !album.isEmpty {
                        Text(album)
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }
                }

                Spacer()

                if np.isPlaying {
                    EqualizerBars(tint: tint, height: 18)
                }
            }

            SeekBar(tint: tint, fg: .white)

            HStack(spacing: 26) {
                Button { np.command("previous track") } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)

                Button { np.command("playpause") } label: {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [tint, tint.opacity(0.80)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 36, height: 36)
                            .shadow(color: tint.opacity(0.55), radius: 8)
                        Image(systemName: np.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .offset(x: np.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)

                Button { np.command("next track") } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(13)
        .background {
            ZStack {
                Color(red: 0.045, green: 0.048, blue: 0.068).opacity(0.90)
                LinearGradient(colors: [tint.opacity(0.22), tint.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(LinearGradient(colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)], startPoint: .top, endPoint: .bottom), lineWidth: 0.9)
        )
    }

    // MARK: - Display Mode Switcher

    var displayModeSwitcher: some View {
        HStack(spacing: 5) {
            modePill("island", title: "Island", icon: "capsule.fill")
            modePill("lyrics", title: "Window", icon: "macwindow")
            modePill("fullscreen", title: "Full Screen", icon: "arrow.up.left.and.arrow.down.right")
            modePill("desktop", title: "Desktop", icon: "menubar.dock.rectangle")
        }
        .padding(4)
        .background(Color.black.opacity(0.42), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    func modePill(_ key: String, title: String, icon: String) -> some View {
        let selected = mode == key
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) { mode = key }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10.5, weight: selected ? .bold : .medium))
                Text(title).font(.system(size: 10.5, weight: selected ? .bold : .medium, design: .rounded))
            }
            .foregroundStyle(selected ? .white : .white.opacity(0.58))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(
                Group {
                    if selected {
                        RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                            .fill(LinearGradient(colors: [tint.opacity(0.80), tint.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                            .overlay(RoundedRectangle(cornerRadius: 8.5, style: .continuous).stroke(Color.white.opacity(0.28), lineWidth: 0.7))
                            .shadow(color: tint.opacity(0.35), radius: 5)
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Theme Studio Card (With Quick Featured Chips & All 53 Categorized Themes)

    var themeStudioCard: some View {
        VStack(spacing: 9) {
            HStack(spacing: 6) {
                Label("Theme", systemImage: activeTheme.icon)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.90))

                Spacer()

                Button { cycleThemeStep(-1) } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)

                Menu {
                    ForEach(LyricTheme.Category.allCases) { cat in
                        Section(cat.rawValue) {
                            ForEach(LyricTheme.allCases.filter { $0.category == cat }) { th in
                                themeItem(th)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(activeTheme.title)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.11), in: Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.8))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button { cycleThemeStep(1) } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 22, height: 22)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)

                Button { cycleThemeRandom() } label: {
                    Image(systemName: "shuffle")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(tint)
                        .frame(width: 22, height: 22)
                        .background(tint.opacity(0.16), in: Circle())
                }
                .buttonStyle(.plain)
                .help("Surprise Theme")
            }

            // Quick-Tap Featured & New Editorial Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(quickFeaturedThemes) { th in
                        let sel = (theme == th.rawValue)
                        Button {
                            withAnimation(.spring(response: 0.25)) { theme = th.rawValue }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: th.icon).font(.system(size: 9, weight: .bold))
                                Text(th.title).font(.system(size: 10, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(sel ? .white : .white.opacity(0.72))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(sel ? tint.opacity(0.85) : Color.white.opacity(0.07), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(sel ? 0.30 : 0.10), lineWidth: 0.7))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    private func themeItem(_ th: LyricTheme) -> some View {
        Button {
            withAnimation(.spring(response: 0.28)) { theme = th.rawValue }
        } label: {
            HStack {
                Label(th.title, systemImage: th.icon)
                if theme == th.rawValue {
                    Spacer()
                    Image(systemName: "checkmark")
                }
            }
        }
    }

    private func cycleThemeStep(_ delta: Int) {
        let all = LyricTheme.allCases
        guard let cur = all.firstIndex(of: activeTheme) else { return }
        let nextIdx = (cur + delta + all.count) % all.count
        withAnimation(.spring(response: 0.28)) { theme = all[nextIdx].rawValue }
    }

    private func cycleThemeRandom() {
        let all = LyricTheme.allCases
        if let next = all.filter({ $0.rawValue != theme }).randomElement() {
            withAnimation(.spring(response: 0.28)) { theme = next.rawValue }
        }
    }

    // MARK: - Visuals & Effects Cards

    var visualsCard: some View {
        VStack(spacing: 7) {
            HStack {
                Toggle(isOn: $artLyrics) {
                    Label("Backdrop Art", systemImage: "photo.fill")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                }
                .toggleStyle(.switch).controlSize(.small)
                Spacer()
                if artLyrics {
                    Picker("", selection: $artEffect) {
                        ForEach(ArtEffect.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.menu).labelsHidden().frame(width: 128).controlSize(.small)
                }
            }

            HStack {
                Toggle(isOn: $artIsland) {
                    Label("Notch Art", systemImage: "capsule.portrait")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                }
                .toggleStyle(.switch).controlSize(.small)

                Spacer()

                Toggle(isOn: $lockScreenArt) {
                    Label("Lock Art", systemImage: "lock.display")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                }
                .toggleStyle(.switch).controlSize(.small)
                .onChange(of: lockScreenArt) { _, _ in
                    LockScreenController.shared.syncWallpaperState()
                }
            }

            HStack {
                Toggle(isOn: $record) {
                    Label("Desktop Vinyl", systemImage: "record.circle")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                }
                .toggleStyle(.switch).controlSize(.small)
                Spacer()
                if record {
                    Picker("", selection: $recordStyle) {
                        Text("Turntable").tag("turntable")
                        Text("Sleeve").tag("sleeve")
                        Text("Aura").tag("aura")
                    }
                    .pickerStyle(.menu).labelsHidden().frame(width: 110).controlSize(.small)
                }
            }
        }
        .foregroundStyle(.white.opacity(0.88))
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    var glowCard: some View {
        VStack(spacing: 7) {
            HStack {
                Toggle(isOn: $glow) {
                    Label("Edge Beat Glow", systemImage: "sparkles")
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(glow ? tint : .white.opacity(0.88))
                }
                .toggleStyle(.switch).controlSize(.small)

                Spacer()

                if glow {
                    Picker("", selection: $glowStyle) {
                        Text("Border Glow").tag("border")
                        Text("Orbital Beam").tag("rim")
                        Text("Spectrum").tag("spectrum")
                        Text("Flares").tag("corners")
                        Text("Aurora").tag("aurora")
                        Text("Laser").tag("laser")
                        Text("Plasma").tag("plasma")
                        Text("Stardust").tag("stardust")
                    }
                    .pickerStyle(.menu).labelsHidden().frame(width: 118).controlSize(.small)
                }
            }

            if glow {
                HStack(spacing: 8) {
                    Text("Size").font(.system(size: 10.5)).foregroundStyle(.white.opacity(0.6))
                    Slider(value: $glowWidth, in: 1...30, step: 1).controlSize(.mini)
                    Text("\(Int(glowWidth))pt").font(.system(size: 10, weight: .bold, design: .monospaced)).frame(width: 30, alignment: .trailing)

                    Picker("", selection: $glowSync) {
                        Text("Audio").tag("audio")
                        Text("BPM").tag("bpm")
                        Text("Lines").tag("lyrics")
                        Text("Breath").tag("smooth")
                    }
                    .pickerStyle(.menu).labelsHidden().frame(width: 78).controlSize(.mini)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    var syncCard: some View {
        HStack(spacing: 6) {
            Label("Sync", systemImage: "timer")
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            Button { lyrics.nudge(-1) } label: { Text("−1s").font(.system(size: 10, weight: .bold, design: .monospaced)) }
                .buttonStyle(.bordered).controlSize(.mini)
            Button { lyrics.nudge(-0.1) } label: { Text("−.1").font(.system(size: 10, weight: .bold, design: .monospaced)) }
                .buttonStyle(.bordered).controlSize(.mini)
            Button { lyrics.offset = 0.0 } label: {
                Text(abs(lyrics.offset) < 0.01 ? "SYNC" : String(format: "%+.1fs", lyrics.offset))
                    .monospacedDigit()
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(abs(lyrics.offset) < 0.01 ? Color.green : tint)
                    .frame(width: 46)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            Button { lyrics.nudge(0.1) } label: { Text("+.1").font(.system(size: 10, weight: .bold, design: .monospaced)) }
                .buttonStyle(.bordered).controlSize(.mini)
            Button { lyrics.nudge(1) } label: { Text("+1s").font(.system(size: 10, weight: .bold, design: .monospaced)) }
                .buttonStyle(.bordered).controlSize(.mini)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 0.8))
    }

    var footerBar: some View {
        HStack(spacing: 8) {
            Button {
                Sharing.copyCard()
                withAnimation(.spring(response: 0.3)) { copiedCard = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.spring(response: 0.3)) { copiedCard = false }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: copiedCard ? "checkmark" : "square.and.arrow.up")
                    Text(copiedCard ? "Copied" : "Share Card")
                }
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(copiedCard ? Color.green : .white.opacity(0.88))
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(Color.white.opacity(0.09), in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                Sharing.setWallpaper()
                withAnimation(.spring(response: 0.3)) { wallpaperSet = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.spring(response: 0.3)) { wallpaperSet = false }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: wallpaperSet ? "checkmark" : "photo.artframe")
                    Text(wallpaperSet ? "Applied" : "Wallpaper")
                }
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(wallpaperSet ? Color.green : .white.opacity(0.88))
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(Color.white.opacity(0.09), in: Capsule())
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                NotificationCenter.default.post(name: .verseSettings, object: nil)
            } label: {
                HStack(spacing: 4) {
                    Text("Studio")
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(tint)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(tint.opacity(0.16), in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}
