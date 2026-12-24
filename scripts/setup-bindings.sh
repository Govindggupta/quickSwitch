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
o.bind("SUPER + Z", "Omarchy menu", { menu = "root" })
-- END QuickSwitch
'''
legacy = block.replace(b"SUPER + Z", b"SUPER + ALT + W")
original = path.read_bytes()
installed = next((candidate for candidate in (block, legacy) if candidate in original), None)
outside = original.replace(installed, b"", 1) if installed else original
if any(marker in outside for marker in (b"-- BEGIN QuickSwitch", b"-- END QuickSwitch", b"quickswitch:toggle")):
    raise SystemExit("Found edited or duplicate QuickSwitch bindings. Review bindings.lua manually.")
if installed == (None if args.restore else block):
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
        if bind["modmask"] == 64 and (key == "Z" or code == 52):
            raise SystemExit("Super+Z is already assigned.")
        if bind["modmask"] == 64 and (key == "SPACE" or code == 65):
            if installed == legacy and bind.get("description") == "QuickSwitch" and not code:
                continue
            if bind.get("description") != "Omarchy menu" or code:
                raise SystemExit("Super+Space has a custom binding.")
    updated = original.replace(legacy, block, 1) if installed else original + block

if args.dry_run:
    action = "remove" if args.restore else "upgrade to" if installed else "append"
    print("Would", action, "this block in", path)
    print((installed if args.restore else block).decode(), end="")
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
