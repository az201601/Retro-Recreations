#!/usr/bin/env python3
"""
Isolate the title-screen cursor movement and confirm sound effects from an
FCEUX WAV capture.

Usage:
    python3 extract_cursor_sfx.py title_sfx_raw.wav ../../assets/audio/title

Input:
    title_sfx_raw.wav  -- 44100 Hz mono 16-bit PCM recorded by FCEUX while
                          capture_cursor_sfx.lua ran (see README.md).
    title_sfx.log      -- contains "cursor_frame=", "cursor2_frame=" and
                          "confirm_frame=" from emu.framecount().

Method:
    NTSC frame length = 44100 / 60.0988 = 733.80 samples at 44.1 kHz.
    Around each logged button frame, find the first/last samples above threshold
    (>25 of 32767; the title screen is otherwise digital silence), then crop
    with 5 ms padding. No gain/resampling is applied: original FCEUX APU
    amplitude is preserved so relative loudness against later music is intact.
    A short 5 ms fade at both edges prevents any click on play.

Output:
    snd_menu_move.wav    -- SELECT: cursor movement chirp (~0.45 s)
    snd_menu_confirm.wav -- START:  confirm chirp (~0.89 s)
    Both 44100 Hz, mono, 16-bit PCM (GMS 1.4 compatible).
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


def extract(data, frame, window_frames, outpath):
    lo = max(0, int((frame - 2) * SPF))
    hi = min(len(data), int((frame + window_frames) * SPF))
    window = data[lo:hi]
    active = np.where(np.abs(window) > THRESHOLD)[0]
    assert len(active) > 100, f"No sound found near frame {frame}"
    start = max(0, lo + int(active[0]) - PAD_SAMPLES)
    end = min(len(data), lo + int(active[-1]) + PAD_SAMPLES)

    sfx = data[start:end].copy()
    nf = min(FADE_SAMPLES, len(sfx) // 4)
    if nf > 1:
        sfx[:nf] *= np.linspace(0.0, 1.0, nf)
        sfx[-nf:] *= np.linspace(1.0, 0.0, nf)

    write_wav(outpath, sfx)
    print(f"Wrote {outpath}: {len(sfx)} samples = {len(sfx) / SAMPLE_RATE:.4f} s, "
          f"peak={np.abs(sfx).max():.0f}, rms={np.sqrt(np.mean(sfx**2)):.0f} "
          f"(source samples {start}..{end})")
    return sfx


def main():
    wav_path = sys.argv[1] if len(sys.argv) > 1 else "title_sfx_raw.wav"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "../../assets/audio/title"
    os.makedirs(outdir, exist_ok=True)

    data = read_wav(wav_path)
    frames = {}
    if os.path.isfile("title_sfx.log"):
        for line in open("title_sfx.log"):
            if "=" in line:
                k, v = line.strip().split("=")
                frames[k] = int(v)
    cursor_frame = frames.get("cursor_frame", 297)
    confirm_frame = frames.get("confirm_frame", cursor_frame + 120)

    print(f"SELECT (cursor move) at frame {cursor_frame}; "
          f"START (confirm) at frame {confirm_frame}")
    extract(data, cursor_frame, 45, os.path.join(outdir, "snd_menu_move.wav"))
    extract(data, confirm_frame, 60, os.path.join(outdir, "snd_menu_confirm.wav"))


if __name__ == "__main__":
    main()
