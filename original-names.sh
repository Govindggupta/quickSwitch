#!/usr/bin/env bash
# Quickshell exposes the translated display name. Read the unlocalized Name only on request.
IFS=: read -r -a roots <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
for root in "${XDG_DATA_HOME:-$HOME/.local/share}" "${roots[@]}"; do
  [[ -d "$root/applications" ]] || continue
  (cd "$root/applications" && find . -name '*.desktop' -type f -exec awk '
    FNR == 1 { group = 0 }
    /^\[/ { group = ($0 == "[Desktop Entry]") }
    group && /^Name=/ {
      id = substr(FILENAME, 3)
      sub(/\.desktop$/, "", id)
      gsub("/", "-", id)
      print id "\t" substr($0, 6, 256)
      nextfile
    }' {} +)
done | awk -F '\t' 'NF == 2 && !seen[$1]++' | head -n 8192
