# 🗺️ Launchpad Plus Roadmap

Ideas for what could come after version 3.5. Nothing here is promised or scheduled; the order shows what looks most worthwhile. Existing features are listed in the [README](README.md).

**Effort:** S = small and contained · M = touches several parts of the app · L = a project of its own

## Start here

If only five things get built, these give the most for the work:

1. **Signed releases and automatic updates**: removes the hardest step for new users
2. **Full keyboard navigation in the grid**: makes the launcher usable without a mouse
3. **Undo for every layout change**: makes rearranging safe
4. **Search aliases and typo tolerance**: finds the app even when you type it "wrong"
5. **Layout profiles**: the first big feature the original Launchpad never had

## Next: polish what exists

| Feature | What it does | Effort |
|---|---|---|
| **Signed releases** | Publish signed and notarized builds, so nobody has to run `xattr` in Terminal. The release workflow has a job for this; it needs an Apple Developer ID and a first real run. | S |
| **Automatic updates** | Check for new versions, show the release notes and install with one click. Depends on signed releases. | M |
| **Keyboard navigation in the grid** | Select icons with the arrow keys on every page, not only in search and folders. Open with Enter, move with a modifier key. | M |
| **Undo and redo** | `⌘Z` for moving, grouping, renaming and hiding. Today only Reorganize can be undone. | M |
| **Typo-tolerant search** | "Sfari" finds Safari. Search already handles initials, accents and romanized names. | S |
| **Search aliases** | Give an app your own keywords, such as "ps" for Photoshop or "mail" for Outlook. | S |
| **Gesture tuning** | Sensitivity slider and a choice of finger count for the pinch gesture. | S |
| **VoiceOver support** | Announce pages, folders, selection and drag results, and offer actions for moving icons without dragging. | M |
| **First-start guide** | Choose the grid size, import an old layout, set up a way to open the launcher. | M |

## Later: beyond the original Launchpad

### Organize

| Feature | What it does | Effort |
|---|---|---|
| **Layout profiles** | Separate layouts for work, home or presenting, switched from the menu bar or with a shortcut. | L |
| **Focus integration** | Switch the profile when a macOS Focus turns on. Builds on layout profiles. | M |
| **Smart folders** | Folders that fill themselves: recently used, newly installed, not opened in 90 days, or everything from one developer. | M |
| **Automatic snapshots** | Keep the last few layouts and restore any of them, without exporting by hand. | S |
| **Folder colors and symbols** | Tell folders apart at a glance. | S |
| **Named pages** | A title for each page, shown at the page dots. | S |
| **More than apps** | Put files, folders, websites and Shortcuts on the grid. | L |

### Find and launch

| Feature | What it does | Effort |
|---|---|---|
| **Suggestions row** | Apps you usually open at this time of day, worked out only on this Mac. | M |
| **Running apps** | A dot under open apps, with Quit, Hide and Force Quit in the right-click menu. | S |
| **App actions in search** | Type "safari private" to open a private window, or run a Shortcut by name. | L |
| **Calculator and units** | Type `12*8` or `5 km in miles` and copy the answer with Enter. | M |
| **Launch groups** | Open a set of apps together, with an optional layout for their windows. Placing windows needs the Accessibility permission. | L |
| **Per-app shortcuts** | A global shortcut that opens or focuses one particular app. | M |

### Look

| Feature | What it does | Effort |
|---|---|---|
| **Custom icons** | Replace an app's icon inside the launcher only, leaving the app itself untouched. | S |
| **Themes** | Save background, label color, spacing and icon size together, and share them as a file. | M |
| **Light and dark backgrounds** | A different picture for each appearance. | S |
| **Matching motion** | Use the pinch gesture's zoom for the hot corner and shortcut too. | S |

## Exploring

Good ideas with an open question that decides whether they are possible.

| Feature | What it does | Open question |
|---|---|---|
| **iCloud sync** | The same layout on every Mac. | How to merge Macs with different apps installed? It also needs a Developer ID with iCloud enabled. |
| **Shortcuts and Siri** | Actions such as "Open launcher", "Switch profile" and "Search apps". | Do App Intents work with the current build, which doesn't use an Xcode project? |
| **Link and command-line control** | `launchpadplus://open?folder=Work` for scripts, Raycast or BetterTouchTool. | Which actions are safe to allow without asking? |
| **Notification badges** | Unread counts on icons, as in the Dock. | macOS offers no public way to read other apps' badges. |
| **App insights** | Disk space, last opened and version for every app, to help clean up. | Is it useful enough to justify a screen of its own? |
| **Homebrew support** | Mark apps installed with Homebrew and offer their updates. | Does this belong in a launcher? |
| **More languages** | German, Spanish, French, Japanese and Chinese first. | Who can check the translations? |

## Foundations

Less visible work that makes the rest easier.

- **Large libraries**: measure and tune scrolling and search with 500 or more apps
- **Automated interface tests**: cover drag and drop, uninstall and Add to Dock, which so far need checking by hand
- **Safer private interfaces**: detect when a macOS update breaks the pinch gesture, and say so in Settings instead of failing silently
- **Layout file versions**: number the export format, so that older backups keep working as features are added
- **README refresh**: update the download link, and drop the hot corner and gesture workarounds now that both are built in

## Principles

- **Private by default**: no accounts and no tracking; usage data stays on the Mac
- **Instant**: opening the launcher must never wait for a new feature
- **Optional**: anything that changes how the launcher behaves can be turned off
- **One tier**: new features join Plus+ and are not split into paid levels

## Suggesting a feature

Open an issue that describes what you are trying to do and what gets in the way today. A real situation helps more than a finished design.
