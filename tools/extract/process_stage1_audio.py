#!/usr/bin/env python3
"""Extract the Scene 1 intro audio from matched FCEUX WAV captures.

Usage:
    python3 process_stage1_audio.py <capture_dir> <output_dir>

<capture_dir> must contain:
    intro_raw.wav       capture with the final character-select A press
    intro.log           log from capture_stage1_audio.lua in intro mode
    baseline_raw.wav    matched capture without the A press
    baseline.log        log from capture_stage1_audio.lua in baseline mode

The output is a 44100 Hz mono 16-bit WAV aligned to intro frame 0. It contains
only the ROM's intro music/SFX: the old character-select tail and gameplay
audio are excluded. Raw WAVs and logs are not needed in the repository.
"""

import re
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
FPS = 60.0988118623
INTRO_FRAME_OFFSET = 139
GAMEPLAY_FRAME_OFFSET = 958
MIN_SILENCE_FRAMES = 5


def load_wav(path):
    with wave.open(str(path), "rb") as wav:
        if (wav.getframerate(), wav.getnchannels(), wav.getsampwidth()) != (SR, 1, 2):
            raise ValueError(f"{path} must be 44100 Hz mono 16-bit PCM")
        data = np.frombuffer(wav.readframes(wav.getnframes()), dtype="<i2")
    return data.astype(np.int32)


def save_wav(path, data):
    data = np.clip(data, -32768, 32767).astype(np.int16)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(data.tobytes())


def landmark(path, name):
    match = re.search(rf"^{name}(?: frame=|=)(\d+)$", path.read_text(), re.MULTILINE)
    if not match:
        raise ValueError(f"{path} has no {name} landmark")
    return int(match.group(1))


def frame_sample(frame):
    return int(round(frame * SR / FPS))


def silent_runs(data, start, end):
    """Return near-silent runs of at least five NTSC frames."""
    minimum = int(round(MIN_SILENCE_FRAMES * SR / FPS))
    quiet = np.abs(data[start:end]) <= 1
    runs = []
    run_start = None
    for index, is_quiet in enumerate(quiet):
        if is_quiet and run_start is None:
            run_start = index
        if run_start is not None and (not is_quiet or index == len(quiet) - 1):
            run_end = index if not is_quiet else index + 1
            if run_end - run_start >= minimum:
                runs.append((start + run_start, start + run_end))
            run_start = None
    return runs


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    workdir = Path(sys.argv[1])
    outdir = Path(sys.argv[2])
    outdir.mkdir(parents=True, exist_ok=True)

    intro = load_wav(workdir / "intro_raw.wav")
    baseline = load_wav(workdir / "baseline_raw.wav")
    a_frame = landmark(workdir / "intro.log", "A_PRESS")
    baseline_frame = landmark(workdir / "baseline.log", "BASELINE_FRAME")
    if a_frame != baseline_frame:
        raise ValueError("intro and baseline A-press landmarks do not match")

    # The two emulation runs must be identical until the button press. This
    # guards against accidentally subtracting or trimming misaligned audio.
    press_sample = frame_sample(a_frame)
    if not np.array_equal(intro[:press_sample], baseline[:press_sample]):
        raise ValueError("intro and baseline captures differ before the A press")

    intro_start = frame_sample(a_frame + INTRO_FRAME_OFFSET)
    visual_gameplay = frame_sample(a_frame + GAMEPLAY_FRAME_OFFSET)
    if visual_gameplay > len(intro):
        raise ValueError("capture ends before the intro timeline")

    # The ROM has two long silent gaps in this interval: one after the old
    # character-select tail and before the intro music, and one after the intro
    # tail and before gameplay audio. Their ends are the exact audio boundaries.
    runs = silent_runs(intro, intro_start, visual_gameplay)
    if len(runs) != 2:
        raise ValueError(f"expected two long silent gaps, found {len(runs)}")
    intro_onset = runs[0][1]
    gameplay_onset = runs[-1][1]
    if not intro_start < intro_onset < gameplay_onset <= visual_gameplay:
        raise ValueError("could not identify ordered intro audio boundaries")
    if gameplay_onset < frame_sample(a_frame + GAMEPLAY_FRAME_OFFSET - 2):
        raise ValueError("last silent gap is too early to be gameplay audio")

    # Preserve the full 819-frame intro timeline, including its leading silence.
    # Zero the old-music prefix and everything from the gameplay onset onward;
    # copy the actual intro mix between those boundaries without gain changes.
    output = np.zeros(visual_gameplay - intro_start, dtype=np.int32)
    output[intro_onset - intro_start:gameplay_onset - intro_start] = \
        intro[intro_onset:gameplay_onset]

    output_path = outdir / "snd_stage1_intro.wav"
    save_wav(output_path, output)
    print(f"A press frame: {a_frame}")
    print(f"Intro frame 0: emulator frame {a_frame + INTRO_FRAME_OFFSET}")
    print(f"Intro audio onset: sample {intro_onset} "
          f"(emulator frame {intro_onset * FPS / SR:.3f})")
    print(f"Gameplay audio excluded from: sample {gameplay_onset} "
          f"(emulator frame {gameplay_onset * FPS / SR:.3f})")
    print(f"{output_path.name}: {len(output)} samples, "
          f"{len(output) / SR:.4f} s, peak {np.abs(output).max():.0f}")


if __name__ == "__main__":
    main()
