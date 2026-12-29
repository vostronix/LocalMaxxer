#!/usr/bin/env bash
# Builds the Flutter app and the engine, and packs them into one .flatpak file.
#
#   EMBERAIDE_OUT         output folder (default: release/)
#   EMBERAIDE_GLSLANG     path to glslang (default: found in PATH)
#   EMBERAIDE_SKIP_BUILD  set it to pack the last build again
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${EMBERAIDE_OUT:-$ROOT/release}"
ID=io.github.vostronix.emberaide
FLATHUB=https://dl.flathub.org/repo/flathub.flatpakrepo
META="$ROOT/app/linux/flatpak"
MANIFEST="$META/$ID.yml"
WORK="$ROOT/app/build/flatpak"
# Its own folder: the other flags would make every normal build start over.
ENGINE_TARGET="$ROOT/engine/target/flatpak"

fail() { echo "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || fail "Run this on x86_64 Linux."
for tool in flatpak flatpak-builder; do
  command -v "$tool" >/dev/null || fail "$tool not found: install it with your package manager."
done

runtime="$(sed -n "s/^runtime-version: *'\(.*\)'/\1/p" "$MANIFEST")"
for ref in "org.freedesktop.Platform//$runtime" "org.freedesktop.Sdk//$runtime"; do
  flatpak info --show-ref "$ref" >/dev/null 2>&1 </dev/null && continue
  echo "Installing $ref from Flathub"
  flatpak remote-add --user --if-not-exists flathub "$FLATHUB"
  flatpak install --user --noninteractive flathub "$ref"
done

version="$(sed -n 's/^version: *\([^+ ]*\).*/\1/p' "$ROOT/app/pubspec.yaml")"
[ -n "$version" ] || fail "No version in app/pubspec.yaml"
echo "Packaging Emberaide $version as a Flatpak"

if [ -z "${EMBERAIDE_SKIP_BUILD:-}" ]; then
  EMBERAIDE_GLSLANG="${EMBERAIDE_GLSLANG:-$(command -v glslang || command -v glslangValidator || true)}"
  [ -n "$EMBERAIDE_GLSLANG" ] || fail "glslang not found: install it or set EMBERAIDE_GLSLANG"
  export EMBERAIDE_GLSLANG
  # The remapped paths keep the name of your home folder out of the package.
  (cd "$ROOT/engine" && CARGO_TARGET_DIR="$ENGINE_TARGET" \
    RUSTFLAGS="${RUSTFLAGS:-} --remap-path-prefix=$HOME=~ --remap-path-prefix=$ROOT=." \
    cargo build --release)
  if command -v fvm >/dev/null; then flutter=(fvm flutter); else flutter=(flutter); fi
  (cd "$ROOT/app" && "${flutter[@]}" build linux --release)
fi

bundle="$ROOT/app/build/linux/x64/release/bundle"
engine="$ENGINE_TARGET/release/emberaide-engine"
[ -x "$bundle/emberaide" ] || fail "App not built at $bundle"
[ -x "$engine" ] || fail "Engine not built at $engine"

files="$WORK/files"
rm -rf "$files"
mkdir -p "$files" "$OUT"
cp -r "$bundle" "$files/bundle"
# Flutter copies it along after a debug build. Only debug builds need it.
rm -f "$files/bundle/data/flutter_assets/kernel_blob.bin"
strip -o "$files/emberaide-engine" "$engine"
cp "$META/icon.svg" "$files/icon.svg"
cp "$ROOT/LICENSE" "$META/$ID.desktop" "$META/emberaide.sh" "$files/"
sed -e "s/@VERSION@/$version/" -e "s/@DATE@/$(date +%F)/" \
  "$META/$ID.metainfo.xml" >"$files/$ID.metainfo.xml"

flatpak-builder --force-clean --disable-rofiles-fuse \
  --state-dir="$WORK/state" --repo="$WORK/repo" "$WORK/app" "$MANIFEST"

package="$OUT/Emberaide-$version-x86_64.flatpak"
echo "Writing $package"
flatpak build-bundle --runtime-repo="$FLATHUB" "$WORK/repo" "$package.part" "$ID" stable
mv "$package.part" "$package"

echo "Done: $package ($(du -m "$package" | cut -f1) MB)"
echo "Install: flatpak install --user \"$package\""
echo "Start:   flatpak run $ID"
