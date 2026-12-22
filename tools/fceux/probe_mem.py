#!/usr/bin/env python3
"""Probe the FCEUX libretro core's exposed memory regions.

Loads a ROM, runs frames (with all libretro callbacks registered), then queries
retro_get_memory_data/size for the standard memory types and dumps each to /tmp.
"""
import ctypes as C
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CORE = ROOT / "tools/emu/fceux/fceux_libretro.so"

# RETRO_MEMORY_* ids
TYPES = {
    "SYSTEM_RAM": 0,
    "RTC": 1,
    "VIDEO_RAM": 2,
    "SRAM": 3,
    "NVRAM": 4,
}


class GameInfo(C.Structure):
    _fields_ = [("path", C.c_char_p), ("data", C.c_void_p),
                ("size", C.c_size_t), ("meta", C.c_char_p)]


def main():
    rom = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "Super Mario Bros. (Japan, USA).nes"
    frames = int(sys.argv[2]) if len(sys.argv) > 2 else 200
    core = C.CDLL(str(CORE))

    env_t = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
    video_t = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
    sample_t = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
    batch_t = C.CFUNCTYPE(C.c_size_t, C.POINTER(C.c_int16), C.c_size_t)
    poll_t = C.CFUNCTYPE(None)
    input_t = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)

    @env_t
    def env(command, data):
        if command in (9, 31):
            C.cast(data, C.POINTER(C.c_char_p))[0] = b"/tmp"
            return True
        if command == 10:
            return C.cast(data, C.POINTER(C.c_uint))[0] == 1
        return False

    @video_t
    def video(data, w, h, pitch):
        pass

    @sample_t
    def sample(l, r):
        pass

    @batch_t
    def batch(data, n):
        return n

    @poll_t
    def poll():
        pass

    @input_t
    def input_state(port, dev, idx, btn):
        return 0

    for name, typ, cb in (
        ("retro_set_environment", env_t, env),
        ("retro_set_video_refresh", video_t, video),
        ("retro_set_audio_sample", sample_t, sample),
        ("retro_set_audio_sample_batch", batch_t, batch),
        ("retro_set_input_poll", poll_t, poll),
        ("retro_set_input_state", input_t, input_state),
    ):
        f = getattr(core, name)
        f.argtypes = [typ]
        f.restype = None
        f(cb)

    for name in ("retro_init", "retro_run", "retro_unload_game", "retro_deinit"):
        getattr(core, name).restype = None
    core.retro_load_game.argtypes = [C.POINTER(GameInfo)]
    core.retro_load_game.restype = C.c_bool
    core.retro_init()
    game = GameInfo(str(rom.resolve()).encode(), None, 0, None)
    if not core.retro_load_game(C.byref(game)):
        core.retro_deinit()
        raise SystemExit("load failed")
    for _ in range(frames):
        core.retro_run()

    core.retro_get_memory_data.argtypes = [C.c_uint]
    core.retro_get_memory_data.restype = C.c_void_p
    core.retro_get_memory_size.argtypes = [C.c_uint]
    core.retro_get_memory_size.restype = C.c_size_t

    for name, tid in TYPES.items():
        ptr = core.retro_get_memory_data(tid)
        size = core.retro_get_memory_size(tid)
        print(f"{name:12s} id={tid} ptr={ptr!r} size={size}")
        if ptr and size:
            Path(f"/tmp/mem_{name}.bin").write_bytes(C.string_at(ptr, size))
            print(f"   -> dumped /tmp/mem_{name}.bin")

    core.retro_unload_game()
    core.retro_deinit()


if __name__ == "__main__":
    main()
