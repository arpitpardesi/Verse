# Changelog

All notable changes to **Verse** will be documented in this file.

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
