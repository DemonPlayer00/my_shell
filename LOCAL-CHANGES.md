# Local changes

`local` 分支 = 上游 v2.6.0 (`e357dfb`) + 本地补丁。上游提交保持原样，本地改动
全部以 `local:` / `feat:` / `fix:` 提交叠加在上游之上，便于随时
`git rebase upstream/main`。

## 2026-12-13 重放到 v2.6.0

- 丢弃 6 个已过时或被后续提交抵消的提交：中文硬编码翻译、自建 i18n 覆盖模块、
  层模糊壁纸（其后自带 revert）、fcitx5 KimPanel 前端（其后自带移除）、
  语言切换补丁（被官方目录机制取代）。
- i18n 改为官方 gettext 目录形式：源码英文 + `trs/zh_CN.po` + 空 `en.po`。
- 锁屏静态快照移植到 v2.6.0 的 `SessionManager.lockRequested` 架构。
- 键盘布局提示忽略 fcitx5/wtype 的合成键盘设备。

## i18n（官方目录）

- QML 源码使用英文 msgid，调用 `Tr.tr` / `Tr.trCtx` / `Tr.trN`。
- `plugin/src/Caelestia/I18n/trs/zh_CN.po`：简体中文目录（838 条，739 条已译）。
- `plugin/src/Caelestia/I18n/trs/en.po`：空目录（英文即源语言），作用仅是让
  Nexus「语言和地区」菜单同时出现 English 选项。
- `scripts/trs.fish` 用 `msgfmt` 编译 `.mo`，经 CMake `RESOURCES` 内嵌进
  `libcaelestia-i18nplugin.so`；可选语言列表由可用 `.mo` 自动生成。
- C++ 侧提示语（配置保存、键盘布局等）与 QML 共用同一目录。
- 更新翻译：

  ```sh
  fish scripts/trs.fish raw
  msgmerge -U plugin/src/Caelestia/I18n/trs/zh_CN.po \
      plugin/src/Caelestia/I18n/trs/raw.pot
  msgfmt --check-format -o /tmp/zh_CN.mo plugin/src/Caelestia/I18n/trs/zh_CN.po
  ```

## 主要功能补丁

- `modules/osd/Content.qml` – speaker/microphone device lists, per-device volume,
  category headers, selector styling, all sinks/sources listed
- `modules/launcher/services/Apps.qml` – inject `DISPLAY=:0` when launching apps
- `modules/bar/popouts/*` – clipboard popout, audio popout device volumes, etc.
- `components/controls/FilledSlider.qml` – custom horizontal slider
- `modules/lock/*` – static blurred screenshot as the lock background
- `plugin/src/Caelestia/Services/lyrics.cpp` – QQ/Kuwo lyric fallbacks
- misc. bar / dashboard / window-info tweaks

## 部署

```sh
rsync -a shell.qml modules components services utils assets LICENSE \
  "$HOME/.config/quickshell/caelestia/"
caelestia shell -r -d
```

当前实际部署方式为本地 pacman 包（`~/build/caelestia-local/`），
`/etc/xdg/quickshell/caelestia` 由包安装。

## 复用修复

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
- `setNodeMuted` routes source feedback to `sink`.
- Added `audio.toggleSourceMute` IPC.
