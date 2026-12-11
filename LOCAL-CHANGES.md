# Local changes

This branch (`local`) is based on the Caelestia shell revision shipped by the
installed `caelestia-shell` package (2.5.0 / d999d48) with local customisations
mirrored from `~/.config/quickshell/caelestia`.

Main customisations:
- `modules/osd/Content.qml` – speaker/microphone device lists, per-device volume,
  category headers, selector styling, all sinks/sources listed
- `modules/launcher/services/Apps.qml` – inject `DISPLAY=:0` when launching apps
- `modules/bar/popouts/*` – clipboard popout, audio popout device volumes, etc.
- `components/controls/FilledSlider.qml` – custom horizontal slider
- misc. bar / dashboard / window-info tweaks

Update flow: `git fetch origin`, then `git diff --stat local..origin/main`
and `git merge origin/main` on this branch to see/resolve conflicts.

## Deploy

```sh
rsync -a shell.qml modules components services utils assets LICENSE \
  "$HOME/.config/quickshell/caelestia/"
caelestia shell -r -d
```

## i18n (zh/en)

- `qmlimports/Caelestia/I18n/` shadows the compiled `Caelestia.I18n` module via
  `QML_IMPORT_PATH` (set in `~/.config/hypr/hyprland/env.lua`).
- Source QML strings stay Chinese; `translations.js` maps them to English (~680 entries).
- `Tr.language` is wired to `GlobalConfig.general.language`, so the Nexus
  “Region & Language” page (Auto / English / 中文) controls the UI language.
- Limitation: external PipeWire device descriptions and untranslated marked
  strings remain as provided.

## Reuse fixes

- OSD sink/source rows share an inline `DeviceRow` component and slider size properties.
- `Audio.qml` uses a single `setNodeVolume()` helper for sink/source/per-device volume.
- Launcher reuses `entry.execute()` when `DISPLAY` is present; only the bare-env
  fallback constructs `execDetached()` itself.

## OSD mute + alignment

- Device rows and the brightness icon now share `root.indicatorSize`, so the M3
  selector dot and the backlight moon icon are centered on the same axis.
- `FilledSlider` exposes `middleClicked()` and `knobClicked()`.
- Middle-click on a device indicator/name/slider toggles that node's mute;
  pressing the slider knob (click without dragging) also toggles mute.
- `Audio.toggleNodeMuted(node)` / `Audio.setNodeMuted(node, muted)` added.

## Mute feedback

- Muted device rows are drawn at 50% opacity (`DeviceRow.opacity`).
- Output devices play the existing volume-wave feedback on mute toggles;
  microphone mute toggles are silent.
- Added `audio.toggleMute`/`audio.toggleSourceMute` IPC functions.

## Input-device feedback

- Microphone (PwNode source) volume changes and mute toggles now play the feedback
  sound through the default output sink instead of the input node.
- `setNodeMuted` routes
  source feedback to `sink`.
- Added `audio.toggleSourceMute` IPC.
