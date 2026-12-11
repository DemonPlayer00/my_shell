# Caelestia IME frontend

Optional fcitx5 KimPanel frontend for Caelestia.

- fcitx5 remains the input method engine.
- The C++ QML plugin implements the `org.kde.impanel2` panel side.
- `modules/ime` renders the candidate panel with Caelestia colors and motion.
- Both parts are additive and removable.

## Build and install

```sh
./install.sh
```

Restart the shell after installing:

```sh
caelestia shell -d
```

## Disable / remove

1. Remove `import "modules/ime"` and `Ime {}` from `shell.qml`.
2. Remove `modules/ime`.
3. Run `./uninstall.sh` to remove the compiled plugin.
4. Restart the shell.

If the panel is not available, fcitx5 falls back to classicui.

## Scope

This controls fcitx5's KimPanel UI. Applications which draw their own
client-side candidate window (observed in the sandboxed WeChat client) are not
affected until that application is forced onto a server-side IME path.
