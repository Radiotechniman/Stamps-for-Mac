<p align="center">
  <img src="Resources/AppIcon_preview.png" alt="Stamps App Icon" width="128" height="128">
</p>

<h1 align="center">Stamps for Mac</h1>

<p align="center">
  Native macOS SwiftUI app for cutting photos into exact-size shapes with transparent PNG export and multi-page print preview.<br>
  <strong>Made by Radiotechniman • 2026 • The Netherlands</strong>
</p>

---

## Features

- **Multi-Photo Workflow**: Load one or more photos (JPEG, PNG, HEIC, TIFF, WebP) via file picker or drag & drop. Every photo keeps its **own** stamp shape, size, zoom, rotation, and position.
- **20 Stamp Shapes**:
  - **Basics (8)**: Square *(default)*, Rounded, Circle / Oval, Triangle, Star *(adjustable points & depth)*, Heart, Hexagon, Diamond.
  - **Specials (12)** *(expandable section)*: Postage Stamp *(adjustable perforations)*, Ticket, Arch, Seal *(adjustable scallops)*, Cloud, Clover, Shield, Speech Bubble, Tag, Teardrop, Banner, Octagon.
- **Exact Physical & Pixel Sizing**: Configure stamp width and height in **mm**, **cm**, or **px** with selectable print DPI (`150`, `300`, `600 DPI`), aspect-ratio lock, and one-click **Apply to All** when you want uniform cutouts across all photos.
- **Precision Framing & View Zoom**:
  - Drag inside the stamp to move the stamp, or drag outside (or switch to **Move Photo**) to pan the photo.
  - Top-left anchored sizing and photo zoom — resizing a stamp or zooming the photo keeps your top-left anchor rock-solid.
  - **View Zoom** up to `400%` (`⌘+` / `⌘−` / `⌘0` or `⌘+Scroll`) to inspect and align stamps with millimeter precision.
- **Transparent PNG Export**: Save individual cutouts (`⌘S`) or batch-export all cutouts as transparent RGBA PNG files with embedded DPI metadata.
- **Print Preview, Cut Lines & PDF**: Arrange single or multiple cutouts across one or more pages (**A4**, **A5**, **US Letter**, **10 × 15 cm**, **13 × 18 cm**) with configurable margins, spacing, copies per cutout, optional dashed cut lines, multi-page PDF export, and native macOS printing (`⌘P`).
- **Bilingual UI**: Switch live between **English** and **Nederlands** in `View → Language` or in **About Stamps**.

---

## Installation (macOS 13+)

### Option 1: Download the macOS Installer (`.dmg`)
1. Download **`Stamps-1.0.0-macOS.dmg`** from the [Releases](https://github.com/Radiotechniman/Stamps-for-Mac/releases) page.
2. Open the `.dmg` file and drag **Stamps.app** into **Applications**.
3. On first launch, if macOS shows a warning for an unsigned/ad-hoc app, right-click **Stamps.app** → **Open** (or run `xattr -dr com.apple.quarantine /Applications/Stamps.app`).

### Option 2: Build & Install from Source (`install.sh`)
Requires macOS 13+ and Xcode Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/Radiotechniman/Stamps-for-Mac.git
cd Stamps-for-Mac
./install.sh
```

This compiles the release build, generates the app icon, bundles `Stamps.app`, installs it into `/Applications/Stamps.app`, and launches it.

### Option 3: Create your own `.dmg` Installer
```bash
./scripts/create_dmg.sh
```
The resulting installer image will be created at `build/Stamps-1.0.0-macOS.dmg`.

---

## Development & Tests

```bash
swift test
```

## License

MIT License — © 2026 **Radiotechniman** (The Netherlands). See [LICENSE](LICENSE).
