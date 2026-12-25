#!/usr/bin/env bash
# Sync this checkout to the enabled QuickSwitch installation and restart the shell.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "$*" >&2
  exit 1
}

./scripts/validate.sh
project_id=$(jq -er .id manifest.json)
id=$(omarchy plugin list --json | jq -er --arg id "$project_id" '
  [.[] | select(.enabled and (.id == $id or .id == "quickswitch")) | .id]
  | if length == 1 then .[0] else error("Enable exactly one QuickSwitch installation before reloading.") end')
target="$HOME/.config/omarchy/plugins/$id"
omarchy plugin validate "$target"
[[ $(jq -er .id "$target/manifest.json") == "$id" ]] || fail "Unexpected plugin ID in $target."

# The early local build has a different manifest ID. Keep the installed manifest.
files=(*.qml settings/*.qml logic/Search.js settings/Preferences.js i18n/*.json settings/i18n/*.json original-names.sh scripts/{setup,restore}-bindings.sh)
for file in "${files[@]}"; do
  [[ -f $file ]] || fail "Missing QuickSwitch file: $file"
done
if omarchy-hyprland-session-locked || [[ $? != 1 ]]; then
  fail "Cannot confirm the session is unlocked. QuickSwitch was not reloaded."
fi
mkdir -p "$target"/{logic,i18n,settings/i18n,scripts}
for file in "${files[@]}"; do
  if ! cmp -s "$file" "$target/$file"; then
    cp -T --preserve=mode "$file" "$target/$file"
    echo "Updated $file"
  fi
done

echo "Restarting the Omarchy shell..."
omarchy restart shell
for attempt in {1..50}; do
  if hyprctl -j globalshortcuts | jq -e 'any(.[]; .name == "quickswitch:toggle")' >/dev/null; then
    echo "QuickSwitch reloaded. Shortcut registered."
    exit 0
  fi
  sleep 0.2
done
fail "The shell restarted, but QuickSwitch did not register its shortcut."
