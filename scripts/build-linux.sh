#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
PYTHON="${PYTHON:-python3}"
VERSION="$(python3 -c 'import re; from pathlib import Path; print(re.search(r\x27__version__ = "([^"]+)"\x27, Path("src/arcivo/__version__.py").read_text()).group(1))')"
ARCH="$(uname -m)"
if [[ "$ARCH" != "x86_64" ]]; then
  echo "Currently supported build architecture: x86_64 (got $ARCH)" >&2
  exit 2
fi

echo "==> Checking Python"
"$PYTHON" -c 'import sys; assert sys.version_info >= (3, 14), "Arcivo requires Python 3.14+"'
echo "==> Preparing build environment"
VENV=".venv-build-linux"
if [[ -x "$VENV/bin/python" ]] && ! "$VENV/bin/python" -c 'import sys; raise SystemExit(sys.version_info < (3,14))'; then
  rm -rf "$VENV"
fi
[[ -x "$VENV/bin/python" ]] || "$PYTHON" -m venv "$VENV"
P="$VENV/bin/python"
"$P" -m pip install --upgrade pip wheel
"$P" -m pip install -r requirements.txt -r requirements-dev.txt
"$P" -m pip install -e . --no-deps

echo "==> Running test suite"
QT_QPA_PLATFORM=offscreen ARCIVO_NO_ANIMATIONS=1 "$P" -m pytest -q

echo "==> Building Linux application bundle"
rm -rf build/pyinstaller-linux dist/Arcivo
"$P" -m PyInstaller packaging/pyinstaller/arcivo.spec --noconfirm --clean --distpath dist --workpath build/pyinstaller-linux
APP="build/linux-package/Arcivo"
rm -rf build/linux-package
mkdir -p "$APP"
cp -a dist/Arcivo/. "$APP/"
install -Dm644 src/arcivo/assets/brand/arcivo-256.png "$APP/arcivo.png"
cat > "$APP/Arcivo.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Arcivo
GenericName=Telegram Saved Messages Archive
Comment=Search and manage your Telegram Saved Messages archive
Exec=ArcivoDashboard
Icon=arcivo
Terminal=false
Categories=Utility;Office;
StartupNotify=true
DESKTOP
cat > "$APP/README-LINUX.txt" <<'README'
Arcivo for Linux (x86_64)

Run the desktop application:
  ./ArcivoDashboard

Run the command-line interface:
  ./Arcivo --help

This is a portable application bundle. Extract it and run it from its directory.
For GNOME integration, copy Arcivo.desktop to ~/.local/share/applications and
arcivo.png to ~/.local/share/icons/hicolor/256x256/apps, then update the desktop
file's Exec and Icon entries to absolute paths if you move the bundle.

The host system must provide standard Qt/X11 or Wayland runtime libraries.
README
mkdir -p dist
tar -C build/linux-package -czf "dist/Arcivo-$VERSION-linux-$ARCH.tar.gz" Arcivo
(
  cd dist
  sha256sum "Arcivo-$VERSION-linux-$ARCH.tar.gz" > SHA256SUMS-linux.txt
)
echo "Built: dist/Arcivo-$VERSION-linux-$ARCH.tar.gz"
