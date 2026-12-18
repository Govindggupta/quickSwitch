#!/bin/sh
set -eu
exec python3 - "$@" <<'PY'
import argparse
import json
import os
from pathlib import Path
import stat
import subprocess
import tempfile

parser = argparse.ArgumentParser(prog="setup-bindings.sh")
parser.add_argument("--dry-run", action="store_true")
parser.add_argument("--restore", action="store_true")
args = parser.parse_args()
path = Path.home() / ".config/hypr/bindings.lua"
if path.is_symlink() or not path.is_file():
    raise SystemExit(f"Expected a regular file at {path}")

block = b'''
-- BEGIN QuickSwitch
o.rebind("SUPER + SPACE", "QuickSwitch", hl.dsp.global("quickswitch:toggle"))
o.bind("SUPER + ALT + W", "Omarchy menu", { menu = "root" })
-- END QuickSwitch
'''
original = path.read_bytes()
installed = block in original
outside = original.replace(block, b"", 1)
if any(marker in outside for marker in (b"-- BEGIN QuickSwitch", b"-- END QuickSwitch", b"quickswitch:toggle")):
    raise SystemExit("Found edited or duplicate QuickSwitch bindings. Review bindings.lua manually.")
if installed != args.restore:
    print("QuickSwitch bindings already present." if installed else "No QuickSwitch bindings to remove.")
    raise SystemExit(0)


def hyprctl(command):
    try:
        rows = json.loads(subprocess.check_output(["hyprctl", "-j", command]))
    except (OSError, subprocess.CalledProcessError, ValueError):
        raise SystemExit(f"Cannot read hyprctl -j {command}. Run setup inside Hyprland.")
    if not isinstance(rows, list) or not all(isinstance(row, dict) for row in rows):
        raise SystemExit(f"Unexpected hyprctl response for {command}")
    return rows


if args.restore:
    updated = outside
else:
    if not any(s.get("name") == "quickswitch:toggle" for s in hyprctl("globalshortcuts")):
        raise SystemExit("Enable QuickSwitch first. Hyprland has no quickswitch:toggle shortcut.")
    for bind in hyprctl("binds"):
        if bind.get("submap"):
            continue
        key = bind["key"].upper()
        code = bind.get("keycode")
        if bind["modmask"] == 72 and (key == "W" or code == 25):
            raise SystemExit("Super+Alt+W is already assigned.")
        if bind["modmask"] == 64 and (key == "SPACE" or code == 65):
            if bind.get("description") != "Omarchy menu" or code:
                raise SystemExit("Super+Space has a custom binding.")
    updated = original + block

if args.dry_run:
    print("Would remove" if args.restore else "Would append", "this block in", path)
    print(block.decode(), end="")
    raise SystemExit(0)

with tempfile.NamedTemporaryFile(dir=path.parent, prefix="bindings.lua.quickswitch.", suffix=".bak", delete=False) as backup:
    backup.write(original)
print("Backup saved to", backup.name)
with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
    tmp.write(updated)
try:
    os.chmod(tmp.name, stat.S_IMODE(path.stat().st_mode))
    if path.is_symlink() or path.read_bytes() != original:
        raise SystemExit("Bindings changed during this run. Please retry.")
    os.replace(tmp.name, path)
finally:
    Path(tmp.name).unlink(missing_ok=True)
print("Updated", path, "Reload Hyprland if the change does not apply automatically.")
PY
