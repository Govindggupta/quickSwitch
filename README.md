# QuickSwitch

A keyboard launcher for [Omarchy](https://omarchy.org) that puts **open windows first**. Find a window by title, launch an app, or open an Omarchy menu from the same search box.

[![Version](https://img.shields.io/badge/version-v0.1.0-blue?style=flat-square)](manifest.json)
[![License](https://img.shields.io/badge/license-MIT-blue?style=flat-square)](LICENSE)

[Quick start](#quick-start) · [Features](#features) · [Settings](#settings) · [Keyboard shortcuts](#keyboard-shortcuts) · [Update or remove](#update-or-remove)

![QuickSwitch on Tokyo Night with eight windows, row shortcuts on the left and workspace numbers on the right](preview.png)

## Quick start

You'll need Git and an Omarchy installation with Quickshell, menu plugins, Hyprland Lua bindings and the `omarchy-hyprland-session-locked` helper. QuickSwitch checks the session before opening and stays closed if it cannot verify that the desktop is unlocked. Plugins run with your desktop permissions, so review the code before enabling QuickSwitch.

```sh
omarchy plugin add https://github.com/Govindggupta/quickSwitch.git --enable
omarchy-shell quickswitch toggle
```

Type part of an app name or window title and press <kbd>Enter</kbd>. To return to your previous window, open QuickSwitch and press <kbd>Enter</kbd> without typing.

### Set up Super+Space

The optional helper assigns <kbd>Super</kbd>+<kbd>Space</kbd> to QuickSwitch and moves the Omarchy menu to <kbd>Super</kbd>+<kbd>Z</kbd>. It needs Python 3 and `hyprctl`.

Preview the changes first.

```sh
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/setup-bindings.sh --dry-run
```

Run the helper without `--dry-run` to apply them.

```sh
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/setup-bindings.sh
```

The helper checks for conflicts and backs up `~/.config/hypr/bindings.lua` before editing it. Run `hyprctl reload` if the shortcuts don't take effect.

<details>
<summary>Custom shortcuts and earlier installations</summary>

- To choose your own shortcut, bind `hl.dsp.global("quickswitch:toggle")` in `bindings.lua` instead of running the helper.
- If the old helper assigned the Omarchy menu to Super+Alt+W, rerun it to move the menu to Super+Z.
- If you installed the early local build with ID `quickswitch`, run `omarchy plugin disable quickswitch` before enabling this version. Both builds share the shortcut, settings and launch counts.

</details>

## Features

### Switch windows or launch apps

In this example, typing `chr` puts both open Chrome windows above Chromium. Type `chr keyboard` to narrow the list to **Keyboard shortcuts**.

![Typing chr, selecting the second Chrome window above Chromium and switching to Keyboard shortcuts](assets/demo-switching.gif)

- **Search by title.** QuickSwitch sees window titles reported by Hyprland. It can't search background browser tabs.
- **Launch an app.** Frequently launched apps appear first among app results. Only launches from QuickSwitch count.
- **Work across workspaces.** Press <kbd>Ctrl</kbd>+<kbd>W</kbd> to show only windows on this workspace, or <kbd>Shift</kbd>+<kbd>Enter</kbd> to bring a window here.

### Open Omarchy menus

Type `omarchy` to browse the main menu, or go straight to a destination with `plugins`, `wallpaper`, `wifi`, `sound` or `shortcuts`. Choose the row marked **Omarchy**.

![Searching for omarchy shows Apps, Appearance, Trigger, Setup, Install, Remove, Update, Learn and System](assets/omarchy-menu.png)

**Install**, **Remove** and **Update** open their respective menus. You choose what to change there. You can also search for power actions such as `lock` or `sleep`. QuickSwitch asks for confirmation before logging out, restarting or shutting down.

### Change the theme

Type `theme`, select **Theme** and choose a theme in Omarchy's picker. QuickSwitch follows the new colors automatically.

![Opening the theme picker from QuickSwitch, choosing Catppuccin Latte and reopening the launcher](assets/demo-theme.gif)

Compare **Tokyo Night** (left) and **Catppuccin Latte** (right) with function keys enabled.

![Dark and light versions of QuickSwitch showing the same five windows and F1 through F5 shortcuts](assets/themes.png)

### Search the web

Type a provider keyword, a space and your query. Try `gh omarchy` for GitHub, `ddg quickshell` for DuckDuckGo or `wiki wayland` for Wikipedia. QuickSwitch sends the query to your browser only when you activate the web result.

## Settings

Press <kbd>Ctrl</kbd>+<kbd>,</kbd> in QuickSwitch. Search for a setting by name or use the sidebar. Changes apply immediately.

![Search and activation settings showing fuzzy matching, relevance, automatic activation and row shortcuts](assets/settings.png)

| Page | What you can do |
| --- | --- |
| General | Limit results, open on the focused monitor, filter by workspace, or hide system actions and Omarchy menus. |
| Appearance | Adjust the width, text and icons. Show workspace numbers, untranslated app names or executable names. |
| Search & activation | Enable fuzzy matching so `chm` finds Chrome, sort by relevance, activate a single match automatically, or select rows by number or function key. |
| Web search | Enable or disable web search and add your own providers. Use an HTTPS URL with `{q}` where the query belongs. |
| Shortcuts | Look up keyboard controls. |

The default launcher uses **40% of the screen width**, **20 px text** and **25 px icons**. In the screenshots, the key on the left selects a row. The number on the right tells you which workspace contains that window. Both columns are off by default.

<details>
<summary>Terminal commands and local files</summary>

```sh
omarchy-shell quickswitch openSettings
omarchy-shell quickswitch openSettingsPage appearance
omarchy-shell quickswitch setFuzzy true
```

Page names are `general`, `appearance`, `behavior`, `web` and `shortcuts`. Run `omarchy-shell quickswitch setFuzzy false` to restore strict matching, the default. Looking up untranslated names uses Bash, `find`, `awk` and `head`.

QuickSwitch stores settings in `~/.config/omarchy/quickswitch.json` and launch counts by desktop ID in `~/.local/state/omarchy/quickswitch-stats.json`. It doesn't save queries or window titles.

</details>

## Keyboard shortcuts

| Key | Action |
| --- | --- |
| Enter or Ctrl+J | Activate the selected result |
| ↑ or ↓, Shift+Tab or Tab, Ctrl+P or Ctrl+N | Select the previous or next result |
| Shift+Enter | Bring the selected window to this workspace |
| Ctrl+Enter | Request another instance and keep QuickSwitch open when possible |
| Ctrl+W | Toggle the current workspace filter for this search |
| Ctrl+H | Delete the previous character |
| Ctrl+, | Open settings |
| 1–9 and 0, or F1–F12 | Activate a row when **Select by position** is enabled |
| Esc | Cancel a confirmation or close QuickSwitch |

If you often type numbers into searches, set **Select by position** to **Function keys** or **Off**.

## Update or remove

Update the installed plugin with the Omarchy CLI.

```sh
omarchy plugin update io.github.govindggupta.quickswitch
```

If you used the shortcut helper, restore your bindings **before** removing QuickSwitch.

```sh
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/restore-bindings.sh
```

Remove the plugin with the command below. Your settings and launch counts stay on disk.

```sh
omarchy plugin remove io.github.govindggupta.quickswitch
```

<details>
<summary>Reload changes from a local checkout</summary>

Run the validator from the project root in an Omarchy session. It checks the manifest and translation files, then runs Qt 6 `qmllint` against the installed Omarchy modules. It reports known Qt metadata warnings separately and fails on unexpected warnings or errors.

```sh
./scripts/validate.sh
```

To apply local changes, run the reload script.

```sh
./scripts/reload.sh
```

The reload script checks the QML, copies changed runtime files to the enabled installation, restarts the Omarchy shell and verifies shortcut registration. The bar briefly disappears. The installed manifest, preferences and keybindings stay in place.

</details>

## License and credits

QuickSwitch is available under the [MIT License](LICENSE).

[Daniel Landau's GNOME Switcher](https://github.com/daniellandau/switcher) (GPLv3 or later) inspired the launcher and its keyboard controls. [OmaDock](https://github.com/thepathless/omadock) inspired the settings layout.

The screenshots and GIFs show QuickSwitch with sample windows on an isolated desktop. Sway handled the window switch in the demo.
