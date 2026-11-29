#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
PYTHON="${PYTHON:-python3}"
VERSION="$(sed -n 's/^__version__ = "\([^"]*\)".*/\1/p' src/arcivo/__version__.py | head -n1)"
ARCH="$(uname -m)"
[[ -n "$VERSION" ]] || { echo "Could not read Arcivo version" >&2; exit 1; }
[[ "$ARCH" == "x86_64" ]] || { echo "Only x86_64 builds are currently supported (got $ARCH)" >&2; exit 2; }

echo "==> Checking Python"
"$PYTHON" -c 'import sys; assert sys.version_info >= (3, 14), "Arcivo requires Python 3.14+"'
echo "==> Preparing build environment"
VENV=".venv-build-linux"
if [[ -x "$VENV/bin/python" ]] && ! "$VENV/bin/python" -c 'import sys; raise SystemExit(sys.version_info < (3, 14))'; then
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
rm -rf build/pyinstaller-linux dist/Arcivo build/linux-package
"$P" -m PyInstaller packaging/pyinstaller/arcivo.spec --noconfirm --clean --distpath dist --workpath build/pyinstaller-linux
APP="build/linux-package/Arcivo"
mkdir -p "$APP"
cp -a dist/Arcivo/. "$APP/"
install -Dm644 src/arcivo/assets/brand/arcivo-256.png "$APP/arcivo.png"
cat > "$APP/install-user.sh" <<'INSTALL'
#!/usr/bin/env bash
set -Eeuo pipefail
APP_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
APP_HOME="$HOME/.local/opt/arcivo"
ICON_DIR="$DATA_HOME/icons/hicolor/256x256/apps"
DESKTOP_DIR="$DATA_HOME/applications"
mkdir -p "$HOME/.local/opt" "$ICON_DIR" "$DESKTOP_DIR"
rm -rf "$APP_HOME"
cp -a "$APP_DIR" "$APP_HOME"
install -m644 "$APP_HOME/arcivo.png" "$ICON_DIR/arcivo.png"
cat > "$DESKTOP_DIR/arcivo.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Arcivo
GenericName=Telegram Saved Messages Archive
Comment=Search and manage your Telegram Saved Messages archive
Exec="$APP_HOME/ArcivoDashboard"
Icon=arcivo
Terminal=false
Categories=Utility;Office;
StartupNotify=true
EOF
chmod 644 "$DESKTOP_DIR/arcivo.desktop"
echo "Arcivo installed for this user. Launch it from your desktop app menu."
INSTALL
chmod +x "$APP/install-user.sh"
cat > "$APP/README-LINUX.txt" <<'README'
Arcivo for Linux (x86_64)

Install for the current user and add Arcivo to the desktop application menu:
  ./install-user.sh

Or run directly from this folder:
  ./ArcivoDashboard
  ./Arcivo --help

The installer copies the application to ~/.local/opt/arcivo and adds a desktop
entry and icon under ~/.local/share. It does not require administrator access.

This portable bundle includes the Python and Qt application runtime. The host
system still needs compatible system libraries for graphics, fonts and desktop
integration. Telegram credentials use the system keyring when available; the app
may fall back to a private-permissions file store otherwise.
README
tar -C build/linux-package -czf "dist/Arcivo-$VERSION-linux-$ARCH.tar.gz" Arcivo
(
  cd dist
  sha256sum "Arcivo-$VERSION-linux-$ARCH.tar.gz" > SHA256SUMS-linux.txt
)
echo "Built: dist/Arcivo-$VERSION-linux-$ARCH.tar.gz"
