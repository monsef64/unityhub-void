# Unity Hub for Void Linux

Build a native **XBPS package** for Unity Hub from Unity's current x86_64 AppImage. The AppImage is downloaded from Unity's official CDN, extracted without requiring a FUSE mount, and installed under `/opt/unityhub` with a system launcher and desktop entry.

> Unity Hub is proprietary software. This repository only packages the official Unity-distributed AppImage; it does not redistribute Unity Hub itself.

## Install on Void Linux

Download [`unityhub-latest-1.0.0_5.x86_64.xbps`](https://github.com/monsef64/unityhub-void/releases/download/v1.0.0/unityhub-latest-1.0.0_5.x86_64.xbps) from the latest release. On x86_64 Void Linux, sync the official repositories, then create a local XBPS repository index and install the package:

```sh
sudo xbps-install -S
mkdir -p "$HOME/unityhub-repo"
cd "$HOME/unityhub-repo"
curl -fLO https://github.com/monsef64/unityhub-void/releases/download/v1.0.0/unityhub-latest-1.0.0_5.x86_64.xbps
xbps-rindex --force --add "$PWD/unityhub-latest-1.0.0_5.x86_64.xbps"
sudo xbps-install --repository="$PWD" unityhub-latest
```

To refresh a previous local installation, download the newest release package into the same repository, run `xbps-rindex --force --add "$PWD/unityhub-latest-1.0.0_5.x86_64.xbps"` again, then install/update with the command above. Sign out and back in after installing portal components if your desktop session does not activate them automatically.

## Build locally

On x86_64 Void Linux, install `curl`, `file`, and `xbps`, then set `VERSION` to the Unity Hub version represented by the AppImage:

```sh
VERSION=3.12.1 ./build-xbps.sh
```

Optional settings: `REVISION` (default `1`), `ARCH` (default current architecture; only x86_64 is supported), `APPIMAGE_URL` (defaults to Unity's production URL), and `OUTDIR` (default `./dist`). The package is written to `dist/unityhub-VERSION_REVISION.x86_64.xbps`.

## GitHub Actions

The workflow builds Unity's current production AppImage on pushes to `main`, tags, or manual dispatch. It publishes the `.xbps` package as a workflow artifact and updates the `v1.0.0` GitHub release asset for the rolling `unityhub-latest` package.

## Notes

- The package includes the AppImage's bundled application files and uses XBPS-managed host libraries for Linux desktop integration.
- It depends on `xdg-desktop-portal` and the GTK portal backend for Unity Hub's native file picker.
- The launcher sets the X11 GDK backend for compatibility.
- User configuration is kept in the user's home directory when the package is removed.
- The official AppImage is x86_64; other architectures are not supported.
