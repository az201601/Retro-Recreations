# Retro-Recreations — 忍者神龟2（FC / NES）复刻素材与 GMS 1.4 代码

用 GameMaker: Studio 1.4.1760 复刻 FC《Teenage Mutant Ninja Turtles II: The Arcade Game (USA)》。
本仓库只提供**素材**和**GML 代码**，GMX 工程由你在 GMS 1.4 里新建并搬运。

## 目录结构
- `Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes` — 唯一 ROM（Mapper 4 / MMC3，524304 字节）
- `assets/sprites_chr/` — 从 ROM 解出的全部 32 个 CHR bank 图块（256×128 灰度）与总览图
- `assets/palette/` — 修正红蓝后的 NES 64 色调色板（PNG + TXT）
- `assets/screenshots/` — 8 张带正确颜色的游戏截图（版权/标题/选人/剧情/第一关实战）
- `assets/audio_wav/` — 完整 75 秒录音、标题音乐、第一关音乐、剧情段（44100Hz 16-bit WAV）
- `tools/extract_chr.py` — 从 ROM 解 CHR 图块与调色板的脚本（需要 Pillow）
- `docs/` — 新手教程（FCEUX 提取素材、GMS 1.4 从零开始、代码对照表）
- `gms_code/` — 全部 GML 代码（按对象/事件分文件）

## 关于调色板（重要）
jsnes 的 NTSC 调色板把红/蓝通道写反了（莱昂纳多的蓝色背景会变红）。
**提取素材请用 FCEUX**（默认 NES 调色板无此问题）。
本仓库的截图/调色板都是按 FCEUX 效果做的。

## 新手怎么用（三步）
1. 照 `docs/01_FCEUX提取素材_完整步骤.md` 在 Windows 用 FCEUX 提取素材（仓库里已提取好，可直接用）。
2. 照 `docs/02_GMS1.4.1760_从零开始_完整步骤.md` 在 GMS 1.4.1760 新建工程、建精灵/声音/对象/房间、粘代码。
3. 照 `docs/03_代码文件对照表.md` 把 `gms_code/*.gml` 粘到对应对象的对应事件里。

## 版权
ROM 与提取的素材版权归 Konami / Mirage 所有，仅供个人学习复刻，请勿公开分发或商用。
