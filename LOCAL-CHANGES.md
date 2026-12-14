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

## OSD 滚轮

- 右侧 OSD 的每一行（扬声器/麦克风/背光）整行都是滚轮热区：
  扬声器/麦克风按 `services.audioIncrement`、背光按 `services.brightnessIncrement`
  步进调节，并做 `0..maxVolume` / `0..1` 钳制。
- 子项（图标/名称 MouseArea、滑条 Slider）会消费滚轮，因此各自挂处理器，
  声音行共用 `scrollAdjust()`。
- 左侧 bar 的滚轮监听已移除（原按上下半屏调音量/背光，并含 workspace 滚动）；
  `bar.scrollActions` 配置项保留但不再生效。

## 音量与静音

- 调节音量**不会**解除静音：`setNodeVolume` 不再写 `muted = false`，
  静音设备调音量后仍保持 `[MUTED]`。
- 提示音只在目标真正可听时播放（未静音且音量 > 0）；`playFeedback` 统一做该检查。
- 虚拟 sink（`virtual_*`，如 All sinks）与其他设备行为一致：
  - 反馈由该虚拟 sink 自己播放（`pw-play --target virtual_combine_all_sinks`），
    因此会混到**所有输出设备**；
  - 调节音量或取消静音时，只要结果可听（未静音、音量 > 0）就发声；
  - 静音动作本身不发声；静音或音量 0 时跳过反馈。
- 应用流（`setStreamVolume`）保持原行为（调应用音量会取消该流的静音）。

## 主要功能补丁

- `modules/osd/Content.qml` – speaker/microphone device lists, per-device volume,
  category headers, selector styling, all sinks/sources listed
- `modules/launcher/services/Apps.qml` – inject `DISPLAY=:0` when launching apps
- `modules/bar/popouts/*` – clipboard popout, audio popout device volumes, etc.
- `components/controls/FilledSlider.qml` – custom horizontal slider
- `modules/lock/*` – static blurred screenshot as the lock background
- `plugin/src/Caelestia/Services/lyrics.cpp` – QQ/Kuwo lyric fallbacks
- OSD 选中指示：扬声器与麦克风选中时都从随机 M3 形状列表取形（未选中为圆点）
- misc. bar / dashboard / window-info tweaks

## 部署

```sh
rsync -a shell.qml modules components services utils assets LICENSE \
  "$HOME/.config/quickshell/caelestia/"
caelestia shell -r -d
```

正式部署走本地 pacman 包，见下节；上面的 rsync 只适合临时试改。

## 打包（本地 pacman 包）

本地包与 AUR 的 `caelestia-shell` / `caelestia-cli` **是两个不同项目**：

| 项 | 本地构建 | AUR |
|---|---|---|
| 包名 | `caelestia-shell-local` / `caelestia-cli-local` | `caelestia-shell` / `caelestia-cli` |
| 安装位置 | `/etc/xdg/quickshell/caelestia`、`/usr/bin/caelestia` | 相同 |
| `provides` | 无（不声明提供 AUR 名） | — |
| 依赖 | `caelestia-shell-local` → `caelestia-cli-local` | 互相依赖 |
| 防误装 | `conflicts=('caelestia-shell', …)` | — |

- 构建定义在本仓库内：`packaging/`（`PKGBUILD` + `build.sh` +
  `caelestia-shell-local.install` + 规范 `README.md`）；cli 同理在其仓库。
- 版本号**由 git 自动推导**：`pkgver = <上游 tag 去掉 v>+local.<tag 之后的提交数>`
  （至少 1），`pkgrel` 仅用于纯打包修订，禁止手改 `pkgver`。
- 源为本地仓库 `git+file://…（#branch=local）`，不联网。
- AUR 包已从系统移除；`IgnorePkg` 已清空，**不需要**靠忽略规则维持现状：
  yay 只按已安装包名匹配 AUR，`*-local` 在 AUR 不存在，因此永远不会被更新或覆盖。
- 更新流程：

  ```sh
  cd /var/www/caelestia-shell && git pull        # 或 rebase upstream/main
  cd packaging && ./build.sh -i                  # 构建并用 pacman 安装
  caelestia shell -r -d                          # 重启 shell
  ```

- 回滚：保留历史 `.pkg.tar.zst`，`sudo pacman -U <旧包>` 即可回退。
- 唯一能让 AUR 版本进入系统的路径是显式 `yay -S caelestia-shell`，
  此时 `conflicts` 会要求先移除本地包。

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
