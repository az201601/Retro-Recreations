#!/usr/bin/env bash
# Build a headless FCEUX 2.2.3 SDL2/Lua extractor for TMNT II (NES) assets.
# Rationale: FCEUX renders the NES palette with red/blue in the correct order,
# unlike JSNES. Headless SDL2 (offscreen/dummy video) lets Lua scripts dump
# exact emulated screen pixels and APU WAVs without a GUI.
#
# Requirements: gcc/g++, python3 (pip: cmake, ninja, Pillow, numpy), curl, tar.
# Output: $PREFIX/bin/fceux

set -euo pipefail
WORK="${WORK:-/home/user/tools}"
PREFIX="$WORK/prefix"
export PATH="$HOME/.local/bin:$PATH"

mkdir -p "$WORK"
cd "$WORK"

fetch() { # url archive dir strip_components
  if [ ! -d "$3" ]; then
    curl -sSL -o "$2" "$1"
    mkdir -p "$3"
    tar xzf "$2" -C "$3" --strip-components="$4"
  fi
}

fetch "https://codeload.github.com/libsdl-org/SDL/tar.gz/refs/tags/release-2.30.0" SDL2.tar.gz SDL2 1
fetch "https://codeload.github.com/madler/zlib/tar.gz/refs/tags/v1.3.1" zlib.tar.gz zlib 1
if [ ! -f fceux.tar.gz ]; then
  curl -sSL -o fceux.tar.gz "https://codeload.github.com/TASEmulators/fceux/tar.gz/refs/tags/fceux-2.2.3"
fi
# The FCEUX tarball needs only the branches/sdl2 subtree (handled below).

# SDL2 (offscreen video only, no X11/Wayland/audio backends required)
cmake -S SDL2 -B SDL2-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DSDL_X11=OFF -DSDL_WAYLAND=OFF -DSDL_OFFSCREEN=ON -DSDL_VULKAN=OFF \
  -DSDL_OPENGL=OFF -DSDL_OPENGLES=OFF -DSDL_KMSDRM=OFF -DSDL_RPI=OFF \
  -DSDL_ALSA=OFF -DSDL_PULSEAUDIO=OFF -DSDL_PIPEWIRE=OFF -DSDL_JACK=OFF \
  -DSDL_SNDIO=OFF -DSDL_ESD=OFF -DSDL_ARTS=OFF -DSDL_NAS=OFF -DSDL_HIDAPI=OFF \
  -DSDL_IBUS=OFF -DSDL_FCITX=OFF -DSDL_UDEV=OFF -DSDL_DBUS=OFF -DSDL_SYSTEM_ICONV=OFF >/dev/null
cmake --build SDL2-build -j"$(nproc)" >/dev/null
cmake --install SDL2-build >/dev/null
ln -sfn "$PREFIX/include/SDL2" "$PREFIX/include/SDL"

# zlib
cmake -S zlib -B zlib-build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" >/dev/null
cmake --build zlib-build -j"$(nproc)" >/dev/null
cmake --install zlib-build >/dev/null

# FCEUX SDL2 branch (extract only branches/sdl2)
if [ ! -f fceux/src/fceu.cpp ]; then
  mkdir -p fceux
  tar xzf fceux.tar.gz -C fceux fceux-fceux-2.2.3/branches/sdl2 --strip-components=3
fi

# Fix legacy GCC comparison warning and add emu.quit() helper to finalize WAVs
sed -i 's/while(fgets(linebuf,2048,fp)>0)/while(fgets(linebuf,2048,fp)!=NULL)/' fceux/src/cheat.cpp
# SDL2's SDL_GetVersion takes a pointer to a caller-owned struct.  The old
# SDL1 code passes an uninitialized pointer here and crashes on --help.
python3 - <<'PYFIX'
p = 'fceux/src/drivers/sdl/sdl.cpp'
s = open(p).read()
s = s.replace('''#if SDL_VERSION_ATLEAST(2, 0, 0)\n\tSDL_version* v; \n\tSDL_GetVersion(v);\n#else\n\tconst SDL_version* v = SDL_Linked_Version();\n#endif\n\tprintf("Linked with SDL version %d.%d.%d\\n", v->major, v->minor, v->patch);''',
              '''#if SDL_VERSION_ATLEAST(2, 0, 0)\n\tSDL_version v;\n\tSDL_GetVersion(&v);\n\tprintf("Linked with SDL version %d.%d.%d\\n", v.major, v.minor, v.patch);\n#else\n\tconst SDL_version* v = SDL_Linked_Version();\n\tprintf("Linked with SDL version %d.%d.%d\\n", v->major, v->minor, v->patch);\n#endif''', 1)
open(p, 'w').write(s)
PYFIX
python3 - <<'PY'
p = 'fceux/src/lua-engine.cpp'
s = open(p, 'rb').read().decode('latin1')
s = s.replace('#include "driver.h"\r\n', '#include "driver.h"\r\n#include "wave.h"\r\n', 1)
s = s.replace('static const struct luaL_reg emulib [] = {',
              'static int emu_quit(lua_State *L) { FCEUI_EndWaveRecord(); fflush(stdout); fflush(stderr); exit(0); return 0; }\r\n\r\nstatic const struct luaL_reg emulib [] = {', 1)
s = s.replace('\t{"print", print}, // sure, why not\r\n',
              '\t{"print", print}, // sure, why not\r\n\t{"quit", emu_quit},\r\n', 1)
open(p, 'wb').write(s.encode('latin1'))
PY

mkdir -p fceux/build
cat > fceux/build/stubs.cpp <<'STUB'
#include "driver.h"
#include "input.h"
#include "drivers/sdl/dface.h"
#include "drivers/sdl/sdl.h"
bool FCEUDnetplay = false;
void FCEUD_NetworkClose(void) {}
int FCEUD_NetworkConnect(void) { return 0; }
int FCEUD_SendData(void*, uint32) { return 0; }
int FCEUD_RecvData(void*, uint32) { return 0; }
void FCEUD_NetplayText(uint8*) {}
int DTestButtonGC(ButtConfig*) { return 0; }
int InitGameControllers(void) { return 0; }
int KillGameControllers(void) { return 0; }
STUB

cat > fceux/build/CMakeLists.txt <<'EOF'
cmake_minimum_required(VERSION 3.16)
project(fceux_sdl C CXX)
set(CMAKE_BUILD_TYPE Debug)
set(CMAKE_CXX_FLAGS "-g -O0 -std=gnu++17 -fpermissive -Wno-narrowing")
set(SRC /home/user/tools/fceux/src)
set(SDL2PREFIX /home/user/tools/prefix)
add_definitions(-D__SDL__ -DPSS_STYLE=1 -DLSB_FIRST -DFRAMESKIP
                -D_S9XLUA_H -DLUA_USE_LINUX -DHAVE_ASPRINTF
                -Wno-write-strings -Wno-sign-compare -Wno-parentheses)
include_directories(${SRC} ${SRC}/drivers ${SRC}/lua/src ${SDL2PREFIX}/include ${SDL2PREFIX}/include/SDL2)
file(GLOB CORE ${SRC}/*.cpp)
list(FILTER CORE EXCLUDE REGEX "lua-engine.cpp")
file(GLOB BOARDS ${SRC}/boards/*.cpp ${SRC}/boards/*.c)
file(GLOB COMMON ${SRC}/drivers/common/*.cpp ${SRC}/drivers/common/*.c)
file(GLOB INPUT ${SRC}/input/*.cpp)
file(GLOB FIR ${SRC}/fir/*.cpp ${SRC}/fir/*.c)
file(GLOB UTILS ${SRC}/utils/*.cpp ${SRC}/utils/*.c)
file(GLOB LUA ${SRC}/lua/src/*.c)
file(GLOB SDLDRV ${SRC}/drivers/sdl/*.cpp)
list(FILTER FIR EXCLUDE REGEX "toh\\.c$")
list(FILTER LUA EXCLUDE REGEX "/(lua|luac|print)\\.(c)$")
list(FILTER SDLDRV EXCLUDE REGEX "/(gui|sdl-gamectrl|sdl-opengl|sdl-netplay|unix-netplay)\\.cpp$")
add_executable(fceux stubs.cpp ${CORE} ${SRC}/lua-engine.cpp ${BOARDS} ${COMMON} ${INPUT} ${FIR} ${UTILS} ${LUA} ${SDLDRV})
target_link_libraries(fceux ${SDL2PREFIX}/lib/libSDL2.so ${SDL2PREFIX}/lib/libz.so m pthread dl)
set_target_properties(fceux PROPERTIES RUNTIME_OUTPUT_DIRECTORY /home/user/tools/bin)
EOF

cmake -S fceux/build -B fceux/build -G Ninja >/dev/null
cmake --build fceux/build -j"$(nproc)"

# Headless SDL2 needs a small initial window size or Blit8ToHigh crashes.
# Running --help once generates ~/.fceux/fceux.cfg (it may exit non-zero).
mkdir -p "$HOME/.fceux"
SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy LD_LIBRARY_PATH="$PREFIX/lib" \
  "$WORK/bin/fceux" --help >/dev/null 2>&1 || true
sed -i 's/^SDL.LastXRes = .*/SDL.LastXRes = 256/; s/^SDL.LastYRes = .*/SDL.LastYRes = 240/' \
  "$HOME/.fceux/fceux.cfg"
echo "FCEUX built: $WORK/bin/fceux"
