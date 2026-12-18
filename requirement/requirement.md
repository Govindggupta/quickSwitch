# QuickSwitch requirements

These 17 requirements follow the original numbering in `requiredchanges.txt`. The notes mark **#1 and #6 as done** and defer **#10**. The other 14 requests are open.

## 1. Show the correct workspace number

**Done.** Show the workspace number the user sees on that monitor. For example, Hyprland ID `19` on the second monitor should appear as `9`. Show the number alone, without a `WS` prefix. Turning number shortcuts on or off must leave the workspace number unchanged.

## 2. Use smaller default sizes

Use these defaults for new installations and missing settings. Preserve any sizes the user has already saved.

| Setting | Current default | Requested default |
| --- | ---: | ---: |
| Launcher width | 80% of screen width | 50% of screen width |
| Text size | 32 px | 20 px |
| Icon size | 32 px | 22 px |

## 3. Turn off all QuickSwitch animations when requested

When QuickSwitch animations are **Off**, the launcher and settings should open, respond to navigation and close immediately. No fade, slide or selection animation should remain. **Minimal** animations should run only when Omarchy also allows animations.

## 4. Open the theme and background pickers from search

Search for `theme` to find Omarchy’s theme picker. Search for `background` or `wallpaper` to find its background picker. Activating a result should open the corresponding picker so the user can choose what to apply.

## 5. Improve readability across Omarchy themes

Use the active Omarchy palette and update QuickSwitch when the theme changes. Make the selected row, matched letters, window title and workspace number easy to distinguish in both light and dark themes.

## 6. Make each part of a result easy to identify

**Marked done in the notes.** Give the activation shortcut, icon, app name, window title and workspace number distinct, aligned positions. Keep the app name prominent and shorten long titles before they crowd the numbers.

| Shortcut | App | Window title | Workspace |
| --- | --- | --- | ---: |
| 1 | Google Chrome | Inbox — Work | 9 |
| 2 | Terminal | Project files | 2 |
| 3 | Calculator | | |

In the first row, pressing **1** selects Chrome on workspace **9**. Hide shortcuts and workspace numbers when their respective settings are disabled. Leave the title and workspace blank for apps without an open window.

## 7. Show an icon for web searches

Display the search provider’s icon in the same position as an app icon. Use a search or globe icon when the provider has no icon available. Respect the user’s setting to hide all icons.

## 8. Make system action icons visible

Keep the icons for Lock, Sleep, Hibernate, Log out, Restart and Shut down clearly visible against the background. Check selected and unselected rows in light and dark themes, along with any confirmation prompts.

## 9. Let users type numbers in web searches

After an enabled provider keyword and a space, show only that provider’s search result. Treat digits as query text even when number shortcuts are enabled.

For example, typing `gh 2026` should keep all four digits in the search field. Nothing should open until the user submits the search. Removing the provider prefix should restore local results and number shortcuts.

## 10. Explore Zen-style search shortcuts

**Deferred.** Explore turning a typed shorthand into a visible provider label so the user can continue typing the search query. Decide later how to enter, edit and exit this mode. The number-key fix in #9 can proceed independently.

## 11. Show frequently used apps when the search field is empty

**Proposed interpretation.** With an empty search field, list open windows first and fill the remaining rows with the apps launched most often through QuickSwitch. If there are no eligible windows, start with those apps.

Use a stable app order when there is no launch history. If the user types a query with no matches, show the empty result message.

## 12. Choose a more convenient Omarchy menu shortcut

Replace the current **Super+Alt+W** shortcut for the original Omarchy menu with an easier combination. Keep the menu accessible alongside QuickSwitch and check for conflicts with existing bindings. The replacement combination is still undecided.

## 13. Add shortcuts to more Omarchy settings

Let users search for commonly used settings and open the corresponding Omarchy menu page directly. Display, audio and Bluetooth are candidates. The final list is still open. Avoid duplicating existing entries or the pickers in #4.

## 14. Offer two launcher positions

Keep the launcher horizontally centered. Give users exactly two vertical placement options.

- **Top center** places the launcher slightly lower than its current position, leaving more space above it.
- **Screen center** centers the launcher vertically as well as horizontally.

## 15. Let users choose two QuickSwitch shortcuts

Add **Primary shortcut** and **Secondary shortcut** controls to QuickSwitch settings. Both shortcuts should toggle the same launcher. These controls are separate from the Omarchy menu shortcut in #12 and the number keys used to select results.

## 16. Close QuickSwitch after opening a new window

When the user presses **Ctrl+Enter** on an app or window, request a new window of that app and dismiss QuickSwitch. The user should be able to work in the new window without pressing **Esc** first.

## 17. Offer a translucent or frosted-glass theme

Let users choose a translucent launcher background that shows some of the desktop behind it. A frosted-glass effect could soften the background with blur. Keep the search field, result text, icons and selected row readable over both light and dark wallpapers.
