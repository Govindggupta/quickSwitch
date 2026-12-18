#!/bin/sh
set -eu
exec "$(dirname "$0")/setup-bindings.sh" --restore "$@"
