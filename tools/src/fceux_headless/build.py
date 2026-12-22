#!/usr/bin/env python3
"""
Reproducible build script for headless FCEUX (FCEUX v2.6.6 core + headless frontend).

Why a custom headless frontend on top of official FCEUX core?
  - Modern FCEUX's GUI frontend depends on Qt5/Qt6 + OpenGL + minizip, which cannot
    be installed in sandboxes where Debian apt mirrors are blocked.
  - This builds the exact official FCEUX NES emulation core (same CPU/PPU/APU code)
    with Lua not required, linking only system libz.so.1 (runtime) and pthread/dl.
  - Resulting binary runs 100% headless (no X server, no Xvfb, no SDL needed) and
    exposes RAM, PPU/OAM/palette memory, exact joypad input, PNG screenshots,
    palette-index framebuffers, save states, and raw PCM audio.

Usage:
    python3 tools/src/fceux_headless/build.py

Outputs:
    tools/emu/fceux   (headless binary; also symlinked/copied to /usr/local/bin/fceux)
"""
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[3]
SRC_DIR = Path(__file__).resolve().parent
FCEUX_TARBALL = Path(os.environ.get("FCEUX_TARBALL", str(SRC_DIR.parent / "fceux-v2.6.6-src.tar.xz")))
FCEUX_SRC = Path(os.environ.get("FCEUX_SRC", "/tmp/src/fceux"))
FCEUX_TAG = os.environ.get("FCEUX_TAG", "v2.6.6")
FCEUX_REPO = "https://github.com/TASEmulators/fceux.git"

BUILD_DIR = Path(os.environ.get("FCEUX_BUILD_DIR", "/tmp/fceux-headless-build"))
SHIM_DIR = SRC_DIR / "shim"
OUT_BIN = REPO_ROOT / "tools" / "emu" / "fceux"


def ensure_fceux_source():
    if not (FCEUX_SRC / "src" / "fceu.cpp").exists():
        FCEUX_SRC.parent.mkdir(parents=True, exist_ok=True)
        if FCEUX_TARBALL.exists():
            # Local backup tarball (contains top-level fceux-src/ directory).
            subprocess.run(
                ["tar", "-xJf", str(FCEUX_TARBALL), "-C", str(FCEUX_SRC.parent)],
                check=True,
            )
            extracted = FCEUX_SRC.parent / "fceux-src"
            if extracted.resolve() != FCEUX_SRC.resolve() and extracted.exists():
                if FCEUX_SRC.exists():
                    shutil.rmtree(FCEUX_SRC)
                extracted.rename(FCEUX_SRC)
        else:
            subprocess.run(
                ["git", "clone", "--depth", "1", "--branch", FCEUX_TAG, FCEUX_REPO, str(FCEUX_SRC)],
                check=True,
            )
    # Verify checkout version (best effort; keep source clean)
    tag = subprocess.run(
        ["git", "describe", "--tags", "--exact-match"],
        cwd=FCEUX_SRC, capture_output=True, text=True,
    ).stdout.strip()
    print(f"[build] FCEUX source: {FCEUX_SRC} (tag: {tag or FCEUX_TAG})", flush=True)


def get_core_sources():
    cmakelists = (FCEUX_SRC / "src" / "CMakeLists.txt").read_text(encoding="utf-8", errors="replace")
    m = re.search(r"set\(SRC_CORE\b(.*?)\n\)", cmakelists, re.S)
    if not m:
        raise RuntimeError("Could not find SRC_CORE in FCEUX src/CMakeLists.txt")
    block = m.group(1)
    block = block.replace("${CMAKE_CURRENT_SOURCE_DIR}", str(FCEUX_SRC / "src"))
    sources = []
    for tok in block.split():
        if tok.startswith("${") or tok.endswith("}"):
            continue  # ${LUA_ENGINE_SOURCE}, ${ZLIB_SOURCE}
        if tok.endswith("backward.cpp"):
            continue  # stack-trace helper pulls in libbfd; unnecessary headless
        p = Path(tok)
        if p.suffix in (".cpp", ".c") and p.exists():
            sources.append(p)
    # Common OS helpers (fceu_mkpath/fceu_file_exists etc.) used by core
    os_utils = FCEUX_SRC / "src" / "drivers" / "common" / "os_utils.cpp"
    if os_utils.exists():
        sources.append(os_utils)
    # De-dup while keeping order
    seen = set()
    uniq = []
    for s in sources:
        rp = s.resolve()
        if rp not in seen:
            seen.add(rp)
            uniq.append(s)
    return uniq


def main():
    ensure_fceux_source()
    sources = get_core_sources()
    core_sources = [s for s in sources if s != SRC_DIR / "headless.cpp"]
    all_sources = core_sources + [SRC_DIR / "headless.cpp"]
    print(f"[build] Compiling {len(all_sources)} source files with {os.cpu_count()} workers...", flush=True)

    obj_dir = BUILD_DIR / "obj"
    obj_dir.mkdir(parents=True, exist_ok=True)

    fceu_src = FCEUX_SRC / "src"
    includes = [
        f"-I{SHIM_DIR}",
        f"-I{fceu_src}",
        f"-I{fceu_src / 'drivers'}",
    ]
    base_flags = [
        "-O2", "-g0", "-fno-strict-aliasing", "-fno-delete-null-pointer-checks",
        "-fwrapv", "-w", "-DHAVE_ASPRINTF", "-DPSS_STYLE=1",
    ]

    tasks = []
    all_objs = []
    for i, src in enumerate(all_sources):
        obj = obj_dir / f"{i:04d}_{src.stem}.o"
        all_objs.append(str(obj))
        is_local = src.resolve() == (SRC_DIR / "headless.cpp").resolve()
        if obj.exists() and not is_local:
            continue
        if src.suffix == ".c":
            cmd = ["gcc", "-std=gnu99", "-x", "c"] + base_flags + includes + ["-c", str(src), "-o", str(obj)]
        else:
            cmd = ["g++", "-std=gnu++11"] + base_flags + includes + ["-c", str(src), "-o", str(obj)]
        tasks.append((src, cmd, obj))

    def run_one(t):
        src, cmd, obj = t
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0:
            return (src, cmd, r.stderr + r.stdout)
        return None

    errors = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=min(os.cpu_count() or 4, 32)) as ex:
        for res in concurrent.futures.as_completed([ex.submit(run_one, t) for t in tasks]):
            e = res.result()
            if e:
                errors.append(e)

    if errors:
        print(f"[build] {len(errors)} compile error(s):", file=sys.stderr)
        for src, cmd, err in errors[:8]:
            print("=" * 70, file=sys.stderr)
            print(f"FAILED: {src}", file=sys.stderr)
            print("CMD:", " ".join(cmd), file=sys.stderr)
            print(err[-6000:], file=sys.stderr)
        sys.exit(1)

    OUT_BIN.parent.mkdir(parents=True, exist_ok=True)
    objs = all_objs
    libz = "/usr/lib/x86_64-linux-gnu/libz.so.1"
    if not Path(libz).exists():
        raise RuntimeError(f"System libz runtime not found at {libz}")
    link_cmd = ["g++", "-O2", "-o", str(OUT_BIN)] + objs + [libz, "-lpthread", "-ldl", "-lrt", "-lm"]
    print("[build] Linking...", flush=True)
    lr = subprocess.run(link_cmd, capture_output=True, text=True)
    if lr.returncode != 0:
        print("[build] LINK FAILED:\n" + lr.stderr[-12000:], file=sys.stderr)
        sys.exit(1)

    OUT_BIN.chmod(0o755)
    print(f"[build] Built: {OUT_BIN}", flush=True)

    # Also make `fceux` available on PATH for convenience
    try:
        shutil.copy2(str(OUT_BIN), "/usr/local/bin/fceux")
        os.chmod("/usr/local/bin/fceux", 0o755)
        print("[build] Installed copy at /usr/local/bin/fceux", flush=True)
    except PermissionError:
        print("[build] Skipped /usr/local/bin install (permission)", flush=True)


if __name__ == "__main__":
    main()
