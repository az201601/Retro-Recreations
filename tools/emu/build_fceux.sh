#!/usr/bin/env bash
set -euo pipefail

# Builds upstream FCEUX 2.8.1 as a standalone, zero-GUI headless CLI binary
# at tools/emu/fceux using the repository's tools/emu/fceux_headless.cpp driver,
# FCEUX's bundled Lua 5.1, and FCEUX's bundled zlib.
#
# Dependencies: g++, gcc, make, python3, curl, tar (no Qt/SDL/X11/OpenGL/apt).
# Usage:
#   bash tools/emu/build_fceux.sh
# Environment overrides:
#   FCEUX_VERSION=2.8.1
#   BUILD_DIR=/tmp/fceux-build
#   KEEP_BUILD=0|1

FCEUX_VERSION="${FCEUX_VERSION:-2.8.1}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_BIN="${SCRIPT_DIR}/fceux"
SHARE_DIR="${SCRIPT_DIR}/share/fceux"
BUILD_DIR="${BUILD_DIR:-/tmp/fceux-build}"
KEEP_BUILD="${KEEP_BUILD:-0}"
SRC_ROOT="${BUILD_DIR}/fceux-${FCEUX_VERSION}"
TARBALL="${BUILD_DIR}/fceux-${FCEUX_VERSION}.tar.gz"
OBJ_DIR="${BUILD_DIR}/obj"
COMPAT_HDR="${BUILD_DIR}/headless_compat.h"
JOBS="$(nproc 2>/dev/null || echo 2)"

mkdir -p "${BUILD_DIR}" "${OBJ_DIR}"

if [ ! -d "${SRC_ROOT}/src" ]; then
    echo "Downloading FCEUX v${FCEUX_VERSION}..."
    curl -fL "https://codeload.github.com/TASEmulators/fceux/tar.gz/refs/tags/v${FCEUX_VERSION}" -o "${TARBALL}"
    tar xzf "${TARBALL}" -C "${BUILD_DIR}"
fi

cat > "${COMPAT_HDR}" <<'EOF'
#pragma once
#ifdef __cplusplus
extern int pal_emulation;
extern void fceuWrapperRequestAppExit(void);
#endif
EOF

python3 - "${SRC_ROOT}" "${OBJ_DIR}" "${SCRIPT_DIR}/fceux_headless.cpp" "${OUT_BIN}" "${COMPAT_HDR}" "${BUILD_DIR}/Makefile" <<'PY'
import os
import re
import sys

src_root, obj_dir, driver_cpp, out_bin, compat_hdr, mk_path = sys.argv[1:]
src_dir = os.path.join(src_root, "src")
cm = open(os.path.join(src_dir, "CMakeLists.txt"), "r", encoding="utf-8", errors="replace").read()

def extract_block(name):
    m = re.search(rf"set\(\s*{re.escape(name)}\b(.*?)\n\s*\)", cm, re.S)
    if not m:
        raise SystemExit(f"Could not find {name} in CMakeLists.txt")
    return re.findall(r"\$\{CMAKE_CURRENT_SOURCE_DIR\}/([^\s)]+)", m.group(1))

core_files = extract_block("SRC_CORE")
# CMakeLists defines LUA_ENGINE_SOURCE twice (system then internal); grab internal block.
lua_blocks = re.findall(r"set\(\s*LUA_ENGINE_SOURCE\b(.*?)\n\s*\)", cm, re.S)
lua_internal = max(lua_blocks, key=len)
lua_files = re.findall(r"\$\{CMAKE_CURRENT_SOURCE_DIR\}/([^\s)]+)", lua_internal)
zlib_files = extract_block("ZLIB_SOURCE")
common_files = extract_block("SRC_DRIVERS_COMMON")
minizip_files = ["utils/unzip.cpp", "utils/ioapi.cpp"]

# Avoid duplicate entries and non-source paths (e.g. include dirs) while preserving order.
seen = set()
all_rel = []
for f in core_files + lua_files + zlib_files + minizip_files + common_files:
    if f.endswith((".c", ".cpp")) and f not in seen:
        seen.add(f)
        all_rel.append(f)

includes = (
    f"-I{src_dir} -I{src_dir}/drivers -I{src_dir}/lua/src -I{src_dir}/drivers/win/zlib"
)
defs = (
    "-DPUBLIC_RELEASE=1 -DFCEUDEF_DEBUGGER -D_S9XLUA_H -DLUA_USE_LINUX "
    "-DHAVE_ASPRINTF -DPSS_STYLE=1 -DFCEUX_BUILD_TIMESTAMP='\"headless\"'"
)
common_flags = (
    "-O2 -Wall -Wno-write-strings -Wno-sign-compare -Wno-parentheses "
    "-Wno-unused-local-typedefs -Wno-unused-variable -Wno-unused-function "
    "-Wno-format-truncation -Wno-misleading-indentation -Wno-stringop-overflow "
    "-Wno-restrict -Wno-dangling-pointer -Wno-array-bounds -Wno-maybe-uninitialized "
    "-Wno-unused-but-set-variable -Wno-implicit-fallthrough -Wno-deprecated-declarations"
)

objs = []
rules = []
for rel in all_rel:
    src = os.path.join(src_dir, rel)
    obj = os.path.join(obj_dir, rel + ".o")
    objs.append(obj)
    os.makedirs(os.path.dirname(obj), exist_ok=True)
    if rel.endswith(".c"):
        rules.append(f"{obj}: {src}\n\t@echo CC {rel}\n\t$(CC) $(CFLAGS) -c $< -o $@\n")
    else:
        extra = " -include driver.h" if rel == "fceu.cpp" else ""
        rules.append(f"{obj}: {src}\n\t@echo CXX {rel}\n\t$(CXX) $(CXXFLAGS){extra} -c $< -o $@\n")

drv_obj = os.path.join(obj_dir, "fceux_headless.cpp.o")
objs.append(drv_obj)
rules.append(
    f"{drv_obj}: {driver_cpp}\n\t@echo CXX fceux_headless.cpp\n\t$(CXX) $(CXXFLAGS) -c $< -o $@\n"
)

with open(mk_path, "w", encoding="utf-8") as mf:
    mf.write("CC := gcc\n")
    mf.write("CXX := g++\n")
    mf.write(f"CFLAGS := {common_flags} -Wno-unused-value {defs} {includes}\n")
    mf.write(f"CXXFLAGS := -std=c++17 {common_flags} {defs} {includes} -include {compat_hdr}\n")
    mf.write("LDFLAGS := -lpthread -ldl -lrt -lm\n\n")
    mf.write(f"OBJS := {' '.join(objs)}\n\n")
    mf.write(f"all: {out_bin}\n\n")
    mf.write(f"{out_bin}: $(OBJS)\n\t@echo LD $@\n\t$(CXX) -O2 $(OBJS) -o $@ $(LDFLAGS)\n\n")
    mf.write("\n".join(rules))

print(f"Generated Makefile with {len(objs)} translation units.")
PY

echo "Compiling FCEUX v${FCEUX_VERSION} headless with ${JOBS} jobs..."
make -s -j"${JOBS}" -f "${BUILD_DIR}/Makefile"

echo "Installing palettes and auxlib.lua to ${SHARE_DIR}..."
rm -rf "${SHARE_DIR}"
mkdir -p "${SHARE_DIR}/palettes" "${SHARE_DIR}/luaScripts"
cp -a "${SRC_ROOT}/output/palettes/"*.pal "${SHARE_DIR}/palettes/"
cp -a "${SRC_ROOT}/src/auxlib.lua" "${SHARE_DIR}/luaScripts/"

if [ "${KEEP_BUILD}" != "1" ]; then
    rm -rf "${BUILD_DIR}"
fi

echo "Done: ${OUT_BIN}"
ls -lh "${OUT_BIN}"
