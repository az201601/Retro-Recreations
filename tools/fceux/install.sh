#!/usr/bin/env bash
# Build the FCEUX libretro core without a display server or system packages.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
DEST="$ROOT/tools/emu/fceux"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/fceux-build.XXXXXXXX")
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$DEST"
fetch() {
  local url=$1 path=$2 checksum=$3
  curl -fL --retry 3 "$url" -o "$path"
  echo "$checksum  $path" | sha256sum -c -
}
fetch 'https://codeload.github.com/negativeExponent/libretro-fceux/tar.gz/358c0f9f9f1e3bb55dd8e044c317350bf970093c' "$WORK/fceux.tar.gz" '62b7543a982c9268b366a56118d69ae4afe709a1802222d4c70aa837307aaf63'
fetch 'https://codeload.github.com/madler/zlib/tar.gz/refs/tags/v1.3.1' "$WORK/zlib.tar.gz" '17e88863f3600672ab49182f217281b6fc4d3c762bde361935e436a95214d05c'
mkdir "$WORK/fceux" "$WORK/zlib"
tar -xzf "$WORK/fceux.tar.gz" -C "$WORK/fceux" --strip-components=1
tar -xzf "$WORK/zlib.tar.gz" -C "$WORK/zlib" --strip-components=1
(
  cd "$WORK/zlib"
  ./configure --static --prefix="$WORK/local"
  make -j"${JOBS:-4}"
  make install
  cd contrib/minizip
  gcc -fPIC -O2 -I../.. -c unzip.c ioapi.c
  ar rcs "$WORK/local/lib/libminizip.a" unzip.o ioapi.o
  mkdir -p "$WORK/local/include/minizip"
  cp unzip.h ioapi.h "$WORK/local/include/minizip/"
)
# The fork's makefile discovers its git version from parent directories. The
# source is a tarball, so build outside the user's repository to avoid an
# unrelated repository revision being embedded in the library.
CPATH="$WORK/local/include${CPATH:+:$CPATH}" \
LIBRARY_PATH="$WORK/local/lib${LIBRARY_PATH:+:$LIBRARY_PATH}" \
  make -C "$WORK/fceux/src/drivers/libretro" -j"${JOBS:-4}" V=0 WANT_32BPP=1
cp "$WORK/fceux/src/drivers/libretro/fceux_libretro.so" "$DEST/fceux_libretro.so"
echo "Installed headless FCEUX Libretro core: $DEST/fceux_libretro.so"
