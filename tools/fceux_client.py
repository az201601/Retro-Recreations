#!/usr/bin/env python3
"""
Python client for our headless FCEUX binary (tools/emu/fceux).

Example:
    from tools.fceux_client import FCEUX, BTN

    with FCEUX("Super Mario Bros. (Japan, USA).nes") as emu:
        emu.step(120)
        emu.screenshot("title.png")
        print(emu.palette())
"""
import os
import subprocess
import tempfile
from pathlib import Path

BTN = {
    "A": 0x01,
    "B": 0x02,
    "SELECT": 0x04,
    "START": 0x08,
    "UP": 0x10,
    "DOWN": 0x20,
    "LEFT": 0x40,
    "RIGHT": 0x80,
}

REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_ROM = REPO_ROOT / "Super Mario Bros. (Japan, USA).nes"
DEFAULT_BIN = REPO_ROOT / "tools" / "emu" / "fceux"


def buttons_to_mask(buttons) -> int:
    if isinstance(buttons, int):
        return buttons & 0xFF
    if buttons is None:
        return 0
    m = 0
    for b in buttons:
        key = b.upper()
        if key not in BTN:
            raise ValueError(f"Unknown button {b!r}; valid: {list(BTN)}")
        m |= BTN[key]
    return m


class FCEUX:
    def __init__(self, rom_path=None, binary=None, throttle=False):
        self.binary = str(binary or DEFAULT_BIN)
        if not os.path.exists(self.binary):
            raise FileNotFoundError(
                f"Headless FCEUX binary not found at {self.binary}. "
                "Run: python3 tools/src/fceux_headless/build.py"
            )
        self._tmpdir = tempfile.mkdtemp(prefix="fceux_headless_")
        home = os.path.join(self._tmpdir, "home")
        os.makedirs(home, exist_ok=True)
        cmd = [self.binary, "--headless", "--home", home]
        self._log_path = os.path.join(self._tmpdir, "stderr.log")
        self._log_file = open(self._log_path, "w+")
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=self._log_file,
            text=True,
            bufsize=1,
        )
        ready = self.proc.stdout.readline().strip()
        if not ready.startswith("READY"):
            raise RuntimeError(f"FCEUX did not become ready: {ready!r}")
        self._frame_cache_path = os.path.join(self._tmpdir, "frame_idx.bin")
        self._idx_counter = 0
        self.rom_path = None
        if rom_path is not None:
            self.load(rom_path)

    def cmd(self, s: str) -> str:
        assert self.proc.stdin and self.proc.stdout
        self.proc.stdin.write(s + "\n")
        self.proc.stdin.flush()
        line = self.proc.stdout.readline()
        if not line:
            err = ""
            try:
                self._log_file.flush()
                with open(self._log_path, "r") as lf:
                    err = lf.read()
            except Exception:
                pass
            raise RuntimeError(f"FCEUX closed stdout unexpectedly (cmd={s!r}). Stderr tail:\n{err[-3000:]}")
        line = line.rstrip("\r\n")
        if line.startswith("OK"):
            return line[3:] if len(line) > 3 else ""
        raise RuntimeError(f"Command {s!r} failed: {line}")

    # --- Core controls ---
    def load(self, rom_path=None):
        p = Path(rom_path or DEFAULT_ROM).resolve()
        self.rom_path = str(p)
        return self.cmd(f"load {p}")

    def step(self, n: int = 1):
        return self.cmd(f"step {int(n)}")

    def pad(self, buttons=0, p2=0):
        return self.cmd(f"pad {buttons_to_mask(buttons)} {buttons_to_mask(p2)}")

    def step_pad(self, n: int, buttons=0, p2=0):
        return self.cmd(f"step_pad {int(n)} {buttons_to_mask(buttons)} {buttons_to_mask(p2)}")

    def tap(self, button, hold_frames=1, settle_frames=0, p2=0):
        """Press button(s) for hold_frames then release, stepping optional settle_frames."""
        self.step_pad(hold_frames, button, p2)
        self.step_pad(settle_frames, 0, 0)

    # --- Memory & PPU ---
    def ram(self, addr: int, length: int = 1) -> bytes:
        return bytes.fromhex(self.cmd(f"ram {addr} {length}").strip())

    def ram_byte(self, addr: int) -> int:
        return self.ram(addr, 1)[0]

    def ram_u16(self, addr: int) -> int:
        b = self.ram(addr, 2)
        return b[0] | (b[1] << 8)

    def ram_write(self, addr: int, data):
        if isinstance(data, int):
            b = bytes([data & 0xFF])
        else:
            b = bytes(data)
        return self.cmd(f"ram_write {addr} {b.hex()}")

    def bus_read(self, addr: int, length: int = 1) -> bytes:
        return bytes.fromhex(self.cmd(f"bus_read {addr} {length}").strip())

    def bus_write(self, addr: int, val: int):
        return self.cmd(f"bus_write {addr} {val & 0xFF}")

    def oam(self) -> bytes:
        return bytes.fromhex(self.cmd("oam").strip())

    def shadow_oam(self) -> bytes:
        return self.ram(0x0200, 256)

    def palette(self) -> list:
        return list(bytes.fromhex(self.cmd("palette").strip()))

    def ppu_regs(self) -> bytes:
        """Returns [PPUCTRL ($2000), PPUMASK ($2001), PPUSTATUS ($2002), OAMADDR ($2003)]."""
        return bytes.fromhex(self.cmd("ppu_regs").strip())

    def pal_master(self):
        raw = bytes.fromhex(self.cmd("pal_master").strip())
        return [(raw[i], raw[i + 1], raw[i + 2]) for i in range(0, len(raw), 3)]

    def ppu_read(self, addr: int, length: int = 1) -> bytes:
        return bytes.fromhex(self.cmd(f"ppu {addr} {length}").strip())

    def ppu_save(self, addr: int, length: int, out_path):
        Path(out_path).parent.mkdir(parents=True, exist_ok=True)
        return self.cmd(f"ppu_file {addr} {length} {out_path}")

    def dump_prg(self, out_path):
        Path(out_path).parent.mkdir(parents=True, exist_ok=True)
        return self.cmd(f"prg_file {out_path}")

    def frame_indices(self):
        """Return 256x240 list-of-lists (or numpy array if available) of raw NES palette indices."""
        self.cmd(f"frame_idx {self._frame_cache_path}")
        data = Path(self._frame_cache_path).read_bytes()
        try:
            import numpy as np
            return np.frombuffer(data, dtype=np.uint8).reshape((240, 256))
        except ImportError:
            return [list(data[y * 256:(y + 1) * 256]) for y in range(240)]

    def screenshot(self, path, scale: int = 1):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        if scale == 1:
            return self.cmd(f"screenshot {path}")
        tmp = os.path.join(self._tmpdir, f"raw_{self._idx_counter}.png")
        self._idx_counter += 1
        self.cmd(f"screenshot {tmp}")
        from PIL import Image
        im = Image.open(tmp)
        im.resize((im.width * scale, im.height * scale), Image.NEAREST).save(path)
        return None

    # --- State, rendering & audio ---
    def save_state(self, path):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        return self.cmd(f"save {path}")

    def load_state(self, path):
        return self.cmd(f"loadstate {path}")

    def reset(self):
        return self.cmd("reset")

    def power(self):
        return self.cmd("power")

    def render_planes(self, bg=True, spr=True):
        return self.cmd(f"render {1 if bg else 0} {1 if spr else 0}")

    def audio_clear(self):
        return self.cmd("audio_clear")

    def audio_save(self, path):
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        return self.cmd(f"audio_save {path}")

    def close(self):
        if self.proc.poll() is None:
            try:
                self.proc.stdin.write("quit\n")
                self.proc.stdin.flush()
                self.proc.wait(timeout=5)
            except Exception:
                self.proc.kill()
                try:
                    self.proc.wait(timeout=5)
                except Exception:
                    pass
        for stream in (self.proc.stdin, self.proc.stdout):
            try:
                if stream:
                    stream.close()
            except Exception:
                pass
        try:
            self._log_file.close()
        except Exception:
            pass

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        self.close()
