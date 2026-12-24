# QuickSwitch

Switch windows and launch apps from the keyboard in Omarchy. Matching windows always come first, even if the query exactly matches the name of another app. Type `chr` and press Enter to focus Chrome when it is the first match.

![Two Chrome windows listed above Chromium and Chr](preview.png)

The preview shows sample windows with the Starship theme. QuickSwitch searches the window titles Hyprland exposes. It cannot search background tabs inside a browser window.

## Requirements

- Omarchy with Quickshell, the menu plugin API and Hyprland Lua bindings. Tested on Omarchy 4.6.1.
- Git to install. The optional original-name lookup uses Bash, find, awk and head.
- Python 3 and hyprctl for the optional shortcut helper.

## Install

Omarchy runs plugins with your desktop permissions. Review the code before enabling it.

```sh
omarchy plugin add https://github.com/Govindggupta/quickSwitch.git --enable
omarchy-shell quickswitch toggle
```

If you installed the early local build with ID `quickswitch`, disable it first with `omarchy plugin disable quickswitch`. Both builds use the same shortcut, preferences and usage history. Enable only one at a time.

## Set up keyboard shortcuts

The optional setup script assigns **Super+Space** to QuickSwitch and **Super+Z** to the Omarchy menu. If you used an earlier version, rerun the script to move the menu from **Super+Alt+W** to **Super+Z**.

Preview the change, then run the second command to apply it.

```sh
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/setup-bindings.sh --dry-run
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/setup-bindings.sh
```

The script checks for shortcut conflicts and saves a backup next to `~/.config/hypr/bindings.lua` before editing it. Run `hyprctl reload` if changes do not apply automatically. Custom installations can bind `hl.dsp.global("quickswitch:toggle")` directly.

## Use QuickSwitch

| Key | Action |
| --- | --- |
| Enter or Ctrl+J | Focus the window or activate the selected item |
| Shift+Enter | Bring the window to this workspace |
| Ctrl+Enter | Request another instance and keep QuickSwitch open when possible |
| Up, Down, Tab, Shift+Tab, Ctrl+N, Ctrl+P | Move through results |
| Ctrl+W | Toggle the current workspace filter for this search |
| Ctrl+H | Delete the previous character |
| Ctrl+, | Open preferences |
| Esc | Cancel confirmation or close |
| Number keys or F1 through F12 | Activate a row when direct selection is enabled |

Press Enter immediately after opening to return to the previous window if one is available. Type several words to narrow the list. Search with `gh omarchy` or `ddg quickshell` to open a web query in the default browser. Only activating the web result sends the query to the browser.

### Omarchy menus

Type `omarchy` to find Apps, Appearance, Trigger, Setup, Install, Remove, Update, Learn and System. Install, Remove and Update open their menus. You choose what to change there.

Search directly for **Theme**, **Background** (`wallpaper`), **Plugins**, **Display** (`monitor`), **Audio** (`sound`), **Bluetooth**, **Wi-Fi** (`wifi`), **Clipboard History** or **Keybindings** (`shortcuts`). Press Enter on the result marked **Omarchy**. Matching windows still come first.

These results appear only when you type. To hide them and the power actions, go to **General** in QuickSwitch settings (Ctrl+,) and turn off **Include system actions and Omarchy menus**.

## Configure

The graphical controls and these commands share `~/.config/omarchy/quickswitch.json`. QuickSwitch follows the current Omarchy theme.

```sh
omarchy-shell quickswitch openSettings
omarchy-shell quickswitch openSettingsPage appearance
omarchy-shell quickswitch setFuzzy true
omarchy-shell quickswitch setFuzzy false
```

Page names are `general`, `appearance`, `behavior`, `web`, and `shortcuts`. Strict matching is the default. Usage counts by desktop ID live in `~/.local/state/omarchy/quickswitch-stats.json`. QuickSwitch does not save queries or window titles.

## Reload local changes

After editing QuickSwitch, run this command from the project root in your Omarchy session.

```sh
./scripts/reload.sh
```

The script checks the QML with Qt 6, copies changed runtime files to the enabled QuickSwitch installation, and restarts the Omarchy shell. The bar briefly disappears. The script verifies that QuickSwitch registers its shortcut again. It keeps the installed manifest, preferences, and keybindings.

## Remove

If you used the shortcut helper, restore your bindings before removing the plugin.

```sh
bash ~/.config/omarchy/plugins/io.github.govindggupta.quickswitch/scripts/restore-bindings.sh
omarchy plugin remove io.github.govindggupta.quickswitch
```

Your preferences and usage history remain in the two files listed above.

## License and credits

QuickSwitch is available under the [MIT License](LICENSE).

[Daniel Landau’s GNOME Switcher](https://github.com/daniellandau/switcher) (GPLv3 or later) inspired the launcher and its keyboard controls. [OmaDock](https://github.com/thepathless/omadock) inspired the settings layout.
