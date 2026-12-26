#!/bin/bash
# Check that the plugins on this machine still fit the io.github.jenium-lab.srijan-bar setup.
#
# Run after `omarchy update`, `omarchy plugin update`, or whenever a widget
# stops responding:
#
#   ~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/compat.sh          # report
#   ~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/compat.sh --fix    # re-apply patches
#
# Exit status is 0 when everything is wired, 1 when something needs attention.

set -uo pipefail

PLUGINS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins"
BAR_DIR="$PLUGINS_DIR/io.github.jenium-lab.srijan-bar"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/shell.json"
FIX=0
PROBLEMS=0

[[ ${1:-} == "--fix" ]] && FIX=1

say() { printf '%s\n' "$*"; }
problem() { say "  ✗ $*"; PROBLEMS=$((PROBLEMS + 1)); }
ok() { say "  ✓ $*"; }

command -v python3 >/dev/null 2>&1 || { say "python3 is required"; exit 1; }

# ---------------------------------------------------------------- the bar

active_bar="$(python3 - "$CONFIG" <<'PY' 2>/dev/null
import json,sys
try:
    print(((json.load(open(sys.argv[1])).get("bar")) or {}).get("id", ""))
except Exception:
    print("")
PY
)"

say "Bar"
if [[ $active_bar == "io.github.jenium-lab.srijan-bar" ]]; then
  ok "active bar is io.github.jenium-lab.srijan-bar"
else
  problem "active bar is '${active_bar:-unknown}', expected io.github.jenium-lab.srijan-bar (omarchy bar use io.github.jenium-lab.srijan-bar)"
fi

if grep -q '^ *function shellFacade' "$BAR_DIR/Bar.qml" 2>/dev/null; then
  ok "shell facade present (service lookups work for widgets)"
else
  problem "Bar.qml has no shellFacade(); service-backed widgets will be dimmed and unclickable"
fi

if grep -q '^ *function ensureLocalService' "$BAR_DIR/Bar.qml" 2>/dev/null; then
  ok "lazy local-service loader present"
else
  problem "Bar.qml has no ensureLocalService(); service-backed widgets cannot resolve a service"
fi

# ------------------------------------------------------- plugin integrity

say "Plugins"
if [[ -d $PLUGINS_DIR ]]; then
  while IFS= read -r dir; do
    id="$(basename "$dir")"
    [[ -d $dir/.git || -f $dir/manifest.json ]] || continue
    if out="$(omarchy plugin validate "$dir" 2>&1)"; then
      ok "$id validates"
    else
      problem "$id fails validation: ${out//$'\n'/ }"
    fi
  done < <(find "$PLUGINS_DIR" -mindepth 1 -maxdepth 1 -type d | sort)
else
  problem "$PLUGINS_DIR is missing"
fi

# ------------------------------------------- bar layout vs installed plugins

say "Bar layout"
layout_report="$(python3 - "$CONFIG" "$PLUGINS_DIR" <<'PY' 2>/dev/null
import json, os, sys
config, plugins = sys.argv[1], sys.argv[2]
try:
    cfg = json.load(open(config))
except Exception:
    sys.exit(0)
layout = ((cfg.get("bar") or {}).get("layout")) or {}
for section in ("left", "center", "right"):
    for entry in layout.get(section) or []:
        if not isinstance(entry, dict):
            continue
        pid = entry.get("id")
        if not pid:
            continue
        path = os.path.join(plugins, pid)
        installed = os.path.isdir(path) and os.path.isfile(os.path.join(path, "manifest.json"))
        print(f"{section}\t{pid}\t{'installed' if installed else 'missing'}")
PY
)"

if [[ -z $layout_report ]]; then
  problem "could not read bar layout from $CONFIG"
else
  while IFS=$'\t' read -r section pid state; do
    if [[ $state == installed ]]; then
      ok "$section/$pid installed"
    elif [[ $pid == omarchy.* && $section != "" ]]; then
      # First-party ids live in $OMARCHY_PATH/shell/plugins, not the user dir.
      ok "$section/$pid is first-party"
    else
      problem "$section/$pid is in the bar but not installed (plugin removed/renamed?)"
    fi
  done <<< "$layout_report"
fi

# ------------------------------------------------ service-backed widgets

say "Service-backed widgets"
service_report="$(python3 - "$PLUGINS_DIR" "$BAR_DIR/Bar.qml" <<'PY' 2>/dev/null
import json, os, re, sys
plugins, bar = sys.argv[1], sys.argv[2]
conventions = ["Service.qml", "integration/Service.qml", "service/Service.qml", "services/Service.qml"]
configured = {}
try:
    text = open(bar).read()
    block = re.search(r"localServiceEntries\s*:\s*\(\{(.*?)\}\)", text, re.S)
    if block:
        for pid, path in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', block.group(1)):
            configured[pid] = path
except Exception:
    pass

for pid in sorted(os.listdir(plugins)):
    manifest = os.path.join(plugins, pid, "manifest.json")
    if not os.path.isfile(manifest):
        continue
    try:
        m = json.load(open(manifest))
    except Exception:
        continue
    kinds = m.get("kinds") or []
    if "bar-widget" not in kinds:
        continue

    # A widget only needs a bar-local service when it looks its own service up
    # through bar.shell.serviceFor()/serviceForWidget(). Widgets that summon a
    # host panel (or keep their UI inline) run on the shell's service and need
    # nothing from the bar.
    widget = (m.get("entryPoints") or {}).get("barWidget", "")
    widget_path = os.path.join(plugins, pid, widget)
    try:
        source = open(widget_path).read()
    except Exception:
        source = ""
    if not re.search(r"serviceFor\s*\(", source):
        continue

    candidates = [configured[pid]] if pid in configured else []
    candidates += [c for c in conventions if c not in candidates]
    found = next((c for c in candidates if os.path.isfile(os.path.join(plugins, pid, c))), "")
    print(f"{pid}\t{found or 'none'}")
PY
)"

if [[ -z $service_report ]]; then
  ok "no widget looks up a bar-local service"
else
  while IFS=$'\t' read -r pid file; do
    if [[ $file == none ]]; then
      problem "$pid calls serviceFor() but ships no service file the bar can load"
    else
      ok "$pid resolves via $file"
    fi
  done <<< "$service_report"
fi

# --------------------------------------------------- patched plugins

say "Patched plugins"
solfa_patch="$BAR_DIR/solfa-service-compat.patch"
if [[ -d $PLUGINS_DIR/io.github.sirallap.solfa && -f $solfa_patch ]]; then
  if git -C "$PLUGINS_DIR/io.github.sirallap.solfa" apply --check --reverse "$solfa_patch" >/dev/null 2>&1; then
    ok "Solfa duplicate-service patch is applied"
  elif git -C "$PLUGINS_DIR/io.github.sirallap.solfa" apply --check "$solfa_patch" >/dev/null 2>&1; then
    if (( FIX )); then
      if git -C "$PLUGINS_DIR/io.github.sirallap.solfa" apply "$solfa_patch"; then
        ok "Solfa patch re-applied (restart the shell to activate)"
      else
        problem "could not re-apply the Solfa patch"
      fi
    else
      problem "Solfa patch is missing (run with --fix, then omarchy restart shell)"
    fi
  else
    problem "Solfa patch neither applies nor reverses; the plugin changed upstream — review solfa-service-compat.patch"
  fi
else
  ok "Solfa not installed"
fi

# ---------------------------------------------------------------- summary

say ""
if (( PROBLEMS )); then
  say "$PROBLEMS problem(s) found"
  exit 1
fi
say "Everything is wired"
