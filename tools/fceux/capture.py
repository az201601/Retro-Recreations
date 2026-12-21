#!/usr/bin/env python3
"""Run FCEUX headlessly and capture selected frames and optional audio."""
import argparse
import ctypes as C
import hashlib
import struct
import wave
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CORE = ROOT / 'tools/emu/fceux/fceux_libretro.so'

class GameInfo(C.Structure):
    _fields_ = [('path', C.c_char_p), ('data', C.c_void_p), ('size', C.c_size_t), ('meta', C.c_char_p)]

class Geometry(C.Structure):
    _fields_ = [('base_width', C.c_uint), ('base_height', C.c_uint), ('max_width', C.c_uint), ('max_height', C.c_uint), ('aspect_ratio', C.c_float)]
class Timing(C.Structure):
    _fields_ = [('fps', C.c_double), ('sample_rate', C.c_double)]
class AVInfo(C.Structure):
    _fields_ = [('geometry', Geometry), ('timing', Timing)]

def save_png(path, width, height, rgb):
    def chunk(typ, data):
        return struct.pack('>I', len(data)) + typ + data + struct.pack('>I', zlib.crc32(typ + data) & 0xffffffff)
    rows = b''.join(b'\x00' + rgb[y * width * 3:(y + 1) * width * 3] for y in range(height))
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(rows, 9)) + chunk(b'IEND', b''))

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('rom', type=Path)
    p.add_argument('--frames', type=int, default=600)
    p.add_argument('--screenshots', default='', help='Comma-separated 1-based frame numbers')
    p.add_argument('--press', action='append', default=[], metavar='BUTTON:START:END', help='Inclusive frame range; BUTTON start, select, a, b, up, down, left, right')
    p.add_argument('--wav', action='store_true', help='Save full run audio')
    p.add_argument('--hashes', action='store_true', help='Log frame image changes')
    p.add_argument('--out', type=Path, required=True)
    args = p.parse_args()
    wanted = {int(s) for s in args.screenshots.split(',') if s}
    ids = {'b':0, 'select':2, 'start':3, 'up':4, 'down':5, 'left':6, 'right':7, 'a':8}
    presses = []
    for spec in args.press:
        name, start, end = spec.split(':')
        presses.append((ids[name.lower()], int(start), int(end)))
    args.out.mkdir(parents=True, exist_ok=True)
    # Keep all transient FCEUX files out of the ROM directory.
    system_dir = str(args.out.resolve()).encode()
    core = C.CDLL(str(CORE))
    env_t = C.CFUNCTYPE(C.c_bool, C.c_uint, C.c_void_p)
    video_t = C.CFUNCTYPE(None, C.c_void_p, C.c_uint, C.c_uint, C.c_size_t)
    sample_t = C.CFUNCTYPE(None, C.c_int16, C.c_int16)
    batch_t = C.CFUNCTYPE(C.c_size_t, C.POINTER(C.c_int16), C.c_size_t)
    poll_t = C.CFUNCTYPE(None)
    input_t = C.CFUNCTYPE(C.c_int16, C.c_uint, C.c_uint, C.c_uint, C.c_uint)
    frame = 0
    last_hash = None
    wav = None
    @env_t
    def env(command, data):
        if command in (9,31):
            C.cast(data, C.POINTER(C.c_char_p))[0] = system_dir
            return True
        if command == 10:
            return C.cast(data, C.POINTER(C.c_uint))[0] == 1
        return False
    @video_t
    def video(data, width, height, pitch):
        nonlocal last_hash
        if not data: return
        raw = C.string_at(data, pitch * height)
        if args.hashes:
            digest = hashlib.sha256(raw).hexdigest()[:12]
            if digest != last_hash:
                print(f'{frame}: {digest}', flush=True)
                last_hash = digest
        if frame in wanted:
            rgb = bytearray(width * height * 3)
            for y in range(height):
                for x in range(width):
                    pix = int.from_bytes(raw[y*pitch+x*4:y*pitch+x*4+4], 'little')
                    i = (y*width+x)*3
                    rgb[i:i+3] = bytes(((pix >> 16) & 255, (pix >> 8) & 255, pix & 255))
            save_png(args.out / f'frame_{frame:06}.png', width, height, rgb)
    @sample_t
    def sample(left, right):
        if wav: wav.writeframesraw(struct.pack('<hh',left,right))
    @batch_t
    def batch(data, count):
        if wav: wav.writeframesraw(C.string_at(data, count*4))
        return count
    @poll_t
    def poll(): pass
    @input_t
    def input_state(port, device, index, button):
        return int(port == 0 and any(button == b and start <= frame <= end for b,start,end in presses))
    for name, typ, callback in [('retro_set_environment',env_t,env),('retro_set_video_refresh',video_t,video),('retro_set_audio_sample',sample_t,sample),('retro_set_audio_sample_batch',batch_t,batch),('retro_set_input_poll',poll_t,poll),('retro_set_input_state',input_t,input_state)]:
        func = getattr(core,name); func.argtypes=[typ]; func.restype=None; func(callback)
    core.retro_load_game.argtypes = [C.POINTER(GameInfo)]; core.retro_load_game.restype = C.c_bool
    core.retro_get_system_av_info.argtypes = [C.POINTER(AVInfo)]; core.retro_get_system_av_info.restype = None
    for name in ('retro_init','retro_run','retro_unload_game','retro_deinit'): getattr(core,name).restype=None
    core.retro_init()
    game = GameInfo(str(args.rom.resolve()).encode(),None,0,None)
    if not core.retro_load_game(C.byref(game)):
        core.retro_deinit(); raise SystemExit('Unable to load ROM')
    av = AVInfo(); core.retro_get_system_av_info(C.byref(av))
    print(f'fps={av.timing.fps:.10f}, sample_rate={av.timing.sample_rate}, geometry={av.geometry.base_width}x{av.geometry.base_height}')
    if args.wav:
        wav = wave.open(str(args.out/'capture.wav'),'wb'); wav.setnchannels(2); wav.setsampwidth(2); wav.setframerate(int(av.timing.sample_rate))
    try:
        for frame in range(1,args.frames+1): core.retro_run()
    finally:
        if wav: wav.close()
        core.retro_unload_game(); core.retro_deinit()

if __name__ == '__main__': main()
