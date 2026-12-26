# Floating Bar

A water-bubble / liquid-glass Omarchy top bar and matching dock: translucent rounded pills flush with the top edge, a specular rim, soft shadow and Hyprland frosted-glass blur (iPhone 17/18 style). Compact right pill expands on chevron click, with drag-to-reorder widgets, service-backed widget support, and hover-revealed indicators including a passwordless sudo shortcut.

![Floating Bar water-bubble top bar and matching glassy dock](preview.png)

Close-ups: [top bar](screenshots/top-bar.png) · [dock shelf](screenshots/dock.png).

Requires [Omarchy](https://omarchy.org/). No external packages beyond Omarchy itself.

## Install

```bash
omarchy plugin add https://github.com/Jenium-lab/omarchy-water-bubble-bar.git --enable
omarchy bar use io.github.jenium-lab.srijan-bar
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/liquid-bar.sh --fix
omarchy restart shell
```

`tools/liquid-bar.sh --fix` enables Omarchy's built-in `bar-glassy` Hyprland
layer rule so the translucent pills blur the wallpaper behind them; run
`--off` to disable it.

To give the dock the same water-bubble shelf (fully rounded, 58% glass fill,
specular rim and soft shadow), enable the glassy dock and apply the shelf patch:

```bash
omarchy-dock background glassy
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/dock-bubble.sh --fix
omarchy restart shell
```

`tools/dock-bubble.sh --off` reverses the dock patch.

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

**Compact right pill.** The right section of the bar is compact by default:
only the `pinned` right modules are shown (e.g. tray, network, audio, power),
and every non-pinned right module collapses to zero width.

A chevron on the inner edge of the right pill (`RightToggle`) expands /
collapses the pill:

- **collapsed (default):** only `pinned` right modules are visible
- **expanded:** all right modules are revealed

This is driven by:

- `rightPinnedIds` — the set of right layout entries whose `pinned` flag is
  true in `~/.config/omarchy/shell.json`.
- `syncRightPinned()` — refreshes that set from `bar.layout.right` in the
  live config.
- `rightCollapsed` on each module slot — collapses non-pinned right modules
  to zero width while the pill is compact.
- `RightToggle` — the on-bar chevron that toggles `rightPillExpanded`.

**Passwordless sudo indicator.** `omarchy.indicators` includes
`PasswordlessSudo` in its default entries. Hover the center bar to reveal the
dimmed `󰟵` icon alongside other inactive indicators; click it to launch
`omarchy-sudo-passwordless` in a floating terminal (duration choice and
confirmation), then click the urgent-red icon to disable. On stock Omarchy the
hover-reveal patch is applied by `tools/compat.sh --fix` (see below).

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

`tools/compat.sh` checks and re-applies the Solfa compatibility patch;
`tools/host-compat.sh` checks and (with `--fix` and sudo) applies the two
root-owned host patches that enable the passwordless-sudo hover reveal on
Omarchy 4.6.3:

```bash
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/compat.sh
~/.config/omarchy/plugins/io.github.jenium-lab.srijan-bar/tools/host-compat.sh --fix
omarchy restart shell
```

Plugin code edits need `omarchy restart shell`; a plugin rescan does not
reload an already-loaded bar (stale QML cache).

## Files

- `manifest.json` — bar plugin manifest (`clonedFrom: omarchy.bar`).
- `Bar.qml` — the bar engine (floating pill, right-pill compact/expand logic, local service facade).
- `BarModel.js` — bar layout/config helpers.
- `widgets/` — first-party bar widgets with sibling manifests.
- `indicators/` — small state indicators loaded by `omarchy.indicators`.
- `tools/compat.sh`, `solfa-service-compat.patch` — optional host compatibility patches.

## Layout

The bar layout lives under the `bar:` key of `~/.config/omarchy/shell.json`.
To pin a right module so it stays visible when the pill is compact, add
`"pinned": true` to its entry, for example:

```json
{
  "bar": {
    "id": "io.github.jenium-lab.srijan-bar",
    "layout": {
      "right": [
        { "id": "srijan.tray", "pinned": true },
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
