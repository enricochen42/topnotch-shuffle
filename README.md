# 🎩 TopNotch Shuffle

> **Note:** This project was entirely written by **Antigravity**.  
> **Nota:** Questo progetto è stato interamente scritto da **Antigravity**.

**TopNotch Shuffle** is a native macOS application that combines notch camouflage (TopNotch style) with a built-in **automatic wallpaper shuffle engine**, resolving the macOS system wallpaper shuffle conflict.

Supports dynamic language switching between **English** and **Italiano**.

---

## 🇬🇧 English

### 🧐 The Problem: Why does TopNotch turn off with macOS Wallpaper Shuffle?

When you enable wallpaper shuffle in macOS *System Settings*:
1. The macOS background daemon (`wallpaperagent`) automatically cycles desktop pictures using the raw, original images.
2. This action continuously overwrites the modified image produced by TopNotch.
3. TopNotch cannot intercept macOS's internal wallpaper queue, leading to the black bar disappearing, flickering, or the app disabling itself.

### ✨ The Solution: TopNotch Shuffle

**TopNotch Shuffle handles both the shuffle timer and the notch rendering in a single native app:**
- Built-in shuffle timer (every 1m, 5m, 15m, 30m, 1h, on wake up, etc.).
- **Before** applying any wallpaper to the desktop, it calculates the native display resolution and renders:
  - The **pitch black bar** that seamlessly blends into the physical MacBook notch and darkens the menu bar.
  - The **rounded screen corners** with adjustable curvature, matching the curved MacBook display bezels.
- Sets the processed image dynamically using unique cache identifiers: **the notch remains permanently hidden, and wallpapers shuffle continuously without interruption!**

### 🚀 Key Features

- **Notch Camouflage & Screen Curvature**:
  - Pure `#000000` black bar aligned with notch and menu bar height.
  - Smooth rounded corners beneath the black bar (radius adjustable 6–24 pt, default 12 pt).
  - Automatic detection of physical notch screens.
  - Option to apply notch bar to all displays or only notch-equipped displays.
  - Scaling modes: *Fill Screen*, *Fit Screen*, or *Center*.
- **Flexible Shuffle Engine**:
  - Select any wallpaper folder (defaults to `~/Desktop/wallpapers` or `~/Pictures`).
  - Supports PNG, JPG, JPEG, WebP, HEIC, and TIFF (recursive subfolder search supported).
  - Modes: *Random (no repeats until cycle complete)* or *Sequential*.
  - **Shuffle on Wake Up**: automatically changes wallpaper whenever you open the MacBook lid or wake the display.
  - *Wake Up Only* interval option: shuffle only when waking up, without periodic timers.
- **Menu Bar & UI**:
  - Menu Bar status item with quick toggles (*Next Wallpaper*, *Previous Wallpaper*, Notch toggle, Wake Up toggle, Interval, Language).
  - SwiftUI **Settings Window**:
    - **Wallpaper Gallery**: grid of wallpapers with live badge, search filter, and single-click apply.
    - **Live Preview**: simulated MacBook display showing notch camouflage and corners in real time.
    - **Display Manager**: list of connected displays with resolution and notch status.
    - **Language Selector**: easily switch between English and Italian directly from the menu bar or settings window.
- **Keyboard Shortcuts**:
  - `⌥ ⌘ →` : Next wallpaper (*Shuffle Now*)
  - `⌥ ⌘ ←` : Previous wallpaper
  - `⌘ ,` : Open Settings
  - `⌘ Q` : Quit

---

## 🇮🇹 Italiano

### 🧐 Perché TopNotch si disattivava con lo shuffle di sistema?

Quando imposti lo shuffle nelle impostazioni di sistema di macOS, `wallpaperagent` cambia lo sfondo attingendo direttamente dai file originali (senza barra nera), sovrascrivendo TopNotch.

TopNotch Shuffle unisce entrambe le funzioni: gestisce il timer di shuffle ed elabora ciascuna immagine applicando la barra nera e gli angoli arrotondati prima di impostarla a schermo, garantendo che la notch rimanga sempre nascosta.

---

## 🛠️ Quick Start & Installation

### Run immediately:
```bash
open "TopNotch Shuffle.app"
```

### Install into `/Applications`:
```bash
cp -R "TopNotch Shuffle.app" /Applications/
```

### Build from source:
```bash
./scripts/build_app.sh
```

---

## 💻 Requirements
- **macOS**: 13.0 (Ventura) or newer (optimized for macOS 14 Sonoma & macOS 15 Sequoia).
- **Architecture**: Apple Silicon (M1, M2, M3, M4) and Intel Mac.
