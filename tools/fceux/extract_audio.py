#!/usr/bin/env python3
"""Record audio from a ROM headlessly: full mix, per-channel stems, APU log.

    # full mix of the first 10 seconds (no input)
    python3 extract_audio.py --rom game.nes --frames 600 --out out/game/audio
    # ... plus one WAV per APU channel (5 extra runs, same inputs)
    python3 extract_audio.py --rom game.nes --frames 3600 --inputs "60-61:START" \\
        --out out/game/audio --stems
    # ... plus the APU register-write log for note-level analysis
    python3 extract_audio.py --rom game.nes --frames 600 --out out/x --apu-log

Stems work by disabling channels through the core options (fceumm_apu_1..5:
square 1, square 2, triangle, noise, DMC) and re-running with identical
input, so every stem lines up sample-for-sample with the mix. Runs are
deterministic for a given core build + ROM + inputs.

WAVs are 48 kHz stereo. --retime-60 resamples each frame's worth of audio
to exactly 800 samples (for 60.000 fps consumers like GameMaker; the NES
runs at 60.099 fps, so raw audio drifts ~0.17%% against a 60 fps clock).
"""
import argparse
import json
import os
import wave

import numpy as np

from fceux_headless import Fceux
from input_script import expand

CHANNELS = (("sq1", "fceumm_apu_1"), ("sq2", "fceumm_apu_2"),
            ("tri", "fceumm_apu_3"), ("noise", "fceumm_apu_4"),
            ("dmc", "fceumm_apu_5"))


def record(rom, frames, p1, p2, options):
    emu = Fceux(rom, options=options)
    emu.apu_log()
    apu = []
    for f in range(frames):
        emu.step(p1[f], p2[f])
    audio = emu.take_audio()
    rate = emu.sample_rate
    emu.close()
    return audio, rate


def record_with_apu(rom, frames, p1, p2, options):
    emu = Fceux(rom, options=options)
    emu.apu_log()
    apu = []
    for f in range(frames):
        emu.step(p1[f], p2[f])
        ev = emu.apu_log()
        if ev:
            apu.append({"frame": f, "writes": [[r, v] for r, v in ev]})
    audio = emu.take_audio()
    rate = emu.sample_rate
    emu.close()
    return audio, rate, apu


def write_wav(path, audio, rate):
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(int(rate))
        w.writeframes(np.ascontiguousarray(audio).tobytes())


def retime_to_60(audio, frames):
    """Stretch raw audio so each NES frame is exactly 800 samples @48kHz."""
    want = frames * 800
    if len(audio) == 0:
        return np.zeros((want, 2), np.int16)
    src = np.arange(len(audio))
    dst = np.linspace(0, len(audio) - 1, want)
    out = np.stack([np.interp(dst, src, audio[:, c].astype(np.float32))
                    for c in range(2)], axis=1)
    return np.clip(out.round(), -32768, 32767).astype(np.int16)


def main():
    ap = argparse.ArgumentParser(description="Record ROM audio headlessly.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--frames", type=int, required=True)
    ap.add_argument("--inputs", default="")
    ap.add_argument("--inputs2", default="")
    ap.add_argument("--out", required=True)
    ap.add_argument("--stems", action="store_true",
                    help="also record one WAV per APU channel")
    ap.add_argument("--apu-log", action="store_true",
                    help="also dump the APU register-write log")
    ap.add_argument("--retime-60", action="store_true",
                    help="also write *_60fps.wav retimed to 800 samples/frame")
    ap.add_argument("--option", action="append", default=[])
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    p1 = expand(a.inputs, a.frames)
    p2 = expand(a.inputs2, a.frames)
    options = dict(o.split("=", 1) for o in a.option)

    manifest = {"rom": os.path.basename(a.rom), "frames": a.frames,
                "inputs": a.inputs, "files": []}

    def save(name, audio, rate):
        p = os.path.join(a.out, name + ".wav")
        write_wav(p, audio, rate)
        manifest["files"].append(os.path.basename(p))
        peak = int(abs(audio).max()) if len(audio) else 0
        print("%s: %d samples, peak %d" % (name, len(audio), peak))
        if a.retime_60:
            rt = retime_to_60(audio, a.frames)
            pr = os.path.join(a.out, name + "_60fps.wav")
            write_wav(pr, rt, rate)
            manifest["files"].append(os.path.basename(pr))

    if a.apu_log:
        audio, rate, apu = record_with_apu(a.rom, a.frames, p1, p2, options)
        json.dump(apu, open(os.path.join(a.out, "apu_log.json"), "w"))
        manifest["files"].append("apu_log.json")
        print("apu events: %d frames with writes" % len(apu))
    else:
        audio, rate = record(a.rom, a.frames, p1, p2, options)
    manifest["sample_rate"] = rate
    save("mix", audio, rate)

    if a.stems:
        for name, key in CHANNELS:
            opts = dict(options)
            for _, k2 in CHANNELS:
                opts[k2] = "enabled" if k2 == key else "disabled"
            stem, _ = record(a.rom, a.frames, p1, p2, opts)
            save("stem_" + name, stem, rate)

    json.dump(manifest, open(os.path.join(a.out, "audio.json"), "w"), indent=1)
    print("wrote %s" % a.out)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
