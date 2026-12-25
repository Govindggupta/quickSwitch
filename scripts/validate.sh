#!/usr/bin/env bash
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"
shell="${OMARCHY_PATH:?Run inside Omarchy}/shell"
omarchy plugin validate "$PWD"
jq empty manifest.json i18n/*.json settings/i18n/*.json

# Use Omarchy's module descriptors directly. The system qmllint can be Qt 5.
/usr/lib/qt6/bin/qmllint --ignore-settings -I "$shell" \
  -i "$shell/Commons/qmldir" -i "$shell/Ui/qmldir" --json - \
  *.qml settings/*.qml logic/Search.js settings/Preferences.js |
jq -er '
  # Quickshell omits some base types from its tooling metadata. Omarchy exposes
  # font, spacing and menu tokens through generic QtObject properties.
  def metadata($file):
    .type == "warning" and (
      ($file == "Launcher.qml" and .id == "uncreatable-type" and .message == "Type PanelWindow is not creatable.") or
      ($file == "QuickSwitch.qml" and .id == "import" and (.message | startswith("PostReloadHook was not found."))) or
      ($file == "QuickSwitch.qml" and .id == "unresolved-type" and .message == "Type GlobalShortcut is used but it is not resolved") or
      (.id == "missing-property" and (.message | test("^Member \"(menuFamily|family|body|lg|controlPaddingX|controlPaddingY|controlHeight|controlGap|xs|subtitle|caption|scrim|title|bodySmall|md)\" not found on type \"QObject\"$")))
    );
  [.files[] | .filename as $f | .warnings[] | select(.type != "info")
    | {known: metadata($f), text: "\($f):\(.line):\(.column): \(.message) [\(.id)]"}] as $all
  | [$all[] | select(.known | not) | .text] as $issues
  | if ($issues | length) > 0 then ($issues | join("\n") + "\n") | halt_error(1)
    else "Validated \(.files | length) files. \($all | length) known Qt metadata warnings, no unexpected diagnostics." end'
