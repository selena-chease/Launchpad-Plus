# 🚀 Launchpad Plus

[![Build](https://github.com/kristof12345/Launchpad/actions/workflows/build.yml/badge.svg)](https://github.com/kristof12345/Launchpad/actions/workflows/build.yml)
[![macOS](https://img.shields.io/badge/macOS-15.6+-blue.svg)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6.0-orange.svg)](https://swift.org)

A beautiful, modern macOS application launcher with glass morphism design, inspired by macOS Launchpad but with enhanced functionality and customization. As you might know, Apple removed Launchpad in macOS 26. This app offers a complete replacement with more features and a fully customizable, persistent grid.

If you like this project and want to support further development:

<a href="https://www.buymeacoffee.com/Waikiki.com" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" style="height: 60px !important;width: 217px !important;" ></a>

**[📥 Download Launchpad Plus v3.3](https://github.com/kristof12345/Launchpad/releases/download/v3.3/LaunchpadPlus.app.zip)**

**macOS Security Warning?** If macOS blocks the app, see our **[Quick Fix Guide](QUICKFIX.md)**.

## ✨ Features

### 🎨 **Modern Design**
- Glass morphism UI with translucent, blurred backgrounds
- Smooth animations and fluid transitions throughout
- Justified grid layout – icons evenly distributed
- Responsive layout adapts to any screen size
- Consistent alignment across all views

![Launchpad Main Interface](docs/images/Launchpad-1.png)

### 🔍 **Smart Search**
- Real-time fuzzy search as you type
- Press Enter to launch the first result
- Vertical scrolling through results
- Search within folders automatically
- Clean empty state for no results

![Search Functionality](docs/images/Launchpad-2.png)

### 🗂️ **Folders & Organization**
- Drag one app onto another to create folders
- Click folder names to rename instantly
- Drag apps in/out of folders seamlessly
- Rearrange icons with drag & drop
- Visual feedback during interactions
- Auto-save all layout changes
- Smart overflow to new pages

![Folder](docs/images/Launchpad-4.png)
![Folders](docs/images/Launchpad-5.png)
![Folders](docs/images/Launchpad-3.png)

### 🎮 **Navigation Methods**

#### ⌨️ **Keyboard**
- `←/→` – Navigate pages
- `CMD + ↑/↓` – Jump to the top or bottom (vertical scroll view)
- `↑/↓/←/→` – Select an app in search results and folders
- `ENTER` – Launch the selected app
- `CMD + click` – Select several items to open, move, group or hide them together
- `CMD + ,` – Open settings
- `CMD + R` – Reload all apps
- `Hold ⌥` – Show uninstall buttons
- `ESC` – Go back, then close

#### 🖱️ **Mouse & Trackpad**
- Click page dots for direct navigation
- Scroll horizontally (trackpad swipe) or vertically (mouse wheel) to change pages
- Click and drag left/right to swipe between pages (similar to macOS Launchpad)
- Vertical scrolling in search mode
- Click inside folders without closing app

#### 📱 **Touch Support**
- Tap to launch applications
- Long press and drag to reorder
- Swipe for page navigation

## ⚙️ **Settings & Customization**

![Settings](docs/images/Launchpad-6.png)

### 🎛️ **Grid Layout**
- **Columns**: 2–20 per page
- **Rows**: 2–15 per page  
- **Folder Grid**: Separate 2–8 columns, 1–6 rows
- **Icon Size**: 50–200 px with fine control
- **Real-time Preview**: Changes apply instantly

### 🧩 **Views**
- **Pages** or **Vertical Scroll**, full screen or in a resizable **window**
- **Free Layout**: put icons anywhere and keep the empty spaces
- **Names** can be hidden, and the margin can differ per display
- **Reorganize** the layout by name, Apple apps first, date added, usage or icon color, with undo

### 🚀 **Ways to Open**
- Global keyboard shortcut
- Hot corner to open and close, optionally with a modifier key
- F4 key (needs the Accessibility permission)
- Pinch with four or five fingers to open, spread them to close; the launcher follows your fingers (experimental, uses a private macOS interface)
- Menu bar icon and Dock menu with recent or all apps
- Choose the display: with the pointer, the main one, or the one with the Dock

### 🖱️ **Right-click Menu**
- Show in Finder, Get Info, rename, add to Dock, move to page, categories, hide
- Uninstall apps together with their related files; everything goes to the Trash
- Drop files on an app to open them with it

### 🎨 **Animations & Behavior**
- **Drop Delay**: 0.0–3.0s for drag feedback
- **Scroll Sensitivity**: Configurable thresholds
- **Scroll Debounce**: 0.0–3.0s for smooth navigation
- **Start at Login**: Auto-launch on system startup
- **Show Dock**: Toggle dock visibility

### 💾 **Layout Management**
- **Auto-save**: All changes saved automatically
- **Export/Import**: Backup layouts as JSON
- **Reset Options**: Return to defaults
- **Cross-Device**: Share layouts between machines

## 🚀 Quick Start

### 📥 **Installation**

1. **Download** the latest release from [GitHub Releases](https://github.com/kristof12345/Launchpad/releases)
2. **Unzip** the downloaded file
3. **Move** Launchpad Plus to your Applications folder
4. **Remove quarantine** (required for unsigned apps):
   ```bash
   xattr -cr /Applications/Launchpad*Plus.app
   ```
5. **Launch** Launchpad Plus from Applications

> **Having trouble?** Check the [🛠️ Troubleshooting Guide](TROUBLESHOOTING.md#-macos-security--gatekeeper-issues) for detailed instructions.

### 📥 **First Launch**
1. App scans `/Applications` and `/System/Applications`
2. Apps sorted alphabetically by default
3. Drag & drop to customize layout
4. Create folders by dragging apps together
5. All changes auto-saved

### 💡 **Daily Usage**
- **Search**: Type to filter instantly, press Enter to launch first result
- **Navigate**: Arrow keys, dots, or scroll
- **Launch**: Click any app icon
- **Organize**: Drag to rearrange or create folders
- **Rename**: Click folder names
- **Exit**: Press ESC, activate another app, or click the Launchpad dock icon when already

## 🏗️ **Technical Overview**

### 🌍 **Localization**
- English and Hungarian translations
- Easy to add new languages
- Centralized string management

### 📦 **Requirements**
- macOS 15.6 or later
- Swift 6.0
- Universal binary (Apple Silicon + Intel)

## Hot corner support
Use this free app to assign any app to your macOS hot corners:
https://apps.apple.com/hu/app/hot-corners/id1672176975?l=hu&mt=12
<img width="727" height="501" alt="Képernyőfotó 2025-10-16 - 16 00 06" src="https://github.com/user-attachments/assets/cb0368f1-aadb-4f03-9107-d6398c2fa8e7" />

## Custom gesture support
Create a keyboard shortcut using BetterTouchTool or similar:
<img width="1512" height="456" alt="Képernyőfotó 2025-10-19 - 15 29 50" src="https://github.com/user-attachments/assets/79a83933-c7e9-4d05-a731-51477d6ea51b" />


## 🔨 **Build & Run**

```bash
./build.sh
open "Launchpad Plus.app"
```

`build.sh` compiles all Swift sources in `Launchpad/` with `swiftc -O` (Swift 6 language mode), compiles the light/dark app icon from `Launchpad/AppIcon.icon`, bundles `Resources/Info.plist` and the localizations, signs the app in a clean staging directory, then copies `Launchpad Plus.app` into the project root. It requires Xcode 26 or later. The app version is set in `Resources/Info.plist`.

By default the app is built for the current Mac and signed ad-hoc. Both can be overridden:

```bash
ARCHS="arm64 x86_64" SIGN_IDENTITY="Developer ID Application: …" ./build.sh
```

## 🧪 **Testing**

```bash
./Scripts/test.sh
```

The script compiles the app code and the XCTest suite with `swiftc` and runs them outside the app, so your own Launchpad layout, settings and exports are not touched. The tests share saved state, so run only one instance at a time. Arguments are passed on to `xctest`, for example `-XCTest LaunchpadPlusTests.ActivationSettingsTests`.

## 🔑 **Activation**

All features are included in a single tier, **Plus+**, unlocked with a product key under **Settings → Activation**.

## 📚 Documentation

- **[⚡ Quick Fix](QUICKFIX.md)** - Fast solution for macOS security warnings (1 minute)
- **[🛠️ Troubleshooting Guide](TROUBLESHOOTING.md)** - Solutions for common issues and detailed explanations
