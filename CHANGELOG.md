# Changelog

All notable changes to **Verse** will be documented in this file.

---

## [2.5.7] - 2026-12-15

### ⭐ Star Theme Line-Completion Sync & Snappier Constellation Beams
- **Balanced 78% Spoken Completion Window (`Core.swift`)**: Adjusted `computeWordPacing` so normal sung lines complete word progression ~22% before the next LRC timestamp (`lineDur * 0.78`, with ballad tempo scaling up to `4.4–7.2s`), ensuring the final word ignites right as it is sung and holds cleanly during trailing breaths instead of still stepping after the vocal phrase finishes.
- **Laser-Fast Star Photon Beams (`Themes.swift`, `LockScreen.swift`)**: Sped up `Constellation` and `StarLyricsConstellationView` photon beam extension (`wordFraction * 6.5` starting from `0.15`) so connecting beams land directly on cue with each active word rather than trailing 350–400ms behind.
- **Instant Star Lock Screen Word Transitions (`LockScreen.swift`)**: Tightened `StarLyricsConstellationView` active word spring/scale transitions (`0.10s`, zero opacity fade delay) and added a raw-word fallback for symbol/vocalize lines in `Constellation`.

---

## [2.5.6] - 2026-12-15

### 🎼 Fixed Early Word Completion Across Ballads & All Songs
- **Removed Early Vocal Cutoff on Normal Lines (`Core.swift`)**: Previously, `computeWordPacing` clamped `spokenDur` via a short `naturalVocalDur` whenever a song line exceeded `~2.4s`, causing slower ballad/mid-tempo lines (3.5s–6.8s) to flash all remaining words 2–4 seconds early before they were sung.
- **Full-Bar Proportional Flow (`<= 7.2s`)**: All normal sung lines (`lineDur <= 7.2s`) now flow proportionally across `90%` of their LRC line interval weighted by character count and internal punctuation pauses, only capping on extended untagged instrumental breaks (`> 7.2s`) or lone brief ad-libs (`<= 2` words over `> 3.4s`).
- **Expanded Ballad Tempo Range (`Lyrics.swift`)**: Raised `parseLRC` track cadence tracking (`secPerChar` up to `0.180`, sampling lines up to `7.2s` at the 60th percentile) so acoustic tracks and slower ballads maintain true pace during instrumental-gap holds.

---

## [2.5.5] - 2026-12-15

### 🎯 Adaptive Song-Tempo Sync, Background IPC & Enhanced LRC
- **Non-Blocking Background Player Polling (`NowPlaying.swift`)**: Moved AppleScript IPC off `@MainActor` onto a dedicated background queue (`verse.nowplaying.ipc`), eliminating the `150–200ms` main-thread UI stalls every `0.75s` that caused lyrics and word highlights to hitch and fall behind.
- **Phase-Locked Clock Smoothing**: Added gentle drift blending (`predicted + err * 0.35` within `0.35s`, instant snap on track change/seek/resume) so variable AppleScript round-trip timing never causes words to skip forward or repeat backward.
- **Track-Measured Vocal Cadence & Punctuation Pauses (`Lyrics.swift`, `Core.swift`)**: `parseLRC` now computes each track's actual active singing speed (`secPerChar` 40th percentile across consecutive lines) instead of using one fixed speed for both fast pop/rap tracks and slow ballads, while weighting intra-line commas/pauses and keeping tight vocal bars across `90%` of the bar without early cutoff.
- **Enhanced LRC Per-Word Timestamps (`<mm:ss.xx>`)**: Added `LyricWord` parsing inside `parseLRC` (`Lyrics.swift`) so tracks with inline word-level timestamps drive exact real-time word sync automatically.
- **Zero-Fade Word Pop in Big Words (`Themes.swift`)**: Tightened `.bigWord` transition scale/spring (`0.10s`) so words appear immediately legible right on cue.

---

## [2.5.4] - 2026-12-14

### ⏱️ Universal Word-Level Sync & Latency Elimination Across All Themes
- **Tighter Phonetic Word Pacing (`computeWordPacing`)**: Recalibrated `Core.swift` word timing from `0.68–0.72s/word` across `90%` of line intervals down to natural vocal cadence (`0.14s/word + 0.044s/char + 0.10s` capped at `lineDur * 0.80`), stopping lyrics from dragging behind sung vocals through trailing breaths and pauses.
- **Weighted Word Pacing Across All Themes**: Upgraded all word-reactive themes in `Themes.swift`, `ReelThemes.swift`, and `LockScreen.swift` (including Daily Newspaper, Book Highlighter, Acid Pop, Frost Watermark, Editorial Flip, Kinetic Neon, Corona Orb, Kinetic Poster, Zero-Gravity, Big Words, Karaoke, Aura, Wave, Pop, Jumble, Metric, Orbit, Horizon, and COTODAMA) to pass token arrays for proportional character/syllable duration weighting.
- **Full 60 FPS Timeline Sync for Every Theme**: Removed the 10 FPS (`0.1s`) periodic throttling in `LyricsView.tick` (`Themes.swift`) so `.bigWord`, `.wave`, `.jumble`, `.vinyl`, `.synthwave`, `.glitch`, `.orbit`, and `.echo` render at full `PowerOptimizer.shared.animationInterval` (60 FPS / 30 FPS Low Power Mode).
- **AppleScript IPC Skew & LRC `[offset:ms]` Support**: Updated `NowPlaying.poll()` (`NowPlaying.swift`) to record the midpoint timestamp of the active player query (eliminating AppleScript round-trip lag), shortened active playback sync polling to `0.75s`, added instant optimistic position updates on seek, and added standard LRC `[offset:ms]` tag parsing in `parseLRC` (`Lyrics.swift`).
- **Snappier Word Highlight Transitions & Live Compact Lock Card**: Tightened SwiftUI spring animations (`0.12–0.18s`) on word highlights and wrapped `LockScreenCompactCardView`, `LockScreenCompactSubtleLyricsView`, and `LockScreenCompactHorizonView` (`LockScreen.swift`) in live `TimelineView` loops so Lock Screen compact cards stay continuously synced.

---

## [2.5.3] - 2026-12-05

### 🛠️ Crash Fix & Range Bounds Hardening
- **Fixed Crash in Daily Newspaper Theme (`NewspaperLyricsView`)**: Resolved a fatal `Swift runtime failure: Range requires lowerBound <= upperBound` crash triggered whenever playback reached the final lyric line (`index >= lines.count - 1`) or when `lines` was empty inside the right-hand upcoming-lines dispatch column (`(index + 2)..<min(lines.count, index + 4)`).
- **Range Bounds Safety Audit Across Editorial & Reel Themes**: Hardened upcoming/previous line slice bounds in `NewspaperLyricsView` (`ReelThemes.swift`), `BookHighlightLyricsView.afterProse` (`ReelThemes.swift`), and `iMessageBubblesView.recentIndices` (`ReelThemes.swift`) so all range bounds are clamped monotonically even during final lines, track transitions, or empty lyric buffers.

---

## [2.5.2] - 2026-12-05

### ⭐ Star Theme Vocal Sync & Syllable-Weighted Word Pacing
- **Eliminated Early Lyric Lead Offset (`+0.45s`)**: Removed `starLeadTime` lookahead in `SyncedLyrics` (`Themes.swift`), `LockScreenFullScreenView`, and `LockScreenCompactCardView` (`LockScreen.swift`) so Star constellation line transitions and active node highlights stay aligned with the actual track playback timestamp.
- **Natural Syllable/Character-Weighted Pacing (`computeWordPacing`)**: Replaced the rushed `min(duration * 0.70, 0.38 * wordCount)` formula in `Core.swift`, `Constellation` (`Themes.swift`), and `StarLyricsConstellationView` (`LockScreen.swift`) with proportional phonetic word weights (`max(2.2, Double(word.count) * 0.55 + 1.4)`).
- **Balanced Ballad & Instrumental Timing**: Words in normal sung lines flow across 90% of the full line interval instead of finishing early on long syllables, while `maxVocalWindow` still smoothly holds the final word across extended trailing instrumental breaks.

### 📖 Documentation
- **Updated `README.md`**: Documented all 53 themes across 7 categories (including the 5 Editorial & Pop themes: Daily Newspaper, Book Page Highlighter, Acid Lime & Cobalt, Frost Watermark Echo, and Editorial Polarity Flip), the Verse Studio Settings UI redesign, and universal categorized theme switchers across Menu Bar, Lyrics HUD, and Dynamic Island.

---

## [2.5.1] - 2026-12-05

### 🎨 Complete Verse Studio UI Redesign
- **Redesigned Settings Studio Console (`940x680` Resizable Window)**: Built a custom translucent obsidian frosted sidebar with album-tinted active pills, live Now Playing mini-player pinned at the bottom, and unified `StudioHeader` + `StudioCard` surfaces across all 10 tabs (`Themes`, `Album Art`, `Beat Glow`, `Lock Screen`, `Display & System`, `Dynamic Island`, `Wallpapers`, `Typing Buddy`, `Diary`, and `About & Updates`).
- **Themes Studio Gallery & Live Stage**: Added a live animating stage banner at the top of Lyric Themes alongside real-time search, `LyricTheme.Category` filter chips, and high-contrast frosted title pills on `ThemeTile` cards.
- **Universal Categorized Theme Switching**: Integrated categorized theme pickers (`LyricTheme.Category`) including all 5 new themes into the **Menu Bar Console** (plus a one-tap horizontal Featured Theme strip), **Lyrics Window Floating HUD** (`<` / `>` theme stepper buttons), and **Expanded Dynamic Island** header.

### ✨ Improvements to Newly Added Themes
- **Progressive Chisel-Tip Highlighter Wipe (`HighlighterWipeWord`)**: **Daily Newspaper** and **Book Page Highlighter** now sweep highlight ink smoothly left-to-right across each spoken word.
- **Newspaper, Book, Acid Pop, Watermark & Editorial Polish**: Added masthead edition badges, drop-cap dispatch copy, press acoustic sparklines, and an inverted breaking-news wire bar to **Daily Newspaper**; added hardcover spine crease shading, depth blur, and page folios to **Book Page Highlighter**; added contextual eyebrow lyrics and expanded speed rays to **Acid Lime & Cobalt**; widened `3.0x` parallax watermark echo in **Frost Watermark Echo**; and added editorial issue headers to **Editorial Polarity Flip**.

---

## [2.5] - 2026-12-05

### 📰 Five New Full-Screen Animated Themes
- **Daily Newspaper (`.newspaper`)**: Archival newsprint broadsheet front page (`THE DAILY VERSE`) with date/edition masthead, multi-column dispatch context, press album photograph plate, continuous bottom news wire ticker, and word-by-word gold editorial highlighter.
- **Book Page Highlighter (`.bookHighlight`)**: Lit periwinkle macro literary book page filled edge-to-edge with dark navy serif prose, highlighting the spoken phrase inline in bold cobalt sans-serif under a glowing yellow highlighter sweep.
- **Acid Lime & Cobalt (`.acidPop`)**: High-saturation pop-art polarity alternating between chartreuse-lime and deep cobalt canvases with radiating speed-line warp streaks and translucent motion echoes.
- **Frost Watermark Echo (`.watermarkEcho`)**: Radiant icy-white radial backdrop pairing obsidian geometric foreground lyrics with an oversized drifting slate-blue watermark echo and running margin ticker.
- **Editorial Polarity Flip (`.editorialFlip`)**: Condensed high-contrast Didone display serif all-caps alternating seamlessly between icy-white and pure obsidian black polarity on lyric transitions.

### 🖥️ Full-Screen Theme Overhaul & App-Wide Upgrades
- **Whole-Screen Dynamic Scaling**: Removed restrictive containers and fixed card bounds across `ReelThemes.swift`, `Themes.swift`, and `LockScreen.swift` (including Apple Maps Flyover, iMessage Bubbles, Audio Corona Orb, Kinetic Poster Grid, Zero-Gravity Words, Hyperdrive Tunnel, Fullscreen Vinyl Turntable, Star Constellation, Cassette Deck, Magazine, and Classic Pod) so themes utilize the entire display while scaling cleanly into Settings preview tiles.
- **Lock Screen Improvements**: Added anisotropic spatial repulsion across full sky bounds (`0.08..0.92` X, `0.14..0.85` Y) with clock/avatar exclusion in `StarLyricsConstellationView`, `LockScreenFullscreenTurntableView`, adaptive `isLockOverlay` framing for live lock overlays, and full live theme support inside `LockScreenCompactCardView`.
- **Upgraded Classic Theme Backdrops**: Added animated sweeping registration beams to `CotodamaCanvasBackground`, translucent strobe framing in `CotodamaBeatView`, elliptical spatial repulsion in `.jumble`, floating color bokeh in `.pop`, live waveform traces in `.metric`, carriage rulers in `.typewriter`, prominent below-deck lyrics in `CassetteTapeView`, and warm reading light sweeps in `EditorialMagazineView`.

### ✍️ Crisp Typography & Fixes
- **Non-Beat-Reactive Lyric Words**: Removed beat-reactive word scaling and transient text shake across all themes so lyric words stay crisp and naturally timed via `computeWordPacing`, while background glows, equalizers, spectrum bars, particles, and speaker drivers remain audio-reactive via `verseAudioLevels`.
- **Diagonal Beam Cleanup**: Removed the remaining diagonal white light ray overlay from `livingCanvas` (`Art.swift`) and `LockScreenFullscreenArtworkThemeView`.

---

## [2.4.1] - 2026-12-01

### 🖼️ Living Album Art Animations
- **3D Gyroscopic Cover Tilt**: Album artwork now responds with subtle perspective tilt, audio-reactive bass breathing (`scaleEffect`), and a holographic lacquer sheen sweep.
- **4 New Album Art Visualizers**:
  - **Living Canvas** — Full-bleed edge-to-edge artwork with 2.5D cinematic camera drift, volumetric light rays, and cosmic stardust embers.
  - **Liquid Chroma Waves** — Deep-blurred saturated color wash with acoustic ripple rings and centered 3D living cover.
  - **Celestial Particle Galaxy** — Album-colored particle swarm orbiting the centered cover with dynamic stardust motes.
  - **Prismatic Glass Refraction** — Multi-faceted kaleidoscopic prismatic shard reflections radiating from the artwork.

### 🔧 Bug Fixes & Polish
- **Removed Diagonal White Line**: Completely removed the sweeping celestial light beam that drew a diagonal white line across both the lock screen and cinematic artwork effect.
- **Lock Screen Transparency Restored**: Fixed lock screen overlay rendering opaque backgrounds on the live lock screen, which was hiding macOS's native clock, date, avatar, and password field. The overlay is now transparent during actual lock, with artwork applied as a macOS wallpaper underneath.
- **Star Theme Word Pacing**: Fixed lyrics appearing sluggish and out of sync in the Star constellation theme. Words now advance at a natural spoken pace (~0.38s per word) instead of being linearly stretched across the entire line duration. Once all words are spoken, the last word holds until the next lyric line begins — no more artificially slow crawl during musical interludes.
- **Star Constellation Pointer Cleanup**: Diamond star sparkles replace soft radial blooms on select nodes; geometric triangulation chords add depth to the constellation network.

---

## [2.4] - 2026-12-01

### 🌈 100% Borderless Edge Glow & Ambilight Overhaul
- **Zero White Borders & Wireframes**: Completely removed all white border strokes, razor-sharp wireframe lines, and white gradient cores across all Edge Glow styles. Light now blooms organically from the display bezels with pure Gaussian diffusion fading smoothly to `.clear`.
- **Pure Chromatic Saturation**: Edge glow color palettes now use saturated tones derived directly from album artwork without artificial white core stops.
- **Redesigned Classic Styles**:
  - **Atmospheric Bloom (`border`)**: 4-tier borderless ambient light wash with wide room bleed, mid-depth focused radiance, near-bezel halo, and corner blooms.
  - **Orbital Beam (`rim`)**: Circulating chromatic energy stream traveling around display margins with velocity modulated by playback tempo and transients.
  - **Spectrum Pulse (`spectrum`)**: Sleek acoustic light pillars rising from the bottom bezel and softly floating from the top bezel with smooth rounded caps and frequency-band energy interpolation.
  - **Corner Blooms (`corners`)**: Soft atmospheric quadrant flares anchored in the 4 display corners with quadratic radial falloff, pulsing to sub-bass kicks and melodic highs.
  - **Aurora Borealis (`aurora`)**: 4 undulating harmonic northern-lights curtain waves with organic phase shifts and shimmering upward wash.

### ⚡ Brand New Animated Edge Glow Effects
- **Laser Pulse (`laser`)**: Dual high-velocity counter-propagating laser energy streaks sweeping clockwise and counter-clockwise along screen perimeters, unleashing explosive collision flares on bass transients.
- **Plasma Flow (`plasma`)**: Undulating, turbulent solar corona eddies with multi-wave sinusoidal fluid displacement hugging all four screen margins.
- **Cosmic Embers (`stardust`)**: 48 floating starlight motes and embers dancing along display borders that dynamically drift inward with delicate diamond sparkles on bass drops.
- **Legacy Ripple Removal**: Completely removed the legacy Bass Ripple effect from all pickers, drawers, settings, and lock screen menus.

### 🔊 Spectral-Flux Audio Reactor DSP Engine
- **Sub-Bass Spectral Flux Onset Detection**: Upgraded `AudioReactor` with real-time sub-bass spectral flux analysis ($\max(0, E_{\text{low}} - E_{\text{prevLow}})$) to detect kick drum hits, 808 transients, and bass drops with zero latency.
- **Dedicated 120 Hz Cascaded Filter**: Isolates pure sub-bass punch (<120 Hz), preventing acoustic guitars or vocals from false-triggering beat pulses.
- **Adaptive Dynamic Range Scaling**: Rapid instantaneous attack with natural musical decay (~1.2s half-life) and dynamic floor tracking, providing high contrast and expressive visual dynamics even at low volume levels.
- **Punchy Transient Coupling**: `BeatSample` now exposes high-speed `transient` spike energy directly coupled to edge glow flaring.

### ✨ Star Constellation Theme Complete Revamp
- **Dynamic Word-by-Word Photon Beam Physics**: Progressive shooting light beam with traveling white-hot spark particle, node ignition shockwave, and astronomical chord triangulation connecting words in real time.
- **8-Pass Poisson Repulsion Relaxation**: Enforces wide, spacious node distribution (130–180pt minimum distance) across the entire display, clearing the MacBook notch, clock header, avatar, and Touch ID.
- **Eliminated Rogue Top-Left Crosshair**: Removed unanchored pointer artifact in the top-left corner by migrating all reticle ticks and starbursts directly into Canvas Cartesian coordinate offsets.

### 🖼️ Album Artwork Synchronization & Resolution
- **Fixed Stale Artwork Sync**: Fixed a race condition where previous song artwork persisted during song transitions by coupling artwork state directly to active track identity (`artworkTrack`).
- **High-Resolution Artwork Fetching**: Upgraded Apple iTunes Search API resolution to `1200x1200bb` with query sanitization and `+` space encoding for crystal-clear Retina display rendering.
- **Lock Screen Wallpaper Coherence**: Eliminated wallpaper generation race conditions on rapid track changes.

### 🎬 Signature Animated Reel Themes Overhaul
- **Kinetic Neon Cascade**: 3D cascading typography stream with perspective depth, pop-out 74pt heavyweight active word, 4-tier luminous neon tube glow, and drifting ambient embers.
- **Apple Maps Live Activity**: Authentic iOS navigation card featuring 3D perspective city blocks with illuminated rooftops, glowing highway arteries with moving traffic lights, curved water body, and elevated 3D beacon pin with double concentric pulsing sonar rings.
- **iMessage Chat Bubbles**: Authentic Apple curved speech bubble tails (`AppleBubbleShape`), graphite & iOS blue gradients, spring pop physics, and delivered receipts.
- **Audio Corona Orb**: 360° rotating album orb encircled by 72 pulsating radial spectrum bars with word-by-word kinetic typography reveal.

---

## [2.3.1] - 2026-11-29

### 🔒 Native Lock Screen Fidelity & Layout
- **True macOS Lock Screen Experience**: Restored full transparency for `.cinematicClock` mode while locked, keeping the native macOS system clock, date, widgets, user avatar, Touch ID, and password prompt 100% visible and interactive.
- **Centered Notch Alignment**: Centered the now-playing album title and artist directly beneath the MacBook display notch, eliminating any overlap or collision with the top-right controls menu.
- **Dedicated Desktop Preview Clock**: The native-style digital clock overlay (`LockScreenClockHeaderView`) is now reserved specifically for Desktop Preview mode.

### 🎨 Revamped Art Effects & Sweeping Celestial Beam
- **Video-Matching Sweeping Celestial Beam**: Added an ethereal, angled starlight light beam rendered at 60 FPS with Gaussian bloom and `.plusLighter` blend mode, sweeping dynamically across the display.
- **Enhanced Cinematic Art Effect**: Polished silver-gelatin photographic monochrome artwork (`grayscale(0.88)`, `contrast(1.25)`) with slow Ken Burns drift, atmospheric breathing, and soft perimeter contrast vignette.
- **Refined Atmospheric Aura, Ken Burns, & Blur**: Multi-octave chromatic liquid bloom with drifting album color orbs, documentary pan-and-zoom motion, and fluid frosted glass color mesh.

### 📱 Lock Screen Compact View Overhaul
- **Subtle Synced Lyrics**: Replaced hardcoded Star theme on compact view with a dedicated 3-line subtle synced lyrics view with smooth active-line scaling, accent glow, and auto-scroll.
- **Interactive Scrubber & Progress Bar**: Added real-time playback progress bar with elapsed and remaining time tracking.
- **Restored Theme Cycling**: The compact card now dynamically switches between Subtle Lyrics, Stars, Celestial Horizon, Turntable, and Album Artwork.

### 🔊 Accurate Audio-Reactive Edge Glow
- **Direct Low-End & Bass Energy Coupling**: Edge glow pulse and intensity now directly react to kick drums, 808s, and bass drops (`pow(smp.low * 1.3, 1.4)`), expanding perimeter light bloom dynamically.
- **Dynamic Breathing Floor**: Ambient glow dims softly during musical pauses and flares up instantly during energetic drops.
- **Intelligent Groove Fallback**: Synthesizes musical rhythm matching song position and tempo cadence when system audio capture is inactive.

### 🌌 New Theme: "Celestial Horizon"
- **Replaced Geometric Radar**: Completely removed the old "Geometric Radar" theme across all menus, enums, and views.
- **Celestial Horizon (`.horizon`)**: Added an all-new premium theme featuring a deep cosmic indigo backdrop, stardust particulate drift, undulating sinusoidal energy ribbons that pulse to music frequencies, and glowing starlight typography.

### 🐛 Bug Fixes & Polish
- **Removed Star Theme Pointer Artifact**: Eliminated stray crosshair/star marker in the top-left corner by refining constellation star-field generation and coordinate bounds clamping.
- **Desktop Panel Management**: Automatically hides desktop floating panels when locking the screen to prevent window bleed-through.

---

## [2.3] - 2026-11-29

### 🌟 Unified macOS Lock Screen & Cinematic Wallpaper
- **Default Lock Screen + Cinematic Art**: Merges the native macOS lock screen (system clock, date, widgets, user avatar, Touch ID / password prompt) with Verse's album artwork and lyrics in one unified experience.
- **Native Wallpaper Composition**: Automatically renders high-contrast, Retina 2x cinematic artwork into the native desktop/lock screen wallpaper upon locking, and seamlessly restores your original desktop wallpaper when unlocked.
- **Interactive SkyLight Space Adoption**: Employs private WindowServer SkyLight space adoption (`0x190`) so live 60fps lyrics and floating controls remain interactive, while login credentials, Touch ID, and password fields stay 100% pass-through and responsive.

### 🎨 Complete Album Art Effects Suite
- **7 Art Effects Supported Everywhere**:
  - **Cinematic (Video Style)**: Razor-sharp photographic monochrome contrast with subtle drift & soft perimeter vignette matching COTODAMA Lyric Speaker aesthetics.
  - **Atmospheric Aura**: Multi-layered ambient chromatic bloom with animated halo wash.
  - **Soft Blur**: Gaussian saturated blur backdrop with gentle scrim.
  - **Full Art**: High-fidelity fullscreen album art.
  - **Ken Burns Motion**: Organic slow pan-and-zoom motion picture cinematography.
  - **Duotone**: Saturated dual-tone monochrome wash matching the album's primary accent color.
  - **Split**: Modern asymmetrical layout with lateral gradient fade.
- **Live Effect Switching**: Switching effects via the floating lock screen menu or Settings immediately transforms both the live view and the lock screen wallpaper.

### ✨ Star Constellation Lyric Theme
- **Authentic Celestial Aesthetics**: Video-matched geometric constellation layout with interconnected nodes, diamond star markers, fine-line connector webs, and depth star fields.
- **Precision Vocal Sync**: Advanced lyric and word timing by `+0.45s` for tight vocal synchronization matching rapid cadences.
- **Adaptive Contrast & Legibility**: Real-time luminance analysis (`AdaptiveLyricsPalette`) dynamically adjusts text drop shadows, scrim opacities, and brightness to guarantee readable lyrics across any album artwork.

### 🌈 Audio-Reactive Ambient Edge Glow
- **Smooth Borderless Glow**: Clean, borderless perimeter glow hugging the display bezels without harsh borders.
- **Multi-Style Presets**: Needle Wave, Atmospheric Bloom, Aurora Borealis, Bass Ripple, Spectrum Pulse, and Corner Blooms.
- **Color Palettes**: Album Artwork dominant colors, Warm Gold, Pure Moonlight, Cyberpunk Neon, and Prismatic Spectrum.

### ⚡ Performance & Stability
- **Eliminated Wallpaper Notification Loop**: Fixed a high-frequency feedback loop in lock screen wallpaper rendering to eliminate CPU waste.
- **Synchronous Snapshot Rendering**: Statically renders artwork snapshots for instant, artifact-free wallpaper transitions.
- **Display Notch Safe Areas**: Smart padding ensures lyrics and header elements comfortably clear MacBook camera notches and status indicators.

---

## [2.2.1] - 2026-11-18
- Performance optimizations and memory leak fixes for long-running sessions.
- Dynamic island styling polish.

---

## [2.2] - 2026-11-17
- Turntable and Picture Disc CD themes.
- Battery optimizations and power management tuning.

---

## [2.1] - 2026-11-15
- Initial release of Verse: synchronized lyrics player, Dynamic Notch Island, and multi-source playback support (Spotify, Apple Music).
