# Floating Bar

A water-bubble / liquid-glass Omarchy top bar and matching dock: translucent rounded pills flush with the top edge, a specular rim, soft shadow and Hyprland frosted-glass blur (iPhone 17/18 style). Compact right pill expands on chevron click, with drag-to-reorder widgets, service-backed widget support, and hover-revealed indicators including a passwordless sudo shortcut.

![Floating Bar water-bubble top bar and matching glassy dock](preview.png)

Close-ups: [top bar](screenshots/top-bar.png) · [dock shelf](screenshots/dock.png).

Requires [Omarchy](https://omarchy.org/). No external packages beyond Omarchy itself.

## Install

```bash
omarchy plugin add https://github.com/Jenium-lab/omarchy-water-bubble-bar.git --enable
omarchy bar use io.github.jenium-lab.srijan-bar
omarchy plugin enable io.github.jenium-lab.srijan-bar
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/liquid-bar.sh --fix
omarchy restart shell
```

`tools/liquid-bar.sh --fix` enables Omarchy's built-in `bar-glassy` Hyprland
layer rule so the translucent pills blur the wallpaper behind them; run
`--off` to disable it. For a matching glassy dock shelf, run
`omarchy-dock background glassy` (Omarchy's built-in toggle; no root edits).

The plugin also ships a `bar-widget` entry point (`io.github.jenium-lab.srijan-bar`)
with its own bundled indicators; replace the stock `omarchy.indicators` layout
entry with `io.github.jenium-lab.srijan-bar` to use it. No system files are
modified.

Or set `"id": "io.github.jenium-lab.srijan-bar"` under the `bar` key in
`~/.config/omarchy/shell.json`.

## Remove

```bash
omarchy bar use omarchy.bar
omarchy plugin disable io.github.jenium-lab.srijan-bar
omarchy plugin remove io.github.jenium-lab.srijan-bar --yes
omarchy restart shell
```

## What's customized vs. stock `omarchy.bar`

**Stock Omarchy center pill.** `centerBegin`, `center` and `centerEnd` are
merged into one centered group, so a fresh install shows the built-in clock
with the stock indicators, elsewhen, weather and system-update widgets
extending from it. No third-party widgets are required.

**Compact left and right pills.** Both side sections are compact by default:
only pinned modules show, and non-pinned modules collapse to zero width.
A chevron on a pill's inner edge (`LeftToggle` / `RightToggle`) expands it
to reveal everything in that section:

- **collapsed (default):** only pinned modules are visible
- **expanded:** all modules in the section are revealed

On a fresh install with no boolean `pinned` flags, the built-in defaults are
pinned automatically:

- left: `omarchy.menu`, `omarchy.workspaces`
- right: `omarchy.tray`, `omarchy.audio`, `omarchy.network`, `omarchy.power`

Explicit `"pinned": true` / `"pinned": false` flags in `~/.config/omarchy/shell.json`
always override those defaults. Third-party widgets are never auto-pinned.
If a section has no stock default and no explicit flag, all its modules stay
visible until pinned flags are added.

This is driven by `leftPinnedIds` / `rightPinnedIds`, synced by
`syncPinnedIds()`, `pillCollapsed` on each module slot, and the on-bar
`LeftToggle` / `RightToggle` chevrons.

**Passwordless sudo indicator.** The bundled `io.github.jenium-lab.srijan-bar`
indicators widget includes `PasswordlessSudo` in its default entries. Hover the
center bar to reveal the dimmed `󰟵` icon alongside other inactive indicators;
click it to launch `omarchy-sudo-passwordless` in a floating terminal (duration
choice and confirmation), then click the urgent-red icon to disable. No host QML
patches or privileged writes are required.

Everything else follows the stock `omarchy.bar` behaviour (position,
transparency, drag-to-reorder widgets, popups, orientation support, custom
QML/command modules, etc.).

## Service-backed widgets

A replacement bar gets a scoped shell API (`PluginShellApi`) that cannot see
another plugin's service; only the built-in bar gets service-capable widget
facades. `summon`/`hide`/`toggle` and `updateEntryInline` are allowed (this
manifest is a `bar`), but `serviceFor()` is not, so a widget asking for its
own plugin's service would get `null`, render dimmed and stop responding to
clicks.

`Bar.qml` closes that gap from the bar side, so **widget plugins need no
patches**:

- `shellFacade()` wraps the host's scoped API and answers `serviceFor()` from
  the bar-local services first, delegating every other member unchanged.
  Widgets keep using the documented `bar.shell.serviceFor(id)`.
- `ensureLocalService()` loads that service from the plugin directory, lazily,
  the first time a widget asks. Explicit paths live in `localServiceEntries`;
  `localServiceConventions` covers the usual layouts (`Service.qml`,
  `integration/Service.qml`, ...) so new service-backed widgets work without
  editing this file.
- `serviceForWidget()` stays available for widgets that check it first.

Currently wired: `io.github.sirallap.solfa` and `naolselemon.daymark`.

The only remaining plugin-side edit is inside Solfa: with a replacement bar the
shell also keeps its own unwired Solfa service, so `Service.qml` suppresses its
duplicate toasts, keybindings and IPC in that copy. It lives in
`solfa-service-compat.patch`; re-apply it after updating Solfa:

```bash
cd ~/.config/omarchy/plugins/io.github.sirallap.solfa
git apply ~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/solfa-service-compat.patch
omarchy restart shell
```

`tools/compat.sh` checks and re-applies the optional Solfa compatibility patch
(when Solfa is installed):

```bash
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/compat.sh
omarchy restart shell
```

Plugin code edits need `omarchy restart shell`; a plugin rescan does not
reload an already-loaded bar (stale QML cache).

## Files

- `manifest.json` — bar plugin manifest (`clonedFrom: omarchy.bar`).
- `Bar.qml` — the bar engine (floating pill, right-pill compact/expand logic, local service facade).
- `BarModel.js` — bar layout/config helpers.
- `widgets/Indicators.qml` — bundled indicators bar-widget (`io.github.jenium-lab.srijan-bar`).
- `indicators/` — small state indicators loaded by that widget.
- `tools/liquid-bar.sh` — enables/disables Omarchy's built-in `bar-glassy` blur toggle.
- `tools/compat.sh`, `solfa-service-compat.patch` — optional Solfa compatibility check/patch.

## Layout

The bar layout lives under the `bar:` key of `~/.config/omarchy/shell.json`.
To pin a left or right module so it stays visible when its pill is compact,
add `"pinned": true` to its entry, for example:

```json
{
  "bar": {
    "id": "io.github.jenium-lab.srijan-bar",
    "layout": {
      "left": [
        { "id": "omarchy.menu", "pinned": true },
        { "id": "omarchy.workspaces", "pinned": true }
      ],
      "right": [
        { "id": "omarchy.tray", "pinned": true },
        { "id": "omarchy.network", "pinned": true },
        { "id": "omarchy.audio", "pinned": true },
        { "id": "omarchy.power", "pinned": true }
      ]
    }
  }
}
```

## License

MIT © 2026 Srijan. See [LICENSE](LICENSE).
