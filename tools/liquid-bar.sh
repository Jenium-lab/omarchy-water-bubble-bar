#!/bin/bash
# Enable Hyprland's frosted-glass blur behind Floating Bar's water-bubble pills.
# Uses Omarchy's built-in bar-glassy toggle; no root-owned edits needed.
#
#   tools/liquid-bar.sh         # report status
#   tools/liquid-bar.sh --fix   # enable blur
#   tools/liquid-bar.sh --off   # disable blur

set -euo pipefail

OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
SOURCE="$OMARCHY_PATH/default/hypr/toggles/bar-glassy.lua"
FLAG="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/toggles/hypr/bar-glassy.lua"

MODE=status
[[ ${1:-} == --fix ]] && MODE=fix
[[ ${1:-} == --off ]] && MODE=off

case "$MODE" in
  status)
    if [[ -f $FLAG ]]; then echo "ok   bar liquid-glass blur enabled"; else echo "MISS bar liquid-glass blur disabled (run --fix)"; fi
    ;;
  fix)
    mkdir -p "$(dirname "$FLAG")"
    cp "$SOURCE" "$FLAG"
    OMARCHY_RELOAD_SKIP_REPLACED=1 omarchy-restart-hyprctl
    echo "Enabled. Restart the shell: omarchy restart shell"
    ;;
  off)
    rm -f "$FLAG"
    OMARCHY_RELOAD_SKIP_REPLACED=1 omarchy-restart-hyprctl
    echo "Disabled."
    ;;
esac
