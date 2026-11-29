# Building Arcivo

## Windows

Requirements: Windows 10/11 x64, Python 3.14+, and Inno Setup 6 for the installer.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
```

This builds the PyInstaller application folder, portable ZIP, optional Inno Setup
installer and SHA256 checksums. See `packaging/windows` for installer resources.

## Linux (x86_64)

Requirements: Linux x86_64 and Python 3.14+. The build script runs the test suite
and then creates a portable PyInstaller bundle:

```bash
bash scripts/build-linux.sh
```

Output: `dist/Arcivo-<version>-linux-x86_64.tar.gz`.

Extract the archive, then install for the current user and add Arcivo to the GNOME
application menu:

```bash
tar -xzf Arcivo-*-linux-x86_64.tar.gz
cd Arcivo
./install-user.sh
```

This installs under `~/.local/opt/arcivo`, with a desktop entry and icon under
`~/.local/share`. No administrator privileges are required. You can also launch
`./ArcivoDashboard` and use `./Arcivo --help` directly from the extracted folder.

The Linux artifact is currently a portable x86_64 TAR.GZ, not an AppImage or native
RPM/DEB package. PyInstaller builds must run on Linux; it does not cross-compile
between operating systems. Native Fedora RPM and Debian packages can be added later.

## CI and releases

CI tests on Windows and Ubuntu. Non-PR builds produce Windows portable ZIP and
Linux x86_64 TAR.GZ artifacts. Tagged releases build both platforms and attach
the resulting files to a single GitHub release.
