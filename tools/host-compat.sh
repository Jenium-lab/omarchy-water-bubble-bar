#!/bin/bash
# Apply the two host-side patches needed for srijan.bar's hover-revealed
# passwordless-sudo indicator on stock Omarchy 4.6.3. Requires sudo.
#
#   tools/host-compat.sh           # report status
#   tools/host-compat.sh --fix     # apply patches (prompts for sudo)
#
# The bar itself is unprivileged; these two files live in /usr/share/omarchy
# and are owned by root. Check before and after Omarchy updates.

set -euo pipefail

BAR_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
INDICATORS_QML="$OMARCHY_PATH/shell/plugins/bar/widgets/Indicators.qml"
SUDO_QML="$OMARCHY_PATH/shell/plugins/bar/indicators/PasswordlessSudo.qml"

FIX=0
[[ ${1:-} == --fix ]] && FIX=1

# The exact lines that make inactive indicators follow the bar's pointer poller
# (HoverHandler does not fire on the Wayland layer surface).
OLD_REVEAL='readonly property bool revealInactiveIndicators: alwaysShowIndicators || inTraySection || hoverRevealHeld'
NEW_REVEAL="$OLD_REVEAL"' || (bar && bar.centerSectionRevealHeld === true && bar.centerHoverRevealSuppressed !== true)'

check() {
  local file=$1 pattern=$2 label=$3
  if grep -Fq -- "$pattern" "$file"; then
    echo "ok   $label"
    return 0
  else
    echo "MISS $label ($file)"
    return 1
  fi
}

apply_patch() {
  local file=$1 old=$2 new=$3 label=$4
  if check "$file" "$new" "$label"; then
    return 0
  fi
  if (( ! FIX )); then
    echo "     run with --fix to apply"
    return 1
  fi
  sudo python3 - "$file" "$old" "$new" <<'PY'
import sys
path, old, new = sys.argv[1:4]
text = open(path).read()
if new in text:
    sys.exit(0)
assert text.count(old) == 1, f"expected one match in {path}, got {text.count(old)}"
open(path, "w").write(text.replace(old, new))
PY
  check "$file" "$new" "$label"
}

status=0
apply_patch "$INDICATORS_QML" "$OLD_REVEAL" "$NEW_REVEAL" "indicator hover reveal" || status=1

if check "$SUDO_QML" 'revealWhenInactive: true' "passwordless sudo hover reveal"; then
  :
elif (( FIX )); then
  sudo cp -- "$BAR_DIR/indicators/PasswordlessSudo.qml" "$SUDO_QML"
  check "$SUDO_QML" 'revealWhenInactive: true' "passwordless sudo hover reveal" || status=1
else
  status=1
fi

if (( FIX && status == 0 )); then
  echo "Restart the shell: omarchy restart shell"
fi
exit "$status"
