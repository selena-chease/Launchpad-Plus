# Changelog

## Unreleased

### Added

- **Keyboard navigation in the grid:** `↑` or `↓` selects an icon, the arrow keys move the selection, also across pages, and `↩` opens it. While nothing is selected, `←` and `→` still turn pages; `⌘←` and `⌘→` always do.
- Categories can be reordered with arrow buttons in the settings. The drag and drop meant for this never worked.
- Hidden apps found by the search have **Unhide App** in their context menu.
- **Reset to Defaults** asks before it resets anything.

### Fixed

**Layout**

- Hidden apps lost their place, folder and usage count as soon as the layout was saved again. They now return to where they were.
- The same happened to apps that were missing for a moment, for example during an update or while their disk wasn't connected. Their place is kept for 90 days, unless they are uninstalled from the launcher.
- An item moved to a full page landed on the next one. Now the last item of the full page makes room.
- Sorted views were left with half-empty pages after the grid size changed.
- *Recently Opened* and *Most Opened* are updated every time the launcher opens.
- Hiding or uninstalling the last app of an open folder left a dimmed grid that didn't respond to clicks.
- Dragging a file to the right edge of the last page added an empty page.

**Keyboard and selection**

- The arrow keys and `↩` did nothing in an open folder. They work now, and the folder scrolls to the selected app.
- In the paged view, selected icons were not highlighted. The same missing redraw affected the uninstall buttons shown while holding `⌥` and the highlights while dragging.
- The uninstall buttons could stay visible if `⌥` was released while a dialog was open.
- `esc` while renaming a folder or category saved the new name instead of discarding it.
- After renaming, typing goes to the search field again.
- With the settings open, typing went to the search field behind them.

**Settings**

- A valid product key is saved immediately, not only after **Apply**, and a wrong key no longer replaces a valid one.
- **Reset to Defaults** didn't update the grid or turn off *Start at Login*.
- The label color couldn't be reset: it became white instead of following light and dark mode. Grays couldn't be chosen at all, and other colors were slightly off.
- A number that was typed but not confirmed with `↩` counts when you click **Apply**.
- Deleting a category briefly turned it into a text field with the wrong name.
- Folders added under **Locations** are watched for new apps right away, and `~` is understood.
- If one saved setting can't be read, only that one returns to its default, not all of them.
- The global shortcut stayed off if the launcher was closed while a new one was being recorded.
- The icon size slider showed 10 as its minimum instead of 50.

**Apps**

- Safari could be offered for uninstalling, because it is a link to the system volume. Its icon also had an alias arrow.
- Updated apps show their new icon and name without restarting the launcher.
- **Add to Dock** does nothing if the current Dock can't be read, instead of replacing it.
- Files that can't be opened with an app show an error.
- In window mode, clicking the Dock icon closed a launcher that was behind other windows instead of bringing it forward.

### Performance

- *Show Hidden Apps in Search* no longer searches the disk on every key press.
- Reloading the grid takes less than half the time (5.7 → 2.4 ms with 84 apps).
- Installing an app causes one reload instead of one for every change in the folder.

### Development

- `Scripts/test.sh` compiles about three times as fast.
- `Tests/RegressionTests.swift` covers many of the bugs above, including drawing and key handling in a real window.
