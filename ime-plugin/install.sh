#!/usr/bin/env bash
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
prefix="${HOME}/.config/quickshell/caelestia/qmlimports"

cmake -S "$here" -B "$here/build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$prefix"
cmake --build "$here/build"
cmake --install "$here/build"

echo "Installed Caelestia IME plugin under $prefix/Caelestia/Ime"
echo "The optional shell integration is in modules/ime and shell.qml."
