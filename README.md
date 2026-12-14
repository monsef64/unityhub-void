# Unity Hub for Void Linux

Build a native **XBPS package** for Unity Hub from Unity's current x86_64 AppImage. The AppImage is downloaded from Unity's official CDN, extracted without requiring a FUSE mount, and installed under `/opt/unityhub` with a system launcher and desktop entry.

> Unity Hub is proprietary software. This repository only packages the official Unity-distributed AppImage; it does not redistribute Unity Hub itself.

## Build locally

On x86_64 Void Linux, install the packaging tools and run:

```sh
sudo xbps-install -S curl file
# xbps-create is provided by xbps
VERSION=3.12.1 ./build-xbps.sh
```

Set `VERSION` to the Unity Hub version represented by the downloaded AppImage. The build intentionally requires this value rather than guessing from unstable AppImage internals. Optional settings:

- `REVISION` — XBPS package revision (default: `1`)
- `ARCH` — XBPS architecture (default: current machine; only x86_64 is supported)
- `APPIMAGE_URL` — source AppImage URL (defaults to Unity's production URL)
- `OUTDIR` — output directory (default: `./dist`)

The resulting package is written to `dist/unityhub-VERSION_REVISION.x86_64.xbps`. GitHub Actions packages Unity's current production AppImage as `unityhub-latest` (XBPS package version `1.0.0`, artifact file `unityhub-latest-1.0.0_1.x86_64.xbps`). Install it with:

```sh
sudo xbps-install --repository=./dist unityhub-latest
```

## GitHub Actions

Run **Actions → Build XBPS package → Run workflow** and provide the Unity Hub version. The workflow also builds when a `v*` tag is pushed, using the tag as the package version. The generated `.xbps` is published as the `unityhub-xbps` workflow artifact.

## Notes

- The package includes the AppImage's bundled application files and relies on XBPS-managed host libraries for Linux desktop integration.
- User configuration is kept in the user's home directory when the package is removed.
- The official AppImage is x86_64; other architectures are not supported.
