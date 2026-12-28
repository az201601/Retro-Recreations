#!/usr/bin/env python3
"""Run a ROM headlessly and dump per-frame state + audio.

    python3 dump_runtime.py --rom game.nes --frames 600 --out out/game/runtime
    python3 dump_runtime.py --rom game.nes --frames 1200 --inputs "60-61:START" --out out/x
    python3 dump_runtime.py --rom game.nes --frames 600 --out out/x --no-ppu --png-every 30

Output layout:
    meta.json        run parameters, fps, sample rate, input echo
    audio.wav        full mix, 48 kHz stereo (length = frames run)
    apu.jsonl        APU register writes, one JSON object per frame that had any
                     (reg = address - $4000, so $00-$17)
    frames.npy       (n,240,256,3) uint8 screenshots (default every frame;
                     --png-every K writes frames/frame_NNNNNN.png every K frames
                     instead for part of the run... see --frames-mode)
    ppu/ppu_NNNNNN.npz  per dumped frame: chr (8K), nt (4K logical),
                     pal (32B), oam (256B), ram (2K), ppustate (JSON)

--ppu-every K dumps PPU state every K frames (default 1). PPU dumps need
the debug patch (install.sh builds it in); without it only frames/audio
are captured.
"""
import argparse
import json
import os

import numpy as np

from fceux_headless import Fceux
from input_script import expand


def main():
    ap = argparse.ArgumentParser(description="Headless runtime dump.")
    ap.add_argument("--rom", required=True)
    ap.add_argument("--frames", type=int, required=True)
    ap.add_argument("--inputs", default="", help='e.g. "60-61:START, 120:A" (P1)')
    ap.add_argument("--inputs2", default="", help="same for P2")
    ap.add_argument("--out", required=True)
    ap.add_argument("--no-ppu", action="store_true", help="skip PPU/RAM dumps")
    ap.add_argument("--ppu-every", type=int, default=1)
    ap.add_argument("--frames-mode", default="npy", choices=["npy", "png", "none"],
                    help="npy = one frames.npy stack; png = frames/*.png")
    ap.add_argument("--png-every", type=int, default=1,
                    help="with --frames-mode png, save every Kth frame")
    ap.add_argument("--apu", dest="dump_apu", action="store_true", default=True)
    ap.add_argument("--no-apu", dest="dump_apu", action="store_false")
    ap.add_argument("--option", action="append", default=[],
                    help="core option override KEY=VALUE (repeatable)")
    a = ap.parse_args()
    if a.frames <= 0:
        raise SystemExit("--frames must be > 0")

    os.makedirs(a.out, exist_ok=True)
    p1 = expand(a.inputs, a.frames)
    p2 = expand(a.inputs2, a.frames)
    options = dict(o.split("=", 1) for o in a.option)

    emu = Fceux(a.rom, options=options)
    has_debug = emu.has_debug()
    do_ppu = not a.no_ppu and has_debug
    if a.no_ppu:
        pass
    elif not has_debug:
        print("note: core has no debug patch; PPU dumps disabled "
              "(rebuild with install.sh)")
    if do_ppu:
        os.makedirs(os.path.join(a.out, "ppu"), exist_ok=True)
    pngdir = None
    if a.frames_mode == "png":
        pngdir = os.path.join(a.out, "frames")
        os.makedirs(pngdir, exist_ok=True)

    frames = []
    ppu_frames = []
    apuf = open(os.path.join(a.out, "apu.jsonl"), "w") if a.dump_apu else None
    emu.apu_log()  # clear boot log
    for f in range(a.frames):
        emu.step(p1[f], p2[f])
        if a.frames_mode == "npy":
            frames.append(emu.frame)
        elif pngdir is not None and f % a.png_every == 0:
            emu.save_frame_png(os.path.join(pngdir, "frame_%06d.png" % f))
        if do_ppu and f % a.ppu_every == 0:
            np.savez_compressed(
                os.path.join(a.out, "ppu", "ppu_%06d.npz" % f),
                chr=emu.debug_chr(), nt=emu.debug_nt(), pal=emu.debug_pal(),
                oam=emu.debug_oam(), ram=emu.ram(),
                ppustate=json.dumps(emu.debug_ppustate()))
            ppu_frames.append(f)
        if apuf is not None:
            ev = emu.apu_log()
            if ev:
                apuf.write(json.dumps(
                    {"frame": f, "writes": [[r, v] for r, v in ev]}) + "\n")
        if (f + 1) % 600 == 0:
            print("... frame %d/%d" % (f + 1, a.frames))
    if apuf is not None:
        apuf.close()

    audio = emu.take_audio()
    emu.save_audio_wav(os.path.join(a.out, "audio.wav"), audio)
    if a.frames_mode == "npy" and frames:
        np.save(os.path.join(a.out, "frames.npy"), np.array(frames))

    meta = {"rom": os.path.basename(a.rom), "frames": a.frames,
            "inputs": a.inputs, "inputs2": a.inputs2,
            "options": options, "fps": emu.fps,
            "sample_rate": emu.sample_rate,
            "audio_samples": len(audio),
            "frame_shape": list(frames[0].shape) if frames else None,
            "dump_ppu": do_ppu, "ppu_every": a.ppu_every,
            "ppu_frames": ppu_frames, "dump_apu": a.dump_apu,
            "frame_mode": a.frames_mode}
    json.dump(meta, open(os.path.join(a.out, "meta.json"), "w"), indent=1)
    emu.close()
    print("frames=%d audio=%d samples ppu_dumps=%d -> %s"
          % (a.frames, len(audio), len(ppu_frames), a.out))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
