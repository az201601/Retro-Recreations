#!/usr/bin/env bash
# Build the headless FCEUX-family core (patched libretro-fceumm) for the
# asset-extraction tools in this directory.
#
#   tools/fceux/install.sh            # build core into tools/fceux/work/
#   tools/fceux/install.sh --force    # rebuild from scratch
#
# Needs: gcc, make, git, python3. No SDL / Lua / display / sound hardware.
# Set FCEUX_CORE to use a core built elsewhere instead of building.
set -euo pipefail

PIN="59a80a86e55aa1d3b8da72e0f9fb63d7ef44caad"   # tested upstream commit
URL="https://github.com/libretro/libretro-fceumm.git"

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$HERE/work"
SRC="$WORK/fceumm-src"
SO="$WORK/fceumm_libretro.so"
PATCH="$HERE/fceumm_debug.patch"
FORCE=0
[ "${1:-}" = "--force" ] && FORCE=1

if [ -n "${FCEUX_CORE:-}" ]; then
  echo "FCEUX_CORE is set ($FCEUX_CORE), skipping build."
  exit 0
fi

if [ "$FORCE" = 0 ] && [ -f "$SO" ] && [ -f "$WORK/.pin" ] && [ "$(cat "$WORK/.pin")" = "$PIN" ]; then
  echo "Headless core already built: $SO"
  exit 0
fi

for t in gcc make git python3; do
  command -v "$t" >/dev/null || { echo "missing tool: $t" >&2; exit 1; }
done

mkdir -p "$WORK"

if [ ! -d "$SRC/.git" ]; then
  echo "Cloning libretro-fceumm ..."
  rm -rf "$SRC"
  git clone --depth 1 "$URL" "$SRC"
fi

cd "$SRC"
echo "Checking out tested commit $PIN ..."
git fetch --depth 1 origin "$PIN" 2>/dev/null || git fetch origin "$PIN" --depth 1
git checkout -f "$PIN"

if git apply --check "$PATCH"; then
  echo "Applying debug patch ..."
  git apply "$PATCH"
else
  echo "Patch already applied (or tree matches), continuing."
fi

echo "Building (this takes ~1 minute) ..."
make -f Makefile.libretro -j"$(nproc 2>/dev/null || echo 2)"

cp -f fceumm_libretro.so "$SO"
echo "$PIN" > "$WORK/.pin"
echo "Done: $SO"
python3 -c "import numpy, PIL; print('python deps ok (numpy, pillow)')" 2>/dev/null \
  || echo "NOTE: run: pip install -r $HERE/requirements.txt"
