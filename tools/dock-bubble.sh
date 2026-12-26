#!/bin/bash
# Match the Omarchy dock shelf to Floating Bar's water-bubble pills.
# Patches root-owned /usr/share/omarchy/shell/plugins/dock/DockWindow.qml.
#
#   tools/dock-bubble.sh           # report status
#   tools/dock-bubble.sh --fix     # apply patch (prompts for sudo)
#   tools/dock-bubble.sh --off     # remove patch
#
# Also enable the glassy dock and its Hyprland blur:
#   omarchy-dock background glassy

set -euo pipefail

BAR_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
TARGET="$OMARCHY_PATH/shell/plugins/dock/DockWindow.qml"
PATCH="$BAR_DIR/dock-bubble.patch"

MODE=status
[[ ${1:-} == --fix ]] && MODE=fix
[[ ${1:-} == --off ]] && MODE=off

applied() {
  grep -Fq 'Water-bubble top specular glint' "$TARGET"
}

case "$MODE" in
  status)
    if applied; then echo "ok   dock water-bubble shelf applied"; else echo "MISS dock water-bubble shelf not applied (run --fix)"; fi
    ;;
  fix)
    if applied; then
      echo "ok   dock water-bubble shelf already applied"
    else
      (cd / && sudo git apply --check "$PATCH") || {
        echo "DockWindow.qml changed upstream; review dock-bubble.patch" >&2
        exit 1
      }
      (cd / && sudo git apply "$PATCH")
      echo "ok   dock water-bubble shelf applied (omarchy restart shell)"
    fi
    ;;
  off)
    if applied; then
      (cd / && sudo git apply --reverse "$PATCH")
      echo "Removed dock water-bubble shelf (omarchy restart shell)"
    else
      echo "Dock water-bubble shelf was not applied"
    fi
    ;;
esac
