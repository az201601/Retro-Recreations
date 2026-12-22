#!/usr/bin/env python3
"""
Extract the EXACT Super Mario Bros. (NES) title screen as transferable,
vision-free data: a tile atlas + 30x32 nametable (tile index map) + exact palette.

Strategy: capture frame 90 (the live title) from the headless FCEUX libretro core,
then segment it into 8x8 cells and cluster identical cells into unique tiles.
The FCEUX libretro core does NOT expose pattern-table / palette RAM via
retro_get_memory_*, and its VIDEO_RAM nametable does not align to the rendered
frame under any CHR-bank/shift/decode-variant we tested -- so we derive the
nametable directly from the frame instead. This is pixel-exact by construction.

Outputs (under assets/title/):
  palette.json     - list of [r,g,b], exactly the colors used
  tiles.json       - list of tiles; each tile is 64 palette indices (8x8 row-major)
  nametable.json   - 30x32 list of tile ids (the nametable)
  atlas.png        - the unique tiles packed into a sheet (1x, 8px per tile)
  title_render.png - reconstruction from tiles+map (sanity; must equal captured)
  layout.txt       - human-readable summary

Round-trip is asserted: reconstruction diff vs captured frame must be 0.
"""
import ctypes as C
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CORE = ROOT / "tools/emu/fceux/fceux_libretro.so"
ROM = ROOT / "Super Mario Bros. (Japan, USA).nes"
OUT = ROOT / "assets/title"
W, H, NC, NR = 256, 240, 32, 30
TITLE_FRAME = 90

# palette color used for "removed" cells (copyright strip) -- not applied here,
# but documented for the GMS side.
REMOVED_MARKER = -1


class GameInfo(C.Structure):
    _fields_ = [("path", C.c_char_p), ("data", C.c_void_p),
                ("size", C.c_size_t), ("meta", C.c_char_p)]


def capture_frame():
    core = C.CDLL(str(CORE))
    env_t = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
    video_t = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
    sample_t = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
    batch_t = C.CFUNCTYPE(C.c_size_t, C.POINTER(C.c_int16), C.c_size_t)
    poll_t = C.CFUNCTYPE(None)
    input_t = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)
    captured = {}
    seen = [0]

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
        idx = seen[0]
        seen[0] += 1
        if data and idx == TITLE_FRAME:
            raw = C.string_at(data, pitch * h)
            rgb = np.zeros((h, w, 3), dtype=np.uint8)
            for y in range(h):
                for x in range(w):
                    pix = int.from_bytes(raw[y * pitch + x * 4:y * pitch + x * 4 + 4], "little")
                    rgb[y, x] = ((pix >> 16) & 255, (pix >> 8) & 255, pix & 255)
            captured[TITLE_FRAME] = rgb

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
        ("retro_set_environment", env_t, env), ("retro_set_video_refresh", video_t, video),
        ("retro_set_audio_sample", sample_t, sample), ("retro_set_audio_sample_batch", batch_t, batch),
        ("retro_set_input_poll", poll_t, poll), ("retro_set_input_state", input_t, input_state),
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
    game = GameInfo(str(ROM.resolve()).encode(), None, 0, None)
    if not core.retro_load_game(C.byref(game)):
        raise RuntimeError("retro_load_game failed")
    for _ in range(TITLE_FRAME + 5):
        core.retro_run()
    frame = captured[TITLE_FRAME]
    core.retro_unload_game()
    core.retro_deinit()
    return frame


def extract(frame):
    # 1) exact palette: unique RGB colors in the frame
    flat = frame.reshape(-1, 3)
    vals, counts = np.unique(flat, axis=0, return_counts=True)
    palette = [list(map(int, v)) for v in vals]
    pindex = {tuple(map(int, v)): i for i, v in enumerate(vals)}
    print(f"palette: {len(palette)} colors, counts={list(map(int, counts))}")

    # 2) per-pixel palette index
    pid = np.zeros((H, W), dtype=np.int32)
    for y in range(H):
        for x in range(W):
            pid[y, x] = pindex[tuple(int(frame[y, x, k]) for k in range(3))]

    # 3) cluster 8x8 cells into unique tiles by their pid pattern
    tile_of_pattern = {}
    tiles = []          # list of np.array(8,8) palette indices
    nametable = np.zeros((NR, NC), dtype=np.int32)
    for r in range(NR):
        for c in range(NC):
            pat = tuple(int(pid[r * 8 + y, c * 8 + x]) for y in range(8) for x in range(8))
            if pat in tile_of_pattern:
                nametable[r, c] = tile_of_pattern[pat]
            else:
                tid = len(tiles)
                tile_of_pattern[pat] = tid
                tiles.append(np.array(pat, dtype=np.int32).reshape(8, 8))
                nametable[r, c] = tid

    print(f"unique tiles: {len(tiles)} (out of {NR*NC} cells)")
    return palette, tiles, nametable


def reconstruct(palette, tiles, nametable):
    pal = np.array(palette, dtype=np.uint8)
    out = np.zeros((H, W, 3), dtype=np.uint8)
    for r in range(NR):
        for c in range(NC):
            t = tiles[nametable[r, c]]
            out[r * 8:r * 8 + 8, c * 8:c * 8 + 8] = pal[t]
    return out


def write_outputs(palette, tiles, nametable):
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "palette.json").write_text(json.dumps(palette))
    # store as list of tiles, each a flat 64-length list (8x8 row-major palette indices)
    tiles_flat = [list(map(int, tiles[i].reshape(-1))) for i in range(len(tiles))]
    (OUT / "tiles.json").write_text(json.dumps(tiles_flat))
    (OUT / "nametable.json").write_text(json.dumps([[int(v) for v in row] for row in nametable]))

    # atlas PNG: pack unique tiles, 1x scale, into a near-square grid
    n = len(tiles)
    cols = int(np.ceil(np.sqrt(n)))
    rows = int(np.ceil(n / cols))
    atlas = np.zeros((rows * 8, cols * 8, 3), dtype=np.uint8)
    pal = np.array(palette, dtype=np.uint8)
    for i, t in enumerate(tiles):
        rr, cc = divmod(i, cols)
        atlas[rr * 8:rr * 8 + 8, cc * 8:cc * 8 + 8] = pal[t]
    Image.fromarray(atlas).save(OUT / "atlas.png")

    # layout.txt
    # identify non-background tile rows (a row is "text/art" if it has non-bg tiles)
    bg_tile = int(np.argmax([int((tiles[i] == 0).all()) for i in range(len(tiles))]))
    lines = []
    lines.append("SMB TITLE SCREEN -- extracted nametable + palette")
    lines.append(f"frame={TITLE_FRAME}  grid={NC}x{NR}  tiles={len(tiles)}  palette={len(palette)}")
    lines.append(f"background tile id={bg_tile}")
    lines.append("")
    lines.append("Non-background cells (col range per row), 0-indexed from top:")
    for r in range(NR):
        cols_with_art = [c for c in range(NC) if nametable[r, c] != bg_tile]
        if cols_with_art:
            lines.append(f"  row {r:2d} (y={r*8:3d}): cols {min(cols_with_art)}-{max(cols_with_art)} "
                         f"(n={len(cols_with_art)})")
    (OUT / "layout.txt").write_text("\n".join(lines))
    return bg_tile


def main():
    print(f"Capturing SMB title (frame {TITLE_FRAME})...")
    frame = capture_frame()
    print(f"captured {frame.shape}, unique colors {len(np.unique(frame.reshape(-1,3),axis=0))}")
    palette, tiles, nametable = extract(frame)
    recon = reconstruct(palette, tiles, nametable)
    maxdiff = int(np.abs(recon.astype(int) - frame.astype(int)).sum())
    print(f"ROUND-TRIP diff vs captured: {maxdiff} (must be 0)")
    assert maxdiff == 0, "round-trip mismatch -- extraction not exact"
    Image.fromarray(frame).save(OUT / "title_captured.png")
    Image.fromarray(recon).save(OUT / "title_render.png")
    bg = write_outputs(palette, tiles, nametable)
    print(f"Wrote {OUT}/{{palette.json, tiles.json, nametable.json, atlas.png, layout.txt, title_render.png}}")
    print(f"Background tile id = {bg}")


if __name__ == "__main__":
    main()
