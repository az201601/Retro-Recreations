#!/usr/bin/env python3
"""
Extract character-select audio from FCEUX --soundrecord captures.

Usage:
    python3 extract_char_select_audio.py <workdir> <outdir>

<workdir> must contain:
    cs_base.wav     baseline: title -> char select, no further input
    cs_move.wav     same, but D-pad pressed at frame 600
    cs_confirm.wav  same, but A pressed at frame 600

The emulation is deterministic, so (move - base) and (confirm - base)
isolate the SFX (music cancels). The first ~0.25 s after the press is
dominated by the SFX; later samples include music-state divergence and
are discarded.

Outputs (44100 Hz mono 16-bit PCM, no gain change):
    bgm_char_select.wav   exact 448-frame (7.4544 s) music loop from baseline
    snd_char_move.wav     D-pad cursor SFX (~0.25 s)
    snd_char_confirm.wav  A confirm SFX (~0.40 s)
"""

import os
import sys
import wave
import numpy as np

SR = 44100
FPS = 60.0988118623
PRESS_FRAME = 600
MUSIC_ONSET_SAMPLE = 315584  # measured: first music sample after title silence
BGM_LOOP_FRAMES = 448        # measured NES music loop: 448 NTSC frames = 7.4544 s


def load_wav(path):
    w = wave.open(path, "rb")
    assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2
    d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64)
    w.close()
    return d


def save_wav(path, data):
    data = np.clip(np.round(data), -32768, 32767).astype(np.int16)
    w = wave.open(path, "wb")
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes(data.tobytes())
    w.close()
    print(f"{os.path.basename(path):22s} {len(data):7d} samples "
          f"{len(data)/SR:.4f} s  peak {np.abs(data).max():.0f}")


def fade_edges(x, fade_ms=5):
    n = int(SR * fade_ms / 1000)
    if len(x) > 2 * n:
        ramp = np.linspace(0, 1, n)
        x[:n] *= ramp
        x[-n:] *= ramp[::-1]
    return x


def main():
    workdir = sys.argv[1] if len(sys.argv) > 1 else "/home/user/tools/work"
    outdir = sys.argv[2] if len(sys.argv) > 2 else "assets/audio/char_select"
    os.makedirs(outdir, exist_ok=True)

    base = load_wav(os.path.join(workdir, "cs_base.wav"))
    move = load_wav(os.path.join(workdir, "cs_move.wav"))
    conf = load_wav(os.path.join(workdir, "cs_confirm.wav"))

    # --- BGM: exact 448-frame NES loop, starting at the music onset ---
    # 448 frames at 60.0988118623 fps = 328739 samples = 7.4544 s.
    # APU write logging shows the first music writes at frame 430; the
    # repeating sequence at frame 431 matches frame 879 (431 + 448), and
    # continues every 448 frames thereafter. No edge fades: the attack at
    # sample 0 is the real start of the loop, so fading would smear the seam.
    bgm_samples = int(round(BGM_LOOP_FRAMES * SR / FPS))
    bgm = base[MUSIC_ONSET_SAMPLE:MUSIC_ONSET_SAMPLE + bgm_samples].copy()
    save_wav(os.path.join(outdir, "bgm_char_select.wav"), bgm)

    # --- SFX by subtraction ---
    ps = int(PRESS_FRAME * SR / FPS)
    n = min(len(base), len(move), len(conf))
    d_move = move[:n] - base[:n]
    d_conf = conf[:n] - base[:n]

    sfx_move = fade_edges(d_move[ps:ps + int(0.25 * SR)].copy())
    save_wav(os.path.join(outdir, "snd_char_move.wav"), sfx_move)

    sfx_conf = fade_edges(d_conf[ps:ps + int(0.40 * SR)].copy())
    save_wav(os.path.join(outdir, "snd_char_confirm.wav"), sfx_conf)

    print("Done ->", outdir)


if __name__ == "__main__":
    main()
