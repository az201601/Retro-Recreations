#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
extract_chr.py — 从 TMNT2 (USA) NES ROM 中提取 CHR 图块
=====================================================
ROM 信息（已验证）:
  文件: Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes
  大小: 524304 字节
  iNES 头: 16 字节
  PRG ROM: 16 × 16KB = 256KB  (程序/音乐代码)
  CHR ROM: 32 × 8KB  = 256KB  (全部图形图块)
  Mapper: 4 (MMC3)   镜像: Horizontal (水平)

NES 图块格式（必须先懂）:
  - 每个图块 8×8 像素, 16 字节: 前 8 字节是 bitplane0, 后 8 字节是 bitplane1
  - 每像素 2 bit, 共 4 种索引: 0,1,2,3
  - 索引本身不是颜色! 真正颜色由游戏运行时写入 PPU 调色板 RAM ($3F00-$3F1F) 决定
  - 所以本脚本输出的是“灰度索引图”: 0=最黑, 1=灰, 2=浅灰, 3=白
    方便你在 GMS 里看清形状; 真正的上色请参考 screenshots/ 里的游戏截图
    (FCEUX 截图是带调色板的完整颜色, 见 docs/01_FCEUX提取素材_完整步骤.md)

jsnes 红/蓝对调 BUG 说明:
  jsnes 的 src/ppu/palette-table.js 里 loadNTSCPalette() 把每个颜色的
  R 和 B 通道写反了 (例如 $01 本应是深蓝, 却写成红色 0xB40000)。
  PPU 构造时默认调用的就是这个函数, 所以 jsnes 截出来的图红蓝互换。
  FCEUX 的调色板没有这个问题。
  本仓库的截图是用“修正调色板后的 jsnes”跑出来的 (R/B 交换回来),
  效果与 FCEUX 一致; tools/run_jsnes_fixed.mjs 里有修正代码和注释。
  你在 Windows 上用 FCEUX 截图时, 请确认 Config > Palette 选的是
  默认 NES (2C02) 调色板, 不要选 PAL。

用法:
  python3 tools/extract_chr.py
  # 或 Windows:  py tools\extract_chr.py
  # 需要 Pillow:  pip install Pillow

输出 (默认写到 assets/sprites_chr/):
  CHR_bank00_8KB.png ... CHR_bank31_8KB.png   每张 256×128 (32列×16行, 每块8×8)
  CHR_全部图块_总览_4x.png                     全部 16384 块拼在一起的预览图 (放大4倍, 仅供查看, 不要导入GMS)
  CHR_图块索引.txt                             每个 bank / tile 的偏移地址
  NES调色板_64色.png / .txt 在 assets/palette/ (由本脚本一并生成)
"""
import pathlib
import struct
import sys

try:
    from PIL import Image
except ImportError:
    print("缺少 Pillow, 请先运行: pip install Pillow")
    sys.exit(1)

ROOT = pathlib.Path(__file__).resolve().parent.parent
ROM_PATH = ROOT / "Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes"
OUT_CHR = ROOT / "assets" / "sprites_chr"
OUT_PAL = ROOT / "assets" / "palette"
OUT_CHR.mkdir(parents=True, exist_ok=True)
OUT_PAL.mkdir(parents=True, exist_ok=True)

# 灰度映射: 索引 0..3 -> 灰度值 (0最黑, 3最白), 方便看形状
GRAY = [24, 110, 180, 255]

# 修正后的 NES 64 色调色板 (jsnes loadDefaultPalette 的数值, R/B 正确)
# 这是通用的 2C02 参考调色板, 与 FCEUX 默认调色板视觉一致 (不是逐字节相同, 但红蓝正确)
NES64 = [
    (117,117,117),(39,27,143),(0,0,171),(71,0,159),(143,0,119),(171,0,19),(167,0,0),(127,11,0),
    (67,47,0),(0,71,0),(0,81,0),(0,63,23),(27,63,95),(0,0,0),(0,0,0),(0,0,0),
    (188,188,188),(0,115,239),(35,59,239),(131,0,243),(191,0,191),(231,0,91),(219,43,0),(203,79,15),
    (139,115,0),(0,151,0),(0,171,0),(0,147,59),(0,131,139),(0,0,0),(0,0,0),(0,0,0),
    (255,255,255),(63,191,255),(95,151,255),(167,139,253),(247,123,255),(255,119,183),(255,119,99),(255,155,59),
    (243,191,63),(131,211,19),(79,223,75),(88,248,152),(0,235,219),(0,0,0),(0,0,0),(0,0,0),
    (255,255,255),(171,231,255),(199,215,255),(215,203,255),(255,199,255),(255,199,219),(255,191,179),(255,219,171),
    (255,231,163),(227,255,163),(171,243,191),(179,255,207),(159,255,243),(0,0,0),(0,0,0),(0,0,0),
]

def decode_tile(tile16):
    """16 字节 -> 8x8 索引矩阵 (list of list)"""
    plane0 = tile16[0:8]
    plane1 = tile16[8:16]
    rows = []
    for y in range(8):
        row = []
        for x in range(8):
            bit = 7 - x
            lo = (plane0[y] >> bit) & 1
            hi = (plane1[y] >> bit) & 1
            row.append(lo | (hi << 1))
        rows.append(row)
    return rows

def main():
    if not ROM_PATH.exists():
        print(f"找不到 ROM: {ROM_PATH}")
        sys.exit(1)
    data = ROM_PATH.read_bytes()
    assert data[0:4] == b"NES\x1a", "不是 iNES ROM"
    prg_banks = data[4]
    chr_banks = data[5]
    mapper = (data[6] >> 4) | (data[7] & 0xF0)
    print(f"ROM: {ROM_PATH.name}  {len(data)} 字节")
    print(f"PRG {prg_banks}×16KB, CHR {chr_banks}×8KB, Mapper {mapper}")
    chr_rom = data[16 + prg_banks * 16384 : 16 + prg_banks * 16384 + chr_banks * 8192]
    assert len(chr_rom) == chr_banks * 8192, f"CHR 长度不对: {len(chr_rom)}"

    index_lines = []
    index_lines.append("CHR 图块索引 (TMNT2 USA, Mapper 4 / MMC3)")
    index_lines.append(f"CHR ROM 总大小: {len(chr_rom)} 字节 = {len(chr_rom)//16} 个 8x8 图块")
    index_lines.append("每个 8KB bank = 512 个图块, 在 PNG 里排成 32 列 × 16 行")
    index_lines.append("PNG 左上角是 tile 0, 从左到右, 从上到下依次递增")
    index_lines.append("tile 在 CHR ROM 里的偏移 = bank*8192 + tile*16")
    index_lines.append("注意: MMC3 会在游戏中切换 CHR bank, 所以 bank 编号 != 屏幕上的图块编号")
    index_lines.append("      某一个画面实际用的是哪几个 bank, 要用 FCEUX 的 Pattern Table Viewer 看")
    index_lines.append("      (见 docs/01_FCEUX提取素材_完整步骤.md 第 5 节)")
    index_lines.append("")

    # 全部图块总览图 (1x, 后面放大保存)
    total_tiles = len(chr_rom) // 16
    overview_w_tiles = 128  # 128 列
    overview_h_tiles = (total_tiles + overview_w_tiles - 1) // overview_w_tiles
    overview = Image.new("RGB", (overview_w_tiles * 8, overview_h_tiles * 8))

    for bank in range(chr_banks):
        bank_data = chr_rom[bank * 8192 : (bank + 1) * 8192]
        # 每 bank 一张 256x128 PNG (32x16)
        img = Image.new("RGB", (256, 128))
        px = img.load()
        nonempty = 0
        for t in range(512):
            tile = bank_data[t * 16 : (t + 1) * 16]
            if any(tile):
                nonempty += 1
            rows = decode_tile(tile)
            tx = (t % 32) * 8
            ty = (t // 32) * 8
            for y in range(8):
                for x in range(8):
                    g = GRAY[rows[y][x]]
                    px[tx + x, ty + y] = (g, g, g)
            # 总览图
            gt = bank * 512 + t
            gx = (gt % overview_w_tiles) * 8
            gy = (gt // overview_w_tiles) * 8
            opx = overview.load()
            for y in range(8):
                for x in range(8):
                    g = GRAY[rows[y][x]]
                    opx[gx + x, gy + y] = (g, g, g)
        out = OUT_CHR / f"CHR_bank{bank:02d}_8KB.png"
        img.save(out)
        print(f"bank {bank:02d}: {nonempty}/512 非空 -> {out.name}")
        index_lines.append(f"bank {bank:02d}  CHR偏移 ${bank*8192:05X}-{(bank+1)*8192-1:05X}  非空 {nonempty}/512  文件 CHR_bank{bank:02d}_8KB.png")

    # 总览图放大 4 倍保存 (仅查看)
    overview_big = overview.resize((overview.width * 4, overview.height * 4), Image.NEAREST)
    overview_big.save(OUT_CHR / "CHR_全部图块_总览_4x.png")
    print(f"总览图: {overview.width}x{overview.height} (1x), 放大4倍已保存")

    (OUT_CHR / "CHR_图块索引.txt").write_text("\n".join(index_lines) + "\n", encoding="utf-8")

    # 调色板 PNG: 8列 x 8行, 每色 24x24
    pal_img = Image.new("RGB", (8 * 24, 8 * 24))
    ppx = pal_img.load()
    for i, (r, g, b) in enumerate(NES64):
        cx = (i % 8) * 24
        cy = (i // 8) * 24
        for y in range(24):
            for x in range(24):
                ppx[cx + x, cy + y] = (r, g, b)
    pal_img.save(OUT_PAL / "NES调色板_64色.png")
    pal_txt = ["NES 64 色调色板 (修正后, 红蓝正确, 与 FCEUX 默认视觉一致)", "索引  R    G    B    HEX", ""]
    for i, (r, g, b) in enumerate(NES64):
        pal_txt.append(f"${i:02X}   {r:3d}  {g:3d}  {b:3d}  #{r:02X}{g:02X}{b:02X}")
    pal_txt.append("")
    pal_txt.append("说明: $01 附近是蓝色系, $06 附近是红色系。")
    pal_txt.append("如果你的图里蓝色变红、红色变蓝, 就是 jsnes 未修正调色板 (R/B 对调) 的结果, 请勿使用。")
    (OUT_PAL / "NES调色板_64色.txt").write_text("\n".join(pal_txt) + "\n", encoding="utf-8")
    print("调色板已保存到 assets/palette/")
    print("完成!")

if __name__ == "__main__":
    main()
