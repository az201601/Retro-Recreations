#!/usr/bin/env python3
"""
Isolate the title-screen cursor movement sound effect from an FCEUX WAV capture.

Usage:
    python3 extract_cursor_sfx.py cursor_full.wav ../../assets/audio/title

Input:
    cursor_full.wav   -- 44100 Hz mono 16-bit PCM recorded by FCEUX
                         while capture_cursor_sfx.lua ran (see README.md).
    cursor_sfx.log    -- optional, contains "sfx_frame=<emu.framecount()>".

Method:
    NTSC frame length = 44100 / 60.0988 = 733.80 samples at 44.1 kHz.
    Around the logged START frame, find the first/last samples above threshold
    (>25 of 32767; the title screen is otherwise digital silence), then crop
    with 5 ms padding. No gain/resampling is applied: the original FCEUX APU
    amplitude is preserved so relative loudness against later music is intact.
    A short 5 ms fade at both edges prevents any click on loop/play.

Output:
    snd_menu_move.wav  -- 44100 Hz, mono, 16-bit PCM (GMS 1.4 compatible)
"""

import os
import sys
import wave
import numpy as np

SAMPLE_RATE = 44100
NTSC_FPS = 60.0988118623
SPF = SAMPLE_RATE / NTSC_FPS  # 733.7997 samples per NES frame
THRESHOLD = 25
PAD_SAMPLES = int(SAMPLE_RATE * 0.005)  # 5 ms
FADE_SAMPLES = int(SAMPLE_RATE * 0.005)  # 5 ms


def read_wav(path):
    with wave.open(path, "rb") as w:
        assert w.getnchannels() == 1, "Expected mono WAV"
        assert w.getsampwidth() == 2, "Expected 16-bit PCM WAV"
        sr = w.getframerate()
        data = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64)
    assert sr == SAMPLE_RATE, f"Expected {SAMPLE_RATE} Hz, got {sr}"
    return data


def write_wav(path, data):
    pcm = np.clip(np.rint(data), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(pcm.tobytes())


def main():
    wav_path = sys.argv[1] if len(sys.argv) > 1 else "cursor_full.wav"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "../../assets/audio/title"
    os.makedirs(outdir, exist_ok=True)

    data = read_wav(wav_path)

    sfx_frame = None
    if os.path.isfile("cursor_sfx.log"):
        for line in open("cursor_sfx.log"):
            if line.startswith("sfx_frame="):
                sfx_frame = int(line.strip().split("=")[1])
    if sfx_frame is None:
        # Fallback: title settles at frame 267, +30 frames of silence = 297
        sfx_frame = 297
    print(f"START press logged at NES frame {sfx_frame}")

    # Search a window starting slightly before the logged frame and ending
    # before the next input / character-select transition.
    lo = max(0, int((sfx_frame - 2) * SPF))
    hi = min(len(data), int((sfx_frame + 60) * SPF))
    window = data[lo:hi]
    active = np.where(np.abs(window) > THRESHOLD)[0]
    assert len(active) > 100, "No sound found near the START frame"
    start = max(0, lo + int(active[0]) - PAD_SAMPLES)
    end = min(len(data), lo + int(active[-1]) + PAD_SAMPLES)

    sfx = data[start:end].copy()

    # Gentle 5 ms edge fades (preserves the body of the sound exactly)
    nf = min(FADE_SAMPLES, len(sfx) // 4)
    if nf > 1:
        sfx[:nf] *= np.linspace(0.0, 1.0, nf)
        sfx[-nf:] *= np.linspace(1.0, 0.0, nf)

    out = os.path.join(outdir, "snd_menu_move.wav")
    write_wav(out, sfx)
    print(f"Wrote {out}: {len(sfx)} samples = {len(sfx) / SAMPLE_RATE:.4f} s, "
          f"peak={np.abs(sfx).max():.0f}, rms={np.sqrt(np.mean(sfx**2)):.0f}")
    print(f"  source range: samples {start}..{end} "
          f"({start / SAMPLE_RATE:.3f}..{end / SAMPLE_RATE:.3f} s)")


if __name__ == "__main__":
    main()
