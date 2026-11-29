# -*- mode: python ; coding: utf-8 -*-
# PyInstaller spec for Arcivo: console CLI + windowed dashboard sharing one runtime.
import re
import sys
from pathlib import Path

from PyInstaller.utils.hooks import collect_data_files, collect_submodules

ROOT = Path(SPECPATH).resolve().parents[1]  # noqa: F821
SRC = ROOT / "src"
BRAND = SRC / "arcivo" / "assets" / "brand"
VERSION = re.search(r'__version__ = "([^"]+)"', (SRC / "arcivo" / "__version__.py").read_text()).group(1)

datas = collect_data_files("arcivo", includes=["db/migrations/*.sql", "i18n/locales/*.json", "assets/**/*", "export/templates/*"])
datas += [(str(ROOT / "LICENSE"), "."), (str(ROOT / "THIRD_PARTY_NOTICES.md"), ".")]
hidden = collect_submodules("arcivo") + collect_submodules("telethon.tl") + collect_submodules("python_socks") + ["telethon.network.connection.tcpmtproxy"]
if sys.platform == "win32":
    hidden += ["keyring.backends.Windows", "win32ctypes.core"]

EXCLUDES = [
    "tkinter", "PIL", "numpy", "PySide6.QtWebEngineCore", "PySide6.QtWebEngineWidgets", "PySide6.QtWebEngineQuick", "PySide6.Qt3DCore",
    "PySide6.Qt3DRender", "PySide6.QtQuick", "PySide6.QtQuick3D", "PySide6.QtQml", "PySide6.QtMultimedia",
    "PySide6.QtMultimediaWidgets", "PySide6.QtBluetooth", "PySide6.QtNfc", "PySide6.QtPositioning", "PySide6.QtLocation",
    "PySide6.QtSensors", "PySide6.QtSerialPort", "PySide6.QtDesigner", "PySide6.QtPdf", "PySide6.QtPdfWidgets",
    "PySide6.QtDataVisualization", "PySide6.QtGraphs", "PySide6.QtSpatialAudio", "PySide6.QtTextToSpeech",
    "PySide6.QtRemoteObjects", "PySide6.QtScxml", "PySide6.QtHttpServer", "PySide6.QtWebSockets",
]

def analysis(script):
    return Analysis([str(Path(SPECPATH) / script)], pathex=[str(SRC)], datas=datas, hiddenimports=hidden,
                    excludes=EXCLUDES, noarchive=False, optimize=1)

gui_a = analysis("entry_gui.py")
cli_a = analysis("entry_console.py")
gui_pyz = PYZ(gui_a.pure)
cli_pyz = PYZ(cli_a.pure)
icon = str(BRAND / ("arcivo.ico" if sys.platform == "win32" else "arcivo-256.png"))
gui_version = str(Path(SPECPATH) / "version_info_gui.txt")
cli_version = str(Path(SPECPATH) / "version_info_console.txt")

gui_exe = EXE(gui_pyz, gui_a.scripts, [], exclude_binaries=True, name="ArcivoDashboard",
              console=False, icon=icon, version=gui_version if sys.platform == "win32" and Path(gui_version).exists() else None, upx=False)
cli_exe = EXE(cli_pyz, cli_a.scripts, [], exclude_binaries=True, name="Arcivo", console=True,
              icon=icon, version=cli_version if sys.platform == "win32" and Path(cli_version).exists() else None, upx=False)
coll = COLLECT(gui_exe, gui_a.binaries, gui_a.datas, cli_exe, cli_a.binaries, cli_a.datas,
               strip=False, upx=False, name="Arcivo")
