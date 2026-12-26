# Omarchy srijan.bar

A user-owned, customized clone of the Omarchy status bar
(`omarchy plugin clone omarchy.bar`).

It is the Quickshell implementation of the Omarchy status bar that Srijan
runs. The bar is mounted at startup and lives inside the long-running
`omarchy-shell` host.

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

Everything else follows the stock `omarchy.bar` behaviour (position,
transparency, drag-to-reorder widgets, popups, orientation support, custom
QML/command modules, etc. — see the stock bar README for details).

## Install

Requires [Omarchy](https://omarchy.org/).

```bash
omarchy plugin add https://github.com/<you>/srijan-bar.git --enable
```

Enable it as the active bar:

```bash
omarchy bar use srijan.bar
```

(or set `"id": "srijan.bar"` under the `bar` key in
`~/.config/omarchy/shell.json`).

> The tray used in the right pill (`srijan.tray`) is a separate widget plugin.
> Installed it with `omarchy plugin add <srijan-tray-repo-url> --enable` and
> `omarchy bar move srijan.tray --section right`.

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
git apply ~/.config/omarchy/plugins/srijan.bar/solfa-service-compat.patch
omarchy restart shell
```

Plugin code edits need `omarchy restart shell`; a plugin rescan does not
reload an already-loaded bar (stale QML cache).

## Files

- `manifest.json` — bar plugin manifest (`clonedFrom: omarchy.bar`).
- `Bar.qml` — the bar engine (right-pill compact/expand logic).
- `BarModel.js` — bar layout/config helpers.
- `widgets/` — first-party bar widgets with sibling manifests.
- `indicators/` — small state indicators loaded by `omarchy.indicators`.

## Layout

The bar layout lives under the `bar:` key of `~/.config/omarchy/shell.json`.
To pin a right module so it stays visible when the pill is compact, add
`"pinned": true` to its entry, for example:

```json
{
  "bar": {
    "id": "srijan.bar",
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
