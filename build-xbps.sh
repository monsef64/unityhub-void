#!/usr/bin/env bash
# Build a native XBPS package from Unity Hub's official AppImage.
set -euo pipefail

VERSION="${VERSION:-}"
REVISION="${REVISION:-1}"
ARCH="${ARCH:-$(uname -m)}"
APPIMAGE_URL="${APPIMAGE_URL:-https://public-cdn.cloud.unity3d.com/hub/prod/UnityHub-x86_64.AppImage}"
PKGNAME="${PKGNAME:-unityhub}"
WORKDIR="${WORKDIR:-$(mktemp -d)}"
OUTDIR="${OUTDIR:-$PWD/dist}"
KEEP_WORKDIR="${KEEP_WORKDIR:-0}"

cleanup() {
  if [[ "$KEEP_WORKDIR" != 1 ]]; then rm -rf "$WORKDIR"; fi
}
trap cleanup EXIT

for command in curl file xbps-create; do
  command -v "$command" >/dev/null || { echo "Missing required command: $command" >&2; exit 1; }
done
case "$ARCH" in
  x86_64|x86_64-musl) ;;
  *) echo "The official Unity Hub AppImage is x86_64; unsupported XBPS architecture: $ARCH" >&2; exit 1 ;;
esac
mkdir -p "$WORKDIR" "$OUTDIR"
APPIMAGE="$WORKDIR/UnityHub.AppImage"
curl --fail --location --retry 3 --output "$APPIMAGE" "$APPIMAGE_URL"
chmod +x "$APPIMAGE"

# --appimage-extract uses the embedded runtime and needs no FUSE mount.
(cd "$WORKDIR" && "$APPIMAGE" --appimage-extract >/dev/null)
ROOT="$WORKDIR/squashfs-root"
[[ -x "$ROOT/AppRun" ]] || { echo "AppImage extraction did not contain executable AppRun" >&2; exit 1; }
if [[ -z "$VERSION" ]]; then
  VERSION=$(find "$ROOT" -maxdepth 3 -type f \( -name 'app-update.yml' -o -name 'package.json' \) -print -quit | xargs -r grep -hE '"version"[[:space:]]*:' 2>/dev/null | head -n1 | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')
fi
if [[ -z "$VERSION" || ( "$VERSION" != latest && "$VERSION" == *[!0-9.]* ) ]]; then
  echo "Could not determine a valid version from the AppImage. Set VERSION explicitly (for example VERSION=3.12.1)." >&2
  exit 1
fi

PKG="$WORKDIR/pkg"
install -d "$PKG/opt/unityhub" "$PKG/usr/bin" "$PKG/usr/share/applications" "$PKG/usr/share/icons/hicolor/256x256/apps"
cp -a "$ROOT"/. "$PKG/opt/unityhub/"
cat > "$PKG/usr/bin/unityhub" <<'LAUNCHER'
#!/bin/sh
exec env GDK_BACKEND=x11 /opt/unityhub/AppRun "$@"
LAUNCHER
chmod 755 "$PKG/usr/bin/unityhub"

# Publish a desktop entry pointing at the stable system launcher, not AppImage internals.
DESKTOP=$(find "$ROOT" -type f -name '*.desktop' -print -quit || true)
if [[ -n "$DESKTOP" ]]; then
  sed -E 's|^Exec=.*|Exec=env GDK_BACKEND=x11 unityhub -gtk-version=3 %U|; s|^TryExec=.*|TryExec=unityhub|; s|^Icon=.*|Icon=unityhub|' "$DESKTOP" > "$PKG/usr/share/applications/unityhub.desktop"
else
  cat > "$PKG/usr/share/applications/unityhub.desktop" <<'DESKTOP'
[Desktop Entry]
Name=Unity Hub
Comment=Manage Unity installations and projects
Exec=env GDK_BACKEND=x11 unityhub %U
TryExec=unityhub
Icon=unityhub
Terminal=false
Type=Application
Categories=Development;IDE;
DESKTOP
fi
ICON=$(find "$ROOT" -type f \( -iname '*unity*hub*.png' -o -iname 'icon.png' \) -print -quit || true)
[[ -z "$ICON" ]] || install -m 644 "$ICON" "$PKG/usr/share/icons/hicolor/256x256/apps/unityhub.png"

cat > "$PKG/INSTALL" <<'INSTALL'
if [ "$ACTION" = "post" ]; then
  xbps-query -p pkgver unityhub >/dev/null 2>&1 || true
fi
INSTALL
cat > "$PKG/REMOVE" <<'REMOVE'
# User data under ~/.config/UnityHub is intentionally retained.
REMOVE

# Runtime libraries are bundled by the AppImage; these host libraries provide its Linux desktop integration.
DEPS=""
for dep in glibc libstdc++ libgcc libX11 libXext libXrender libxcb libxkbcommon libxkbcommon-x11 xdg-desktop-portal xdg-desktop-portal-gtk; do
  dep_pkgver=$(xbps-query -R -p pkgver "$dep" 2>/dev/null | head -n1 || true)
  if [[ -n "$dep_pkgver" ]]; then
    dep_version="${dep_pkgver#"$dep"-}"
    DEPS="${DEPS:+$DEPS }$dep>=$dep_version"
  fi
done
mkdir -p "$OUTDIR"
xbps-create -A "$ARCH" \
  -n "$PKGNAME-${VERSION}_${REVISION}" -s "Unity Hub application manager" \
  -D "$DEPS" -l "proprietary" \
  -H "https://unity.com/unity-hub" \
  -m "Unity Hub AppImage packaging project" \
  "$PKG"
# xbps-create writes the package in the current directory.
PACKAGE=$(find . -maxdepth 1 -type f -name "${PKGNAME}-${VERSION}*_*.xbps" -print -quit)
[[ -n "$PACKAGE" ]] || { echo "xbps-create did not produce an XBPS package" >&2; exit 1; }
mv "$PACKAGE" "$OUTDIR/"
echo "Created $OUTDIR/$(basename "$PACKAGE")"
