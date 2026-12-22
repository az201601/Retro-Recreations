#!/usr/bin/env python3
"""Minimal Libretro frontend: verify the installed FCEUX core without a GUI."""
import argparse
import ctypes as C
from pathlib import Path
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CORE = ROOT / "tools/emu/fceux/fceux_libretro.so"


class GameInfo(C.Structure):
    _fields_ = [("path", C.c_char_p), ("data", C.c_void_p),
                ("size", C.c_size_t), ("meta", C.c_char_p)]


class SystemInfo(C.Structure):
    _fields_ = [("library_name", C.c_char_p), ("library_version", C.c_char_p),
                ("valid_extensions", C.c_char_p), ("need_fullpath", C.c_bool),
                ("block_extract", C.c_bool)]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rom", type=Path)
    parser.add_argument("--frames", type=int, default=180)
    args = parser.parse_args()
    if args.frames < 1:
        parser.error("--frames must be positive")
    if not CORE.is_file():
        parser.error("core not installed; run tools/fceux/install.sh")
    if not args.rom.is_file():
        parser.error("ROM not found")

    core = C.CDLL(str(CORE))
    env_type = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
    video_type = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
    sample_type = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
    batch_type = C.CFUNCTYPE(C.c_size_t, C.POINTER(C.c_int16), C.c_size_t)
    poll_type = C.CFUNCTYPE(None)
    input_type = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)
    video_frames = 0
    audio_frames = 0
    dimensions = (0, 0)

    with tempfile.TemporaryDirectory(prefix="fceux-smoke-") as directory:
        directory_bytes = directory.encode()

        @env_type
        def environment(command, data):
            # Provide writable system/save dirs and support XRGB8888 output.
            if command in (9, 31):
                C.cast(data, C.POINTER(C.c_char_p))[0] = directory_bytes
                return True
            if command == 10:
                return C.cast(data, C.POINTER(C.c_uint))[0] == 1
            return False

        @video_type
        def video(data, width, height, pitch):
            nonlocal video_frames, dimensions
            if data and width and height and pitch:
                video_frames += 1
                dimensions = (width, height)

        @sample_type
        def sample(left, right):
            nonlocal audio_frames
            audio_frames += 1

        @batch_type
        def batch(data, frames):
            nonlocal audio_frames
            audio_frames += frames
            return frames

        @poll_type
        def poll():
            pass

        @input_type
        def input_state(port, device, index, control):
            return 0

        for name, signature, callback in (
            ("retro_set_environment", env_type, environment),
            ("retro_set_video_refresh", video_type, video),
            ("retro_set_audio_sample", sample_type, sample),
            ("retro_set_audio_sample_batch", batch_type, batch),
            ("retro_set_input_poll", poll_type, poll),
            ("retro_set_input_state", input_type, input_state),
        ):
            function = getattr(core, name)
            function.argtypes = [signature]
            function.restype = None
            function(callback)
        core.retro_get_system_info.argtypes = [C.POINTER(SystemInfo)]
        core.retro_get_system_info.restype = None
        core.retro_load_game.argtypes = [C.POINTER(GameInfo)]
        core.retro_load_game.restype = C.c_bool
        for name in ("retro_init", "retro_run", "retro_unload_game", "retro_deinit"):
            getattr(core, name).restype = None
        info = SystemInfo()
        core.retro_get_system_info(C.byref(info))
        core.retro_init()
        game = GameInfo(str(args.rom.resolve()).encode(), None, 0, None)
        if not core.retro_load_game(C.byref(game)):
            core.retro_deinit()
            raise SystemExit("FCEUX could not load the ROM")
        try:
            for _ in range(args.frames):
                core.retro_run()
        finally:
            core.retro_unload_game()
            core.retro_deinit()
    if not video_frames or not audio_frames:
        raise SystemExit(f"No video or audio output: {video_frames} frames, {audio_frames} audio frames")
    print(f"{info.library_name.decode()}: ran {args.frames} frames; "
          f"{video_frames} video frames ({dimensions[0]}x{dimensions[1]}), "
          f"{audio_frames} stereo audio frames")


if __name__ == "__main__":
    main()
