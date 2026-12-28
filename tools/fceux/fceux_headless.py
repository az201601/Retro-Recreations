"""Minimal headless libretro frontend for the patched FCEUmm core.

Runs any NES ROM with no display or sound hardware: steps frames with
scripted joypad input, captures video (numpy RGB), audio (int16 stereo),
CPU RAM, savestates, and - via the debug patch - pattern tables,
nametables, palette RAM, OAM, PPU state and an APU write log.

Only one Fceux instance may exist per process (the core keeps global
state); run parallel captures as separate processes.

    from fceux_headless import Fceux
    emu = Fceux("game.nes")
    for i in range(600):
        emu.step({"START"} if 60 <= i < 62 else set())
    emu.save_frame_png("frame600.png")
    emu.save_audio_wav("audio.wav")
    emu.close()

Core options are set at construction (e.g. per-channel audio stems via
fceumm_apu_1..5). The core .so is found via $FCEUX_CORE, else
tools/fceux/work/fceumm_libretro.so (built by install.sh).
"""
import ctypes as C
import os
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
WORK = os.path.join(HERE, "work")
os.makedirs(WORK, exist_ok=True)
os.makedirs(os.path.join(WORK, "sys"), exist_ok=True)

CORE = os.environ.get("FCEUX_CORE", os.path.join(WORK, "fceumm_libretro.so"))

# libretro joypad button ids (port, RETRO_DEVICE_JOYPAD).
BUTTON_IDS = {"B": 0, "Y": 1, "SELECT": 2, "START": 3, "UP": 4,
              "DOWN": 5, "LEFT": 6, "RIGHT": 7, "A": 8}

# Memory ids: 0 SAVE_RAM, 2 SYSTEM_RAM, 100-106 need the debug patch.
MEM_SAVE_RAM, MEM_SYSTEM_RAM = 0, 2
MEM_CHR, MEM_NT, MEM_PAL, MEM_OAM = 100, 101, 102, 103
MEM_PPUSTATE, MEM_APULOG, MEM_APUCLR = 104, 105, 106
MEM_SIZES = {MEM_CHR: 0x2000, MEM_NT: 0x1000, MEM_PAL: 0x20,
             MEM_OAM: 0x100, MEM_PPUSTATE: 16, MEM_APULOG: 2 + 2 * 2048}

# Core options used when the caller does not override them.
DEFAULT_OPTIONS = {
    "fceumm_overscan_h_left": "0",
    "fceumm_overscan_h_right": "0",
    "fceumm_overscan_v_top": "0",      # default crops 8px top+bottom
    "fceumm_overscan_v_bottom": "0",
    "fceumm_ntsc_filter": "disabled",  # raw pixels, full 256x240
    "fceumm_palette": "default",
    "fceumm_region": "Auto",
    "fceumm_sndrate_hint": "48KHz",
    "fceumm_sndquality": "Very High",
    "fceumm_sndlowpass": "disabled",
    "fceumm_sndstereodelay": "disabled",
}


class _GameInfo(C.Structure):
    _fields_ = [("path", C.c_char_p), ("data", C.c_void_p),
                ("size", C.c_size_t), ("meta", C.c_char_p)]


class _Variable(C.Structure):
    _fields_ = [("key", C.c_char_p), ("value", C.c_char_p)]


class _Geometry(C.Structure):
    _fields_ = [("base_width", C.c_uint), ("base_height", C.c_uint),
                ("max_width", C.c_uint), ("max_height", C.c_uint),
                ("aspect", C.c_float)]


class _Timing(C.Structure):
    _fields_ = [("fps", C.c_double), ("sample_rate", C.c_double)]


class _AVInfo(C.Structure):
    _fields_ = [("geometry", _Geometry), ("timing", _Timing)]


_ENV_T = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
_VID_T = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
_AUD_T = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
_AUDB_T = C.CFUNCTYPE(C.c_size_t, C.c_void_p, C.c_size_t)
_POLL_T = C.CFUNCTYPE(None)
_INP_T = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)
_LOG_T = C.CFUNCTYPE(None, C.c_int, C.c_char_p)

# Pixel formats / environment commands (libretro.h).
PX_XRGB8888 = 1
_E = {"SET_PIXEL_FORMAT": 10, "GET_VARIABLE": 15, "SET_VARIABLES": 16,
      "GET_VARIABLE_UPDATE": 17, "GET_LOG_INTERFACE": 27,
      "GET_LANGUAGE": 39, "GET_CORE_OPTIONS_VERSION": 52}


class Fceux:
    def __init__(self, rom, options=None, rom_bytes=None):
        if not os.path.isfile(CORE):
            raise SystemExit(
                "headless core not found: %s\nrun tools/fceux/install.sh first "
                "(or set $FCEUX_CORE)" % CORE)
        self.opts = dict(DEFAULT_OPTIONS)
        self.opts.update(options or {})
        self._opt_defaults = {}
        self._opt_bufs = {}
        self._sysdir = C.create_string_buffer(os.path.join(WORK, "sys").encode())
        self.frame = None          # latest HxWx3 uint8 frame
        self.width = self.height = 0
        self.audio = []            # list of (n,2) int16 chunks since take_audio()
        self.keys1, self.keys2 = set(), set()
        self.n = 0                 # frames emulated
        self.pixfmt = PX_XRGB8888
        self.shutdown = False

        self._env = _ENV_T(self._env_cb)
        self._vid = _VID_T(self._vid_cb)
        self._aud = _AUD_T(self._aud_cb)
        self._audb = _AUDB_T(self._audb_cb)
        self._poll = _POLL_T(lambda: None)
        self._inp = _INP_T(self._inp_cb)
        self._log = _LOG_T(lambda lvl, msg: None)

        lib = self.lib = C.CDLL(CORE)
        lib.retro_api_version.restype = C.c_uint
        lib.retro_get_memory_data.restype = C.c_void_p
        lib.retro_get_memory_size.restype = C.c_size_t
        lib.retro_load_game.restype = C.c_bool
        lib.retro_serialize_size.restype = C.c_size_t
        lib.retro_serialize.restype = C.c_bool
        lib.retro_unserialize.restype = C.c_bool
        assert lib.retro_api_version() == 1, "unsupported libretro API version"
        lib.retro_set_environment(self._env)
        lib.retro_init()
        lib.retro_set_video_refresh(self._vid)
        lib.retro_set_audio_sample(self._aud)
        lib.retro_set_audio_sample_batch(self._audb)
        lib.retro_set_input_poll(self._poll)
        lib.retro_set_input_state(self._inp)

        self.rom_path = rom if isinstance(rom, str) else None
        self.rom = rom_bytes if rom_bytes is not None else open(rom, "rb").read()
        path = (rom if isinstance(rom, str) else "game.nes").encode()
        gi = _GameInfo(path, C.cast(C.c_char_p(self.rom), C.c_void_p),
                       len(self.rom), None)
        if not lib.retro_load_game(C.byref(gi)):
            raise SystemExit("core refused to load ROM: %s" % (self.rom_path or rom))
        self.av = _AVInfo()
        lib.retro_get_system_av_info(C.byref(self.av))
        self.fps = float(self.av.timing.fps)
        self.sample_rate = float(self.av.timing.sample_rate)
        self.audio_expected = 0  # samples the core should deliver per frame

    # ---- libretro callbacks ----
    def _env_cb(self, cmd, data):
        cmd &= 0xFFFF
        if cmd == _E["SET_PIXEL_FORMAT"]:
            want = C.cast(data, C.POINTER(C.c_int))[0]
            if want == PX_XRGB8888:
                self.pixfmt = want
                return True
            return False
        if cmd in (9, 31):  # system / save directory
            C.cast(data, C.POINTER(C.c_char_p))[0] = C.cast(self._sysdir, C.c_char_p)
            return True
        if cmd == _E["SET_VARIABLES"]:
            arr = C.cast(data, C.POINTER(_Variable))
            i = 0
            while True:
                v = arr[i]
                if not v.key:
                    break
                # value is "Description; default|opt2|..." (default first)
                val = (v.value or b"").decode("utf-8", "replace")
                if "; " in val:
                    self._opt_defaults[v.key.decode()] = val.split("; ", 1)[1].split("|")[0]
                else:
                    self._opt_defaults[v.key.decode()] = val
                i += 1
            return True
        if cmd == _E["GET_VARIABLE"]:
            v = C.cast(data, C.POINTER(_Variable))[0]
            key = v.key.decode()
            val = self.opts.get(key, self._opt_defaults.get(key))
            if val is None:
                return False
            buf = C.create_string_buffer(val.encode())
            self._opt_bufs[key] = buf  # keep alive for the core
            v.value = C.cast(buf, C.c_char_p)
            return True
        if cmd == _E["GET_VARIABLE_UPDATE"]:
            C.cast(data, C.POINTER(C.c_bool))[0] = False
            return True
        if cmd == _E["GET_LOG_INTERFACE"]:
            # struct retro_log_callback { retro_log_printf_t log; }; the core
            # calls it unconditionally, so a dummy is required.
            C.cast(data, C.POINTER(C.c_void_p))[0] = C.cast(self._log, C.c_void_p)
            return True
        if cmd == _E["GET_LANGUAGE"]:
            C.cast(data, C.POINTER(C.c_int))[0] = 0  # English
            return True
        if cmd == _E["GET_CORE_OPTIONS_VERSION"]:
            C.cast(data, C.POINTER(C.c_uint))[0] = 0  # use v0 variables
            return True
        if cmd == 3:  # GET_CAN_DUPE
            C.cast(data, C.POINTER(C.c_bool))[0] = True
            return True
        if cmd == 24:  # GET_INPUT_DEVICE_CAPABILITIES
            C.cast(data, C.POINTER(C.c_uint64))[0] = 2  # 1 << JOYPAD
            return True
        if cmd in (1, 6, 7, 8, 11, 18, 32, 35, 36, 37):
            if cmd == 7:
                self.shutdown = True
            return True
        return False

    def _vid_cb(self, data, w, h, pitch):
        if not data:  # dupe: keep previous frame
            return
        self.width, self.height = w, h
        buf = C.string_at(data, pitch * h)
        a = np.frombuffer(buf, np.uint8).reshape(h, pitch)[:, :w * 4].reshape(h, w, 4)
        self.frame = np.ascontiguousarray(a[:, :, [2, 1, 0]])  # XRGB -> RGB

    def _aud_cb(self, left, right):
        self.audio.append(np.array([[left, right]], np.int16))

    def _audb_cb(self, data, frames):
        if frames:
            self.audio.append(np.frombuffer(
                C.string_at(data, frames * 4), np.int16).reshape(-1, 2).copy())
        return frames

    def _inp_cb(self, port, dev, idx, id_):
        if dev != 1:
            return 0
        keys = self.keys1 if port == 0 else self.keys2 if port == 1 else ()
        return 1 if id_ in keys else 0

    # ---- running ----
    def step(self, keys=(), keys2=()):
        """Advance one frame. keys: button names/ids for P1 (and P2)."""
        self.keys1 = {b if isinstance(b, int) else BUTTON_IDS[b.upper()]
                      for b in keys}
        self.keys2 = {b if isinstance(b, int) else BUTTON_IDS[b.upper()]
                      for b in keys2}
        self.lib.retro_run()
        self.n += 1
        return self.frame

    def reset(self):
        self.lib.retro_reset()

    # ---- audio ----
    def take_audio(self):
        """Return accumulated (n,2) int16 audio and clear the buffer."""
        if not self.audio:
            return np.zeros((0, 2), np.int16)
        out = np.concatenate(self.audio)
        self.audio = []
        return out

    def save_audio_wav(self, path, audio=None):
        if audio is None:
            audio = self.take_audio()
        with wave.open(path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(int(self.sample_rate))
            w.writeframes(np.ascontiguousarray(audio).tobytes())
        return path

    def save_frame_png(self, path, frame=None):
        from PIL import Image
        Image.fromarray(frame if frame is not None else self.frame,
                        "RGB").save(path)
        return path

    # ---- memory ----
    def _mem(self, id_, size=None):
        size = MEM_SIZES.get(id_, size if size is not None
                             else self.lib.retro_get_memory_size(id_))
        p = self.lib.retro_get_memory_data(id_)
        if not p or not size:
            return None
        return np.frombuffer(C.string_at(p, size), np.uint8).copy()

    def ram(self):
        """2 KiB CPU RAM."""
        return self._mem(MEM_SYSTEM_RAM, 0x800)

    def debug_chr(self):
        """8 KiB pattern tables as currently mapped (needs debug patch)."""
        return self._mem(MEM_CHR)

    def debug_nt(self):
        """4 KiB logical nametables 0-3 (needs debug patch)."""
        return self._mem(MEM_NT)

    def debug_pal(self):
        """32 bytes palette RAM (needs debug patch)."""
        return self._mem(MEM_PAL)

    def debug_oam(self):
        """256 bytes sprite RAM (needs debug patch)."""
        return self._mem(MEM_OAM)

    def debug_ppustate(self):
        """16-byte PPU state dict (needs debug patch)."""
        d = self._mem(MEM_PPUSTATE)
        if d is None:
            return None
        return {"ppu0": int(d[0]), "ppu1": int(d[1]), "ppu2": int(d[2]),
                "ppu3": int(d[3]), "x": int(d[4]),
                "t": int(d[5]) | int(d[6]) << 8,
                "v": int(d[7]) | int(d[8]) << 8,
                "scanline": int(d[9]) | int(d[10]) << 8}

    def apu_log(self, clear=True):
        """APU writes since last clear: list of (reg $00-$17, value)."""
        d = self._mem(MEM_APULOG)
        if clear:
            self.lib.retro_get_memory_data(MEM_APUCLR)
        if d is None:
            return None
        n = int(d[0]) | int(d[1]) << 8
        return [(int(d[2 + i * 2]), int(d[3 + i * 2])) for i in range(n)]

    def has_debug(self):
        """True if the core was built with fceumm_debug.patch."""
        return self._mem(MEM_CHR) is not None

    # ---- savestates ----
    def save_state(self):
        size = self.lib.retro_serialize_size()
        buf = C.create_string_buffer(size)
        if not self.lib.retro_serialize(buf, size):
            raise RuntimeError("serialize failed")
        return bytes(buf.raw)

    def load_state(self, data):
        buf = C.create_string_buffer(bytes(data), len(data))
        if not self.lib.retro_unserialize(buf, len(data)):
            raise RuntimeError("unserialize failed")

    def close(self):
        self.lib.retro_unload_game()
        self.lib.retro_deinit()
        self.frame = None
