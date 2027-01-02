<p align="center">
  <img src="docs/images/apps/Launchpad-Plus.png" width="128" height="128" alt="Launchpad Plus icon">
</p>

<h1 align="center">Launchpad Plus</h1>

<p align="center">A full-screen app launcher for macOS with folders, categories, instant search and a layout you control.</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15%2B-1f1f24" alt="macOS 15 or later">
  <img src="https://img.shields.io/badge/Swift-6-f05138" alt="Written in Swift">
  <a href="https://buymeacoffee.com/waikiki.com"><img src="https://img.shields.io/badge/Support-Buy%20Me%20a%20Coffee-ffdd00" alt="Support this project on Buy Me a Coffee"></a>
</p>

<p align="center">
  <a href="https://selena-chease.github.io/Launchpad-Plus/">Website</a> ·
  <a href="https://github.com/selena-chease/Launchpad-Plus/releases/tag/3.5">Download 3.5</a> ·
  <a href="TROUBLESHOOTING.md">Troubleshooting</a> ·
  <a href="ROADMAP.md">Roadmap</a>
</p>

## Overview

Apple removed Launchpad in macOS 26. Launchpad Plus brings the full-screen grid back and adds what the original never had: a grid size of your choice, categories, a free layout, and several ways to open it. Your layout is saved automatically and stays the way you left it.

## Features

- **Your own grid:** 2 to 20 columns, 2 to 15 rows and icons from 50 to 200 pixels, in pages or one vertical scroll
- **Free layout:** put icons anywhere and keep the empty spaces, or reorganize by name, date added, usage or icon color
- **Folders:** drop one app onto another, rename folders in place and open everything in them at once
- **Categories:** tag an app with as many categories as you like and start a whole category with one key
- **Search:** start typing to find apps by name, initials or without accents, including inside folders
- **Ways to open:** global shortcut, hot corner, F4, menu bar icon, Dock menu, or a trackpad pinch that follows your fingers (experimental)
- **App management:** rename, hide or uninstall apps with their related files, which go to the Trash
- **Appearance:** light and dark mode, system blur, your wallpaper or your own picture, full screen or in a window
- **Backup:** export and import your layout, or import the one from Apple’s Launchpad (beta)

## Screenshots

Some details can differ from the current version.

### Launcher

![Launcher with a search field, five rows of apps, page dots and the Dock](docs/images/web/Launchpad-4.jpg)

### Folders

![An open folder with a grid of apps](docs/images/web/Launchpad-3.jpg)

### Search

![Search results for two typed letters](docs/images/web/Launchpad-2.jpg)

### Categories

![Categories page with six groups of apps](docs/images/web/LaunchpadUpcoming-2.jpg)

### Light mode

![Launcher in light mode with ten columns](docs/images/web/Launchpad-9.jpg)

### Settings

![Layout settings with grid size, icon size and transparency](docs/images/web/LaunchpadSettings-2.jpg)

## Requirements

- macOS 15 or later
- Xcode 26 or later, only to build from source

## Installation

### Download

1. Download `Launchpad.Plus.app.zip` from the [3.5 release](https://github.com/selena-chease/Launchpad-Plus/releases/tag/3.5) and unzip it. On an Intel Mac, [build it from source](#build-from-source) instead.
2. Move Launchpad Plus to your Applications folder and open it.
3. Enter your product key under **Settings → Activation**.

If macOS blocks the app, open **System Settings → Privacy & Security** and choose **Open Anyway**. Only do this if you trust the download. The [quick fix](QUICKFIX.md) and the [troubleshooting guide](TROUBLESHOOTING.md) have more help.

### Build from source

```sh
git clone https://github.com/selena-chease/Launchpad-Plus.git
cd Launchpad-Plus
./build.sh
open "Launchpad Plus.app"
```

## Keyboard shortcuts

| Keys | Action |
| --- | --- |
| Type anything | Search |
| `←` `→` | Previous or next page, while no icon is selected |
| `⌘←` `⌘→` | Previous or next page, always |
| `↑` `↓` | Select an icon |
| `↑` `↓` `←` `→` | Move the selection in the grid, search results and folders |
| `↩` | Open the selected app or folder |
| `⌘`-click | Select several items to open, move, group or hide |
| `⌘↑` `⌘↓` | Jump to the top or bottom in the scrolling view |
| `⌘,` | Settings |
| `⌘R` | Reload all apps |
| Hold `⌥` | Show uninstall buttons |
| `esc` | Go back, then close |

## Privacy and security

- Your layout and settings are stored on your Mac.
- The F4 key needs the Accessibility permission; the other ways to open the launcher do not.
- The trackpad pinch uses a private macOS interface and is off by default.
- Uninstalling moves files to the Trash and never deletes them directly.

## Development

`build.sh` compiles the sources in `Launchpad/`, adds the icon, `Resources/Info.plist` and the translations, signs the app and copies `Launchpad Plus.app` into the project folder. The version is set in `Resources/Info.plist`.

By default the app is built for the current Mac and signed ad-hoc. Both can be changed:

```sh
ARCHS="arm64 x86_64" SIGN_IDENTITY="Developer ID Application: …" ./build.sh
```

Run the tests with:

```sh
./Scripts/test.sh
```

They run outside the app and don’t touch your own layout or settings. Run only one instance at a time. Arguments are passed on to `xctest`, for example `-XCTest LaunchpadPlusTests.GridEditorTests`.

The interface is available in English and Hungarian.

## Documentation

- [Quick fix](QUICKFIX.md): opening the app when macOS blocks it
- [Troubleshooting](TROUBLESHOOTING.md): solutions to common problems
- [Roadmap](ROADMAP.md): ideas for future versions
- [Changelog](CHANGELOG.md): what changed since version 3.5

## Pricing and support

Launchpad Plus costs **$5**, one time. The **Plus bundle** has all five apps for **$15**.

**[Buy or support on Buy Me a Coffee](https://buymeacoffee.com/waikiki.com)**

Found a problem or have an idea? [Open an issue](https://github.com/selena-chease/Launchpad-Plus/issues).

## More Plus apps

| App | Description |
| --- | --- |
| [Finder Plus](https://selena-chease.github.io/Finder-Plus/) | A file manager with tabs, panes and disk cleanup |
| [AirPlay Plus](https://selena-chease.github.io/AirPlay-Plus/) | Streams almost any video to your Apple TV |
| [Clipboard Plus](https://selena-chease.github.io/Clipboard-Plus/) | A clipboard history with search, boards and sync |
| [Finance Plus](https://selena-chease.github.io/Finance-Plus/) | Investments, savings and spending in one place |

## License

Development and testing are free; personal and commercial use needs a purchased license. See [LICENSE.md](LICENSE.md).

---

Launchpad Plus is an independent project, not affiliated with or endorsed by Apple.
