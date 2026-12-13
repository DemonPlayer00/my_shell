# Caelestia shell 本地打包规范

目标是自建、由 pacman 管理、且与 AUR 的 `caelestia-shell` 完全解耦。

## 目录结构

```
packaging/
├── PKGBUILD                       # 构建定义，版本号由 git 自动推导
├── caelestia-shell-local.install  # 安装后提示（重启 shell）
├── build.sh                       # makepkg 包装脚本
└── README.md                      # 本规范
```

## 命名

- 包名固定为 `caelestia-shell-local`。AUR 上的 `caelestia-shell` 是另一个项目，
  两者不共享包名、不共享版本号。
- **不写** `provides=('caelestia-shell')`；本地包之间的依赖直接写 `-local` 名。
- `conflicts` 列出 AUR 同名包（`caelestia-shell` / `caelestia-shell-git` /
  `caelestia-shell-debug`）。误装 AUR 版本时必须先移除本地包，属于显式选择。

## 版本

```
pkgver = <上游 tag 去掉 v>+local.<tag 之后的提交数>      # 至少 1
pkgrel = 1
```

- 例：`v2.6.0` 之后有 37 个提交 → `2.6.0+local.37-1`。
- `pkgrel` 只用于**纯打包修订**（改依赖、改安装脚本等）；源码变化不要动它，
  版本会随提交数自动增长。
- 禁止手工修改 `pkgver`。

## 源码

- `source=("caelestia-shell::git+file://<仓库根>#branch=local")`，本机路径、不联网。
- makepkg 会克隆到 `packaging/src/`（已 gitignore）。
- `-DGIT_REVISION` 取克隆后的 HEAD。

## 依赖

- 运行依赖与上游/AUR 的 PKGBUILD 保持同步；上游改依赖时同步更新。
- 本地包之间用 `-local` 名互指：`caelestia-shell-local` → `caelestia-cli-local`。

## 构建 / 安装 / 回滚

```sh
cd packaging
./build.sh                 # 只构建
./build.sh -i              # 构建并安装（makepkg -i → pacman -U）
sudo pacman -U caelestia-shell-local-*.pkg.tar.zst
```

- 安装/升级后重启正在运行的 shell：`caelestia shell -r -d`
- 回滚：历史包保留在 `packaging/` 或备份目录，`sudo pacman -U <旧包>`。

## 校验

```sh
pacman -Q caelestia-shell        # 应报「未找到」
pacman -Qm | grep caelestia      # 应只有 *-local 两个
yay -Qua                         # 不应出现 caelestia
pacman -Qo /etc/xdg/quickshell/caelestia/shell.qml   # 应属于 -local 包
```

## 禁止事项

- 不要使用 `IgnorePkg`（包名不同已经足够解耦）。
- 不要 `provides` AUR 包名。
- 不要把 `packaging/src/`、`packaging/pkg/`、`*.pkg.tar.zst` 提交进仓库。
