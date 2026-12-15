# Verse 🎵

> **Free, real-time synchronized lyrics, Dynamic Island notch player, unified macOS Lock Screen hub, audio-reactive ambient edge visualizer, and living kinetic typography engine for macOS 14+**

[![macOS 14.0+](https://img.shields.io/badge/macOS-14.0%2B%20Sonoma%20%2F%20Sequoia-black?style=flat&logo=apple)](https://www.apple.com/macos/)
[![Swift 5.9](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat&logo=swift&logoColor=white)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Zero External Dependencies](https://img.shields.io/badge/Dependencies-Zero-success.svg)](#architecture--tech-stack)
[![Lyrics by LRCLIB](https://img.shields.io/badge/Lyrics-LRCLIB-blueviolet.svg)](https://lrclib.net)
[![Privacy 100% Local](https://img.shields.io/badge/Privacy-100%25%20Local-brightgreen.svg)](#privacy--security)

**Verse** transforms your Mac into an immersive musical canvas. Featuring 53 synchronized lyric themes across 7 categories, a redesigned Verse Studio control console, hardware-aligned Dynamic Island notch integration, a native macOS Lock Screen player, living canvas animations, audio-reactive edge glow, fine art wallpapers, tactile typing feedback, and a 100% private offline listening diary.

Built natively in pure Swift & SwiftUI with **zero external dependencies**, **zero configuration**, and **zero accounts or API keys required**.

---

```
                       MacBook Display Notch
                   ┌───────────────────────────┐
      [Cover Art]  │     Camera & Sensors      │  [||||] Equalizer
     ──────────────┴───────────────────────────┴──────────────────
                  "Somewhere only we know..."
               ◄── Live Synced Lyric Subtitle ──►
```

---

## ⚡ Quick Navigation

- [✨ Editorial, Pop & Reel Signature Themes](#-signature-reel--full-screen-themes)
- [🎤 53 Living Canvas Lyric Themes Across 7 Categories](#-53-living-canvas-lyric-themes)
- [🎛️ Redesigned Verse Studio UI & Universal Theme Switchers](#️-redesigned-verse-studio-ui--universal-theme-switchers)
- [🔒 Unified macOS Lock Screen Player & Face Unlock](#-unified-macos-lock-screen-player--face-unlock)
- [🏝️ Dynamic Island & True Notch Geometry](#️-dynamic-island--true-notch-geometry)
- [⚡ Audio-Reactive Beat Glow](#-audio-reactive-beat-glow)
- [🎨 Atmospheric Album Art Backgrounds](#-atmospheric-album-art-backgrounds)
- [🪟 5 Versatile Display Modes](#-5-versatile-display-modes)
- [💽 Desktop Vinyl Widget](#-desktop-vinyl-widget)
- [⌨️ Michael (Typing Buddy)](#️-michael-typing-buddy)
- [🖼️ Curated Fine Art Wallpapers](#️-curated-fine-art-wallpapers)
- [📊 Private Local Listening Diary](#-private-local-listening-diary)
- [⛅ Integrated Weather Forecast](#-integrated-weather-forecast)
- [🚀 Quick Start & Installation](#-quick-start)
- [🔄 Automated Release Workflows](#-releasing-updates-automated-methods)
- [🛠️ Architecture & Tech Stack](#️-architecture--tech-stack)
- [🔐 Permissions & Privacy](#-permissions--privacy)

---

## 🎬 Signature Reel & Full-Screen Themes

Verse features bespoke editorial, print, and cinematic themes inspired by iconic kinetic typography reels, meticulously built with native SwiftUI vector graphics, real-time particle systems, progressive chisel-tip ink wipes (`HighlighterWipeWord`), and 3D perspective transforms:

| Theme | Visual Architecture & Dynamic Physics |
|---|---|
| **Daily Newspaper** 📰 | **Archival Broadsheet (`THE DAILY VERSE`)**: Textured newsprint front page featuring edition/date masthead, multi-column editorial dispatch with drop-cap context, monochrome press artwork plate, continuous inverted breaking-news wire ticker, acoustic press sparklines, and progressive chisel-tip yellow editorial highlighter sweeps across sung words. |
| **Book Page Highlighter** 📖 | **Lit Macro Literary Spread**: Full-bleed aged periwinkle paper texture with hardcover spine crease depth, running book folios, background serif prose that softly blurs around focus, and bold cobalt inline sung phrases lit under a real-time sweeping yellow highlighter stroke. |
| **Acid Lime & Cobalt** ⚡ | **High-Contrast Pop Polarity**: Alternating electric chartreuse-lime and deep cobalt canvases on lyric transitions, contextual eyebrow verses, radiating speed-line warp streaks, and translucent kinetic typography echoes. |
| **Frost Watermark Echo** ❄️ | **Oversized Drifting Editorial Type**: Luminous icy-white radial canvas pairing razor-sharp obsidian geometric lyrics with an expansive `3.0x` drifting slate-blue background watermark and running perimeter ticker. |
| **Editorial Polarity Flip** 🏛️ | **Didone Print Monolith**: Condensed high-contrast all-caps Didone display serif with editorial issue headers, cleanly flipping polarity between crisp gallery white and obsidian black on every line change. |
| **Kinetic Neon Cascade** ⚡ | **3D Cascading Typography Stream**: Lyric words cascade downward in a continuous 3D perspective depth stream (`tiltAngle`, `offset(y)`, depth blur, scale, and z-index). The active word pops into the foreground scaled to a massive 74pt heavyweight font with a 4-tier luminous neon tube glow, white-hot core, and floating background ember particles drifting upward. |
| **Apple Maps Live Activity** 🗺️ | **Authentic iOS Navigation Experience**: High-fidelity 3D satellite perspective map card featuring isometric city blocks with illuminated rooftops and dark shadowed walls, glowing highway arteries with moving traffic light dots, curved water body, elevated 3D purple beacon pin with double concentric pulsing sonar rings, frosted glass header, and ambient screen perimeter glow. |
| **iMessage Chat Bubbles** 💬 | **Living Messages Conversation**: Authentic Apple curved speech bubble tails (custom `AppleBubbleShape` with bottom-right tails for outgoing and bottom-left for incoming). iOS blue gradient outgoing bubbles and graphite incoming bubbles float freely in space with spring pop physics (`response: 0.38, dampingFraction: 0.75`), subtle perimeter ambient glow, and an animated "Delivered" receipt. |
| **Audio Corona Orb** 🪐 | **360° Celestial Spectrum & Kinetic Reveal**: Central rotating album orb encircled by 72 pulsating radial frequency spectrum bars, set against an atmospheric curved planetary horizon arc. Lyrics render with an explosive **word-by-word kinetic reveal**, transitioning smoothly from hollow outline to glowing solid typography on every vocal beat. |
| **Full-Screen Kinetic Poster** 📐 | **Expansive Swiss Typography Grid**: Utilizes 100% of the display canvas with giant background watermark drift, multi-angle kinetic lyric columns, live 8-band audio equalizer bars, and technical coordinate HUD markers. Designed for large monitors and distraction-free ambient listening. |
| **Zero-Gravity Word Float** 🫧 | **Zero-G Cosmic Physics**: Lyric words float and drift organically across the entire screen canvas like zero-gravity cosmic capsules. As each word is sung, it magnetically pulls to the screen center with an explosive neon flare before gently drifting outward into orbit. |
| **Hyperdrive 3D Warp Tunnel** 🚀 | **Deep 3D Warp Field**: Sci-fi warp tunnel with radiating star streaks speeding into the distance. Sung lyrics rush forward from deep 3D Z-perspective and punch through the viewport at the vocal beat with an expansive neon shockwave. |
| **Spacious Star Constellation** ✨ | **Expanded Celestial Geometry**: Spans 8% to 92% screen width and 14% to 85% screen height with Lock Screen clock/avatar collision avoidance. Active lyrics ignite as glowing star beacons synced with natural syllable-weighted vocal pacing and connected by luminous photon filaments and a traveling target reticle. |

---

## 🎤 53 Living Canvas Lyric Themes

Every theme in Verse is a **living canvas** utilizing the full display surface with smooth 60 FPS continuous animations, crisp syllable-weighted word-level sync (`computeWordPacing`), audio-reactive background glows/equalizers, and dynamic palette extraction from the current album artwork across **7 curated categories**:

### 📰 Editorial & Pop Themes
- **Daily Newspaper** (`newspaper`): Broadsheet front page with masthead, drop-cap dispatch, wire ticker, and progressive highlighter ink sweep.
- **Book Page Highlighter** (`bookHighlight`): Tactile hardcover book spread with spine shading and inline chisel-tip highlighter wipe.
- **Acid Lime & Cobalt** (`acidPop`): Chartreuse/cobalt polarity flips, eyebrow lyrics, and radiating speed rays.
- **Frost Watermark Echo** (`watermarkEcho`): Icy radial studio canvas with `3.0x` parallax watermark echo and margin ticker.
- **Editorial Polarity Flip** (`editorialFlip`): Didone display serif alternating cleanly between alabaster white and obsidian black.
- **Magazine** (`magazine`): High-fashion editorial spread with oversized volume index, warm reading light sweeps, two-column grid, and drop-cap initials.

### 🌟 Signature Reel & Full-Screen Themes
- **Kinetic Neon Cascade** (`kineticNeon`): Words flowing down in 3D depth with foreground neon pop.
- **Apple Maps Live Activity** (`appleMaps`): Full-bleed 3D isometric city blocks, glowing highways, and pulsing radar pin.
- **iMessage Chat Bubbles** (`imessage`): Authentic iOS curved bubbles, spring pop physics, and delivered receipt.
- **Audio Corona Orb** (`audioCorona`): 360° radial frequency corona, planet horizon arc, and word-by-word reveal.
- **Full-Screen Kinetic Poster** (`kineticGrid`): Giant watermark drift, multi-angle columns, and 8-band EQ.
- **Zero-Gravity Word Float** (`zeroGravity`): Organic floating capsules with magnetic center attraction.
- **Hyperdrive 3D Warp Tunnel** (`hyperTunnel`): Deep 3D star streak tunnel with explosive Z-axis lyric punch.

### 📻 Retro & Hardware Themes
- **Cassette** (`cassette`): 1980s Walkman cassette tape with dual spinning geared sprockets, moving magnetic tape, and prominent lyrics deck.
- **Classic Pod** (`ipod`): 2000s iPod Classic with backlit LCD display, classic Chicago typography, diamond playback scrubber, and click wheel.
- **CD Disc** (`disc`): Picture-disc compact disc with live spinning album artwork, shimmering rainbow diffraction reflections, and clear spindle hub.
- **Vinyl Turntable** (`vinyl`): High-fidelity spinning vinyl record turntable with micro-grooves, light gleams, tone-arm, and side lyrics.
- **Typewriter** (`typewriter`): Tactile mechanical typewriter aesthetic with animated carriage ruler and monospaced character pacing.
- **Cinema** (`cinema`): Anamorphic 2.39:1 widescreen bars with running live audio waveform oscilloscope and film timecode.

### 💡 Cosmic, Cyber & Atmospheric Themes
- **Stars Constellation** (`stars`): Full-sky celestial star nodes, photon chords, traveling reticle, and syllable-weighted vocal sync.
- **Celestial Horizon** (`horizon`): Deep cosmic midnight backdrop with stardust drift and sinusoidal frequency ribbons.
- **Aura** (`aura`): Living ambient backdrop with three fluid, blurred color orbs undulating to the music with chromatic breathing glow.
- **Neon Studio** (`neon`): Retro neon sign on dark acrylic mount with electrical micro-flicker and live on-air indicator.
- **Spotlight** (`spotlight`): Conical overhead beam cutting through atmospheric haze with floor light pool and cast shadows.
- **Synthwave** (`synthwave`): Neon Outrun 1984 wireframe horizon grid speeding into distance with glowing segmented vector sunset.
- **Whisper** (`whisper`): Multi-line focal depth with gentle ethereal mist drift where inactive verses blur into the atmosphere.
- **Prism** (`prism`): Rhythmic chromatic aberration splitting into RGB channels on active lines.
- **Aurora** (`aurora`): Shimmering multi-hue northern lights gradient typography.
- **Minimal** (`minimal`): Apple Music-style continuous vertical flowing stream with breathing beacon dot and progressive blur.
- **Lens** (`lens`): Optical focus pull and dynamic bokeh gradient highlighting the active line.
- **Wave / Liquid / Zen**: Sinusoidal liquid motion, flowing fluid typography, and Japanese minimalist sumi-e water-drop ripples.

### ⚡ Kinetic Type & COTODAMA Suite
- **Big Words / Big Lines / Jumble / Pop / Echo / Poster / Metric / Karaoke**: High-impact kinetic word stages, spatial repulsion clouds, bokeh scatter, live metric waveform traces, and progressive karaoke sweeps.
- **Terminal / Matrix / Quantum / Cyberpunk / Glitch / Orbit**: Phosphor katakana rain, tilted orbital rings, chromatic HUD brackets, and CRT scanlines.
- **COTODAMA Suite** (`cotodama`, `cotodamaVisualizer`, `cotodamaCanvas`, `cotodamaFlow`, `cotodamaBeat`, `cotodamaBox`): Inspired by the COTODAMA Lyric Speaker, featuring dedicated registration beam canvases, kinetic strobe beat framing, and typographic speaker engines.

---

## 🎛️ Redesigned Verse Studio UI & Universal Theme Switchers

Verse features a unified **Verse Studio** interface across every surface:
- **Verse Studio Preferences (`940×680`)**: Resizable obsidian frosted window with album-tinted sidebar pills, a pinned live Now Playing mini-player, real-time theme search, **7 category filter chips**, and a live animating Stage Preview banner.
- **Menu Bar Console**: Instant category-grouped theme picker alongside a horizontal one-tap **Featured Themes** strip and quick display toggles.
- **Lyrics Window Floating HUD**: Hover-activated translucent chrome with quick `<` / `>` theme stepper buttons and categorized theme menu.
- **Expanded Dynamic Island**: Direct categorized theme selector right inside the expanded notch header.

---

## 🔒 Unified macOS Lock Screen Player & Face Unlock

Verse seamlessly integrates with the native macOS Lock Screen without replacing your lock screen or creating an artificial lock window:

```
                      10:42
             Tuesday, November 30

           ┌───────────────────────┐
           │   [Album]  Song Name  │   ◄── Centered Beneath Notch
           │   "Active live lyric" │
           │   ◀◀   ▶   ▶▶  0:42   │
           └───────────────────────┘

                [User Avatar]
                Touch ID or Enter Password
```

- **True macOS Lock Screen Fidelity**: In `.cinematicClock` mode, the native macOS clock, date, system widgets, user avatar, Touch ID prompt, and password field remain **100% visible, fully interactive, and completely unobstructed**.
- **Dynamic Backdrop Art Engine**: Automatically renders high-contrast, Retina 2x cinematic artwork into the native desktop/lock screen wallpaper upon locking, and **seamlessly restores your original desktop wallpaper when unlocked**.
- **All Themes on Lock Screen**: Switch seamlessly between Reel Signatures (Kinetic Neon, Apple Maps, iMessage, Corona Orb, Stars, Kinetic Poster, Zero-G, Hyper Tunnel) and core themes directly on your lock screen with zero horizontal clipping.
- **7 Atmospheric Backdrop Effects**: Customize your lock screen wallpaper with `Cinematic`, `Aura`, `Soft Blur`, `Duotone`, `Split`, `Full Art`, or `Ken Burns` motion.
- **Compact Card with Subtle Synced Lyrics**:
  - Smooth active-line scaling, soft accent glow, and automatic line-by-line scrolling.
  - Interactive scrubbable seek bar with elapsed and remaining timestamps.
  - Complete playback controls (Previous, Play/Pause, Next).
- **Desktop Preview**: Test and customize your lock screen appearance anytime from within macOS using the in-app preview toggle in **Settings → Lock Screen**, complete with a dedicated preview digital clock.
- **Face Unlock (Beta)**:
  - Uses the built-in FaceTime HD camera and Apple Vision framework (`VNDetectFaceRectanglesRequest`) to detect the user's face at the lock screen.
  - Automatically unlocks your Mac using locally encrypted Keychain credentials.
  - **100% Local Security**: Password never leaves your machine; camera frames are processed ephemerally in-memory and immediately discarded.

---

## 🏝️ Dynamic Island & True Notch Geometry

- **Hardware-Aware Notch Integration**: Uses macOS display auxiliary area APIs (`auxiliaryTopLeftArea` / `auxiliaryTopRightArea`) to query real camera cutout geometry:
  - **Left Ear**: Displays current album artwork (or music source badge when expanded).
  - **Center Cutout**: Accurately offset with zero content hidden beneath the physical camera housing.
  - **Right Ear**: Real-time animated audio equalizer bars and live weather indicator.
  - **Lyric Subtitle**: Live synced lyrics positioned cleanly beneath the notch.
- **Floating Island Mode**: Automatically selected for external displays, Mac mini, Mac Studio, Mac Pro, and non-notch MacBooks. Renders as a sleek floating pill capsule.
- **Hover-to-Expand**: Glide your cursor over the notch or island (or click) to reveal full media controls:
  - High-resolution album artwork with optional atmospheric background art effects.
  - Interactive scrubbable seek bar with live timestamp readouts.
  - Play, pause, previous, next, and mini volume slider.
  - Dual-line synchronized lyric preview (current active line + upcoming line).
  - 6-hour weather forecast strip.

---

## ⚡ Audio-Reactive Beat Glow

Turn your entire display into an ambient music visualizer:

- **Live System Audio Analysis**: Powered by Apple's `ScreenCaptureKit` (`AudioReactor`), Verse analyzes output audio in real time without using your microphone.
- **Punchy Bass & Transient Tracking**: Glow pulse and intensity directly couple to low-end bass kicks, 808s, and transient drops (`pow(smp.low * 1.3, 1.4)`), expanding perimeter light bloom dynamically.
- **Dynamic Breathing Floor**: Ambient glow softly breathes during gentle passages and flares up instantly during energetic drops.
- **Intelligent Groove Synthesis Fallback**: When audio loopback capture is uncalibrated or quiet, Verse automatically synthesizes musical rhythm matching song position and tempo cadence, ensuring the glow never flatlines.
- **8 Borderless Glow Styles**:
  - **Border Glow**: Pure atmospheric multi-tier Ambilight bloom hugging display bezels with zero harsh borders or wireframes.
  - **Orbital Beam**: Sleek circulating radiant chromatic light stream sweeping around the display perimeter.
  - **Spectrum Pulse**: Dynamic acoustic light pillars rising from the display bezels with frequency-band energy interpolation.
  - **Corner Flares**: Soft atmospheric quadrant flares anchored in the display corners pulsing to bass and treble.
  - **Aurora Borealis**: Organic multi-harmonic northern-lights curtains rising smoothly from the bottom edge.
  - **Laser Pulse**: High-velocity counter-propagating perimeter laser streaks with explosive collision flares on bass transients.
  - **Plasma Flow**: Turbulent undulating solar plasma eddies with fluid multi-wave chromatic displacement.
  - **Cosmic Embers**: Mesmerizing field of floating starlight motes and embers dancing along display margins and drifting inward on bass drops.
- **4 Beat Sync Modes**: **Live Audio** (DSP bass beat detection), **Tempo (BPM)**, **Lyric Lines**, or **Breathing (Smooth)**.
- **Fine-Tuned Customization**: Adjust intensity, border width, audio sensitivity, and color mode (Album Palette, Warm Gold, Moonlight, Cyberpunk Neon, Rainbow, or custom accents).

---

## 🎨 Atmospheric Album Art Backgrounds & Living Cover Motion

Add rich visual depth behind lyrics, on the lock screen, and inside the Island with 11 selectable effects and living cover animation:

- **Living Cover Animation**: Brings physical album artwork to life with subtle 3D gyroscopic perspective tilt, diagonal holographic lacquer specular sheen sweeps, audio-reactive bass kick breathing (`scaleEffect(1.0 + bump)`), tactile bevel highlights, and ambient chromatic aura.
- **Living Canvas (Animated)**: Suspends the 3D animated album cover in the center of the display with expanding acoustic beat ripples, cosmic stardust particle drift, and deep atmospheric backdrops.
- **Liquid Chroma Waves**: Undulating, turbulent 3D fluid liquid color mesh generated directly from the album artwork's dominant palette, reacting dynamically to audio frequencies.
- **Celestial Particle Galaxy**: Swirling galaxy of 128 starlight and nebular particles mapped to the album colors, expanding into orbital shockwaves on bass drops.
- **Prismatic Glass Refraction**: Crystalline diamond glass refraction with RGB chromatic aberration split layers, rotating facets, and rainbow specular sweeps.
- **Cinematic**: Photographic silver-gelatin monochrome contrast with slow Ken Burns drift, soft perimeter vignette, and an authentic sweeping celestial light beam cutting through atmospheric haze.
- **Aura**: Multi-layered ambient chromatic bloom with fluid orbiting color orbs and radial gradients.
- **Soft Blur**: Heavy 60px atmospheric blur with gentle scrim.
- **Full Art**: Crisp artwork with subtle gradient vignette.
- **Ken Burns**: Slow, cinematic panning and zoom camera motion.
- **Duotone**: Saturated dual-tone monochrome wash matching the album's primary accent color.
- **Split**: Elegant modern asymmetrical layout with lateral gradient fade across the canvas.
- Features dedicated toggles for the Lyrics window, Island, Lock Screen, and adjustable dimming sliders.

---

## 🪟 5 Versatile Display Modes

Switch modes at any time from the menu bar extra or Settings:

1. **Island (Notch)**: Compact or expanded capsule attached to the notch or floating at the top of your display.
2. **Lyrics Window**: A movable, floating window (`760×440`) that stays pinned above your active apps while working or coding, featuring hover-activated top and bottom floating control bars.
3. **Full Screen**: Immersive distraction-free lyric visualizer for parties, sing-alongs, or ambient displays.
4. **Desktop Overlay**: Pins live lyrics directly onto your wallpaper beneath all active windows (`CGWindowLevelForKey(.desktopWindow) + 1`).
5. **Hidden**: Keeps Verse running silently in the background for private listening statistics.

---

## 💽 Desktop Vinyl Widget

- **Interactive Vinyl Turntable**: Sits directly on your desktop wallpaper. The vinyl physically spins in sync with playback, freezes on pause, and tracks seeks:
  - **Turntable**: Includes an animated tonearm that lowers into the groove during playback.
  - **Record Sleeve**: The spinning vinyl disc slides smoothly out of the album cover jacket.
  - **Aura Cover**: Album cover suspended over an ambient glowing color aura.

---

## ⌨️ Michael (Typing Buddy)

- **Real-Time WPM Speedometer**: Calculates typing speed (Words Per Minute) in real time and tracks lifetime keystrokes.
- **Interactive Bouncing Keycap**: 3D keycap icon that physically animates on every keypress.
- **4 Tactile Soundpacks**:
  - **Mechanical Tactile Switch**: Satisfying mechanical keyboard clacks.
  - **Vintage Typewriter**: Classic metal hammer strikes.
  - **Retro Terminal Click**: Nostalgic 80s computer clicks.
  - **Silent**: Visual and haptic feedback without sound.
- **Privacy Guarantee**: Verse only records ephemeral timestamps to compute speed—it **never** reads, logs, or stores typed characters.

---

## 🖼️ Curated Fine Art Wallpapers

- **Masterpiece Gallery**: Built-in collection of 8 fine art masterpieces adapted for modern displays:
  - *The Starry Night* (Vincent van Gogh, 1889)
  - *Water Lilies* (Claude Monet, 1916)
  - *The Great Wave off Kanagawa* (Katsushika Hokusai, 1831)
  - *Wanderer above the Sea of Fog* (Caspar David Friedrich, 1818)
  - *The Kiss* (Gustav Klimt, 1908)
  - *Girl with a Pearl Earring* (Johannes Vermeer, 1665)
  - *Impression, Sunrise* (Claude Monet, 1872)
  - *Composition VIII* (Wassily Kandinsky, 1923)
- **Auto-Cycle Timer**: Automatically rotates your wallpaper **Hourly**, **Daily**, or on track change.
- **Album Palette Wallpaper**: 1-click generation of abstract blurred wallpapers matching the currently playing album's dominant colors.

---

## 📊 Private Local Listening Diary

- **100% Offline & Private**: Stored locally in `~/Library/Application Support/Verse/diary.json`.
- **Zero Telemetry**: No third-party servers, no analytics, no tokens, no tracking.
- **Listening Insights**:
  - Total listening time: **Today**, **This Week**, and **All-Time**.
  - Ranked charts for your **Top 5 Artists** and **Top 5 Songs** with visual progress bars.

---

## ⛅ Integrated Weather Forecast

- Free weather integration powered by [Open-Meteo](https://open-meteo.com/) (no API key required).
- Add your city in **Settings → Island** to display:
  - Current temperature & dynamic weather symbol (SF Symbols)
  - Daily high / low temperatures
  - 6-hour hourly temperature forecast strip right inside the expanded Island

---

## 🎧 Supported Music Players

Verse automatically monitors and synchronizes with:
- **Spotify** (official macOS desktop app)
- **Apple Music** (native macOS Music app)

When music starts playing in either app, Verse detects the active player automatically via lightweight AppleScript bridging.

---

## 🚀 Quick Start

### Prerequisites
- macOS 14.0 (Sonoma) or later
- Apple Silicon (M1/M2/M3/M4) or Intel Mac
- Xcode Command Line Tools:
  ```bash
  xcode-select --install
  ```

### Installation (1-Command Build)

Clone this repository and run the included build script:

```bash
git clone https://github.com/arpitpardesi/Verse.git
cd Verse
chmod +x build.sh
./build.sh
```

`build.sh` compiles the release binary via Swift Package Manager, bundles it into a standalone `Verse.app`, signs it ad-hoc, and launches it.

To keep it permanently, drag `Verse.app` to your `/Applications` folder:
```bash
mv Verse.app /Applications/
```

---

## 🔄 Releasing Updates (Automated Methods)

Verse supports two fully automated workflows for shipping Over-The-Air updates:

### ⚡ Method 1: Local 1-Command Release (`release.sh`)
Builds, signs, upgrades your local `/Applications/Verse.app`, packages `Verse.zip`, tags git, and pushes to GitHub in one command:

```bash
./release.sh <version> ["Optional release notes"]

# Example:
./release.sh 2.4 "Full-screen kinetic themes, living canvas animations, and lock screen revamp"
```

**What `./release.sh` executes automatically:**
1. **Version Bumping**: Updates `CFBundleShortVersionString` and `CFBundleVersion` in `build.sh` and `AppInfo.version` in `Sources/Verse/Core.swift`.
2. **Production Compilation**: Builds release binary (`swift build -c release`) and codesigns `Verse.app`.
3. **Archive Generation**: Packages `Verse.zip` using Apple `/usr/bin/ditto` (preserving file modes, symlinks, and code signature hashes).
4. **Local In-Place Upgrade**: If `/Applications/Verse.app` exists on your Mac, it gracefully terminates the old process, replaces the app bundle, strips quarantine attributes, and relaunches the new version.
5. **Git Version Tagging & Changelog**: Commits version changes alongside `CHANGELOG.md`, creates an annotated git tag (e.g. `v2.4`), and pushes both `main` and the tag to GitHub.
6. **Release Publishing**:
   - If GitHub CLI (`gh`) is installed: Publishes the GitHub release and attaches `Verse.zip` immediately.
   - If `gh` is not installed: Pushing the tag automatically triggers **Method 2 (GitHub Actions)** in the cloud.

---

### ☁️ Method 2: Cloud CI/CD Automation (GitHub Actions)
Builds, packages, and attaches `Verse.zip` directly on GitHub's cloud runners whenever a version tag is pushed:

```bash
# Push any version tag to trigger cloud release:
git tag v2.4
git push origin v2.4
```

Or trigger it on the web:
1. Navigate to your repository on GitHub: **Actions** → **Release Verse** → **Run workflow**.
2. Enter the version tag (e.g. `v2.4`) and click **Run workflow**.

**What the Cloud Pipeline ([.github/workflows/release.yml](.github/workflows/release.yml)) does:**
1. Spins up a clean Apple Silicon runner (`macos-14`).
2. Checks out the repository and compiles the release binary via Swift Package Manager.
3. Packages `Verse.app` with icons, entitlements, and ad-hoc code signature.
4. Zips `Verse.app` into `Verse.zip`.
5. Creates the GitHub Release, attaches `Verse.zip`, and automatically generates release notes from your commit history.

---

## 🛠️ Architecture & Tech Stack

Verse is built with performance, security, and battery efficiency as primary design goals:

```
Sources/Verse/
├── VerseApp.swift       # Application delegate, NSPanel windowing & lifecycle
├── Core.swift           # Notch geometry, 53 LyricTheme enums, 7 categories & syllable word pacing
├── NowPlaying.swift     # Non-blocking background AppleScript engine with PLL clock smoothing
├── Lyrics.swift         # LRCLIB client, Enhanced LRC (<mm:ss.xx>), [offset:ms] & track cadence analysis
├── LyricsChrome.swift   # Hover-activated floating HUD bar with quick theme stepper
├── Themes.swift         # 53 living canvas typography lyric themes & full-screen engines
├── ReelThemes.swift     # Newspaper, Book Highlighter, Acid Pop, Watermark, Editorial Flip & Reel Themes
├── Art.swift            # Living Canvas, Liquid Chroma, Galaxy, Prismatic & atmospheric backdrops
├── Island.swift         # Dynamic Island (Notch & Floating), seeker, media & categorized theme switcher
├── Glow.swift           # ScreenCaptureKit live audio reactor & edge glow renderer
├── Record.swift         # Vinyl record desktop widget (Turntable, Sleeve, Aura)
├── LockScreen.swift     # Unified macOS Lock Screen player, wallpaper composer & preview
├── FaceUnlock.swift     # FaceTime HD camera & Vision framework face unlock manager
├── Wallpapers.swift     # Fine art masterpiece wallpaper gallery & scheduler
├── TypingBuddy.swift    # Michael typing speed (WPM) monitor & mechanical sound engine
├── AirPods.swift        # CoreAudio AirPods & Beats headphone device detection
├── ScreenWake.swift     # Display wake & sleep event coordinator
├── MenuView.swift       # Categorized Menu Bar Studio popover, Featured strip & toggles
├── Settings.swift       # Verse Studio 10-tab frosted console (`940×680`), live stage & gallery
├── Weather.swift        # Open-Meteo geocoding & forecast client
├── Diary.swift          # Local JSON scrobbler & listening analytics
└── Share.swift          # 1080x1080 lyric card & desktop wallpaper generator
```

- **AppKit + SwiftUI Hybrid**: Utilizes `NSPanel` with `.statusBar` and `.nonactivatingPanel` styles, configured with `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]` so the island and widgets persist across all macOS virtual spaces without stealing window focus.
- **Hardware Notch Alignment**: `NotchInfo` inspects `NSScreen.main?.safeAreaInsets.top` and `auxiliaryTopLeftArea` / `auxiliaryTopRightArea` to determine physical notch margins dynamically, ensuring zero UI clipping across 14" and 16" MacBook Pro models or MacBook Airs.
- **Dominant Color Extraction**: Custom RGB/HSV color quantization algorithm in `Core.swift` that downsamples artwork bitmaps to 24×24 pixels, calculates saturation-weighted hue distribution, and extracts up to 3 dominant theme colors.
- **Zero Third-Party Packages**: Everything uses native Apple frameworks (`AppKit`, `SwiftUI`, `ScreenCaptureKit`, `Vision`, `AVFoundation`, `CoreAudio`, `AudioToolbox`, `Combine`, `ServiceManagement`, `Foundation`).

---

## 🔐 Permissions & Privacy

### 1. Automation (Required for Music Control)
On first launch, macOS will request permission to allow Verse to read currently playing track information:
- **System Settings** → **Privacy & Security** → **Automation** → Allow **Verse** for **Spotify** and **Music**.

### 2. Screen & System Audio Recording (Optional for Audio-Reactive Glow)
To sync Edge Glow with live music output, Verse uses Apple's `ScreenCaptureKit` loopback audio capture:
- **System Settings** → **Privacy & Security** → **Screen & System Audio Recording** → Allow **Verse**.
> *Note: Verse only captures system audio output (never the microphone or screen contents), converts sample buffers directly to instantaneous energy levels in memory, and immediately discards them.*

### 3. Camera & Keychain (Optional for Face Unlock Beta)
- Requires FaceTime camera access to detect your face on the lock screen.
- User password is stored exclusively in your local encrypted macOS Keychain.

---

## 🧭 Verse Studio Settings Navigation (10 Tabs)

Preferences live inside the custom **Verse Studio** console (`940×680` translucent obsidian frosted sidebar with album-tinted active pills and pinned Now Playing mini-player) across 10 sections:
1. **Themes**: Live animating Stage Preview banner, real-time theme search, **7 category filter chips**, gallery of 53 themes with frosted tile pills, typography settings, and global latency delay.
2. **Album Art**: Background album art settings with 11 visual effects (`Living Canvas`, `Liquid Chroma`, `Particle Galaxy`, `Prismatic Glass`, `Cinematic`, `Aura`, `Soft Blur`, `Full Art`, `Ken Burns`, `Duotone`, `Split`), Living Cover tilt toggle, dimming slider, and per-surface toggles.
3. **Beat Glow**: 8 borderless glow styles (`Border Glow`, `Orbital Beam`, `Spectrum Pulse`, `Corner Flares`, `Aurora`, `Laser Pulse`, `Plasma Flow`, `Cosmic Embers`), spectral-flux DSP audio reactor, dynamic breathing floor, beat sync modes, color scheme, intensity, width, sensitivity, and beat tester.
4. **Lock Screen**: Unified macOS lock screen player settings, style picker (`Turntable`, `Artwork`, `Lyrics`), desktop preview toggle with dedicated digital clock, full-screen Star Constellation & theme support, compact card with subtle synced lyrics & scrubber, and Face Unlock (Beta).
5. **Display & System**: Display mode picker, launch at login toggle, edge glow toggle, desktop vinyl widget styles, and quick tools.
6. **Dynamic Island**: Shape selector (`Classic Notch` vs `Floating Pill`), hover expansion toggle, and Open-Meteo weather city configuration (`°C` / `°F`).
7. **Wallpapers**: Curated fine art wallpaper gallery with auto-cycle timer (`Hourly`, `Daily`, on track change).
8. **Typing Buddy**: Michael the Typing Buddy with real-time WPM speedometer, keystroke counter, and 4 mechanical soundpacks.
9. **Diary**: Personal scrobbling metrics (`Today`, `This Week`, `All-Time`) and top artists/songs charts.
10. **About & Updates**: Version info, credits, OTA updater, and API attribution.

---

## ❓ Frequently Asked Questions

<details>
<summary><strong>What if lyrics are slightly ahead or behind the music?</strong></summary>

- **Per-song adjustment**: Open the menu bar or Lyrics window and use the `−0.1s` / `+0.1s` or `−1s` / `+1s` buttons. Verse remembers this offset specifically for that track.
- **Global Bluetooth headphone delay**: In **Settings → Lyric Themes → Sync**, adjust the **Global lyrics delay** slider (e.g. `+0.3s`) to compensate for Bluetooth audio latency across all songs.
</details>

<details>
<summary><strong>Does Verse work on external monitors or Macs without a notch?</strong></summary>

Yes! On Macs without a notch or on external monitors, Verse automatically activates **Floating Pill** mode. You can also explicitly toggle between **Notch** and **Floating pill** in **Settings → Island**.
</details>

<details>
<summary><strong>How does Lock Screen integration work?</strong></summary>

Verse observes macOS screen lock events via `DistributedNotificationCenter` (`com.apple.screenIsLocked`). When your Mac locks while music is playing, Verse renders high-contrast Retina artwork onto the native lock screen wallpaper and raises a subtle centered player under the notch without covering the native clock, date, or login widgets. You can preview this look anytime using the "Preview Lock Screen Widget" toggle in **Settings → Lock Screen**.
</details>

<details>
<summary><strong>How do I completely uninstall Verse?</strong></summary>

To remove Verse and all its locally cached settings and diary data:
```bash
rm -rf /Applications/Verse.app
rm -rf ~/Library/Application\ Support/Verse
defaults delete com.local.verse
```
</details>

---

## 🛡️ Privacy & Security

- **No Remote User Data**: Verse has no user accounts, no login forms, and no proprietary backend server.
- **Local Data Only**: Your listening diary is stored exclusively on your Mac in:
  `~/Library/Application Support/Verse/diary.json`
- **Anonymous Lookups**:
  - Lyrics are fetched from [LRCLIB](https://lrclib.net/) using track title and artist name without transmitting personal identifiers.
  - Weather forecasts are fetched from [Open-Meteo](https://open-meteo.com/) using the city name you enter.
- **Typing Privacy**: The Typing Buddy only counts keystroke intervals ephemerally in-memory to compute WPM—no text is ever read, recorded, or saved.

---

## 🤝 Contributing

Contributions, bug reports, and theme ideas are welcome!

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/cool-new-theme`)
3. Commit your changes (`git commit -m 'feat: add retro wave theme'`)
4. Push to the branch (`git push origin feature/cool-new-theme`)
5. Open a Pull Request

---

## 📜 License

This project is licensed under the [MIT License](LICENSE).

---

## 🙏 Acknowledgments

- [LRCLIB](https://lrclib.net/) for their free, open community-driven lyrics API.
- [Open-Meteo](https://open-meteo.com/) for open weather and geocoding APIs.
- Apple Music & Spotify macOS developer scripting APIs.
