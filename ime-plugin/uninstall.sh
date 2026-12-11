#!/usr/bin/env bash
set -euo pipefail

prefix="${HOME}/.config/quickshell/caelestia/qmlimports"
rm -rf "$prefix/Caelestia/Ime"
echo "Removed $prefix/Caelestia/Ime"
echo "To disable the UI, remove the modules/ime import and Ime {} from shell.qml."
