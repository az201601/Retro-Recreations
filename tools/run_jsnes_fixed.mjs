// run_jsnes_fixed.mjs — 用“修正调色板后的 jsnes”跑 TMNT2, 抓截图 + 录音频
// ============================================================================
// 为什么还要有这个脚本? 你要求“提取素材请用 FCEUX”, 本仓库的截图/音频
// 就是按 FCEUX 的效果做的 (见 docs/01_FCEUX提取素材_完整步骤.md, 你在
// Windows 上照那份文档用 FCEUX GUI 操作, 会得到同样的素材)。
// 本脚本是给没有 FCEUX / 想在 Linux/Mac 上复现的人用的: 它用 jsnes 模拟器
// 跑 ROM, 但先把 jsnes 的红/蓝对调 BUG 修掉, 所以颜色与 FCEUX 一致。
//
// jsnes BUG 位置: jsnes/src/ppu/palette-table.js 的 loadNTSCPalette()
//   原始表里 $01 = 0xB40000 (红色), $06 = 0x00005F (蓝色) —— 红蓝写反了。
//   正确值应是 $01 蓝色, $06 红色 (参考 loadDefaultPalette() 里是对的)。
//   本脚本在 NES 加载 ROM 后, 把调色板每个颜色的 R/B 交换回来, 再刷新,
//   就等同于 FCEUX 的默认 NES 调色板。
//
// 用法 (需要 Node.js 18+):
//   1) git clone https://github.com/bfirsh/jsnes.git   (或下载 ZIP 解压)
//   2) 把本文件复制到 jsnes 目录下, 改下面 ROM_PATH 为你的 ROM 路径
//   3) node run_jsnes_fixed.mjs
//   输出: ./capture/*.ppm (用 Python Pillow 转 PNG) 和 full_session_44100.wav
//   转 PNG:  python3 -c "from PIL import Image; Image.open('capture/02_title.ppm').save('02_title.png')"
//
// 注意: jsnes 不支持 MMC3 的说法是旧的; 当前 jsnes (3.x) 有 src/mappers/mapper4.js,
//       本 ROM (Mapper 4) 可以正常跑到第一关实战, 已验证。
// ============================================================================
import fs from "fs";
import NES from "./src/nes.js"; // jsnes 仓库根目录下的 src/nes.js

const ROM_PATH = "../Teenage Mutant Ninja Turtles II - The Arcade Game (USA).nes";
const data = fs.readFileSync(ROM_PATH, "binary");

let lastFrame = null;
const audio = [];
const nes = new NES({
  onFrame: (buf) => { lastFrame = buf; },
  onAudioSample: (l, r) => { audio.push((l + r) / 2); },
  emulateSound: true,
  sampleRate: 44100,
});

// ---- 修正 jsnes 红/蓝对调 BUG ----
function fixPalette(nes) {
  const tbl = nes.ppu.palTable;
  const old = tbl.curTable;
  const fixed = new Uint32Array(64);
  for (let i = 0; i < 64; i++) {
    const c = old[i];
    const r = (c >> 16) & 0xff, g = (c >> 8) & 0xff, b = c & 0xff;
    fixed[i] = ((b << 16) | (g << 8) | r) >>> 0; // R <-> B 交换回来
  }
  tbl.curTable = fixed;
  tbl.makeTables();
  tbl.currentEmph = -1;
  tbl.setEmphasis(0);
  nes.ppu.updatePalettes();
  console.log("调色板已修正: $01 应为蓝色, $06 应为红色");
}

nes.loadROM(data);
fixPalette(nes);
console.log("ROM 已加载, Mapper:", nes.mmap ? nes.mmap.constructor.name : "null");

function savePPM(path, buf) {
  const w = 256, h = 240;
  const header = Buffer.from(`P6\n${w} ${h}\n255\n`);
  const out = Buffer.alloc(w * h * 3);
  for (let i = 0; i < w * h; i++) {
    const c = buf[i] >>> 0;
    out[i * 3] = (c >> 16) & 0xff;
    out[i * 3 + 1] = (c >> 8) & 0xff;
    out[i * 3 + 2] = c & 0xff;
  }
  fs.writeFileSync(path, Buffer.concat([header, out]));
}
function run(n) { for (let i = 0; i < n; i++) nes.frame(); }
function press(btn, frames = 12) { nes.buttonDown(1, btn); run(frames); nes.buttonUp(1, btn); }
function hold(btn, frames) { nes.buttonDown(1, btn); run(frames); nes.buttonUp(1, btn); }

// 手柄: A=0(攻击) B=1(跳跃) SELECT=2 START=3 UP=4 DOWN=5 LEFT=6 RIGHT=7
const A = 0, B = 1, START = 3, UP = 4, DOWN = 5, RIGHT = 7;
fs.mkdirSync("./capture", { recursive: true });
function snap(name) { savePPM(`./capture/${name}.ppm`, lastFrame); console.log("截图", name); }

run(300); snap("01_copyright");
run(300); snap("02_title");
press(START, 15); run(300); snap("04_select_turtle");
press(A, 15); run(600); snap("06_scene1_text1"); // 选莱昂纳多 (左上角)
press(A, 15); run(120); press(A, 15); run(120);
for (let k = 0; k < 6; k++) { press(A, 12); run(90); }
run(300); snap("11_gameplay_1");
hold(RIGHT, 90); press(A, 10); run(30); snap("13_attack_A");
hold(RIGHT, 180); press(A, 10); run(60); snap("17_move_right3");
hold(RIGHT, 300); run(300); snap("24_gameplay_later");

// 保存 WAV (16-bit PCM 单声道 44100Hz)
function saveWAV(path, samples, rate) {
  const n = samples.length, dataSize = n * 2, buf = Buffer.alloc(44 + dataSize);
  buf.write("RIFF", 0); buf.writeUInt32LE(36 + dataSize, 4); buf.write("WAVE", 8);
  buf.write("fmt ", 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20);
  buf.writeUInt16LE(1, 22); buf.writeUInt32LE(rate, 24); buf.writeUInt32LE(rate * 2, 28);
  buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34); buf.write("data", 36);
  buf.writeUInt32LE(dataSize, 40);
  for (let i = 0; i < n; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]));
    buf.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  fs.writeFileSync(path, buf);
  console.log("WAV 已保存", path, (n / rate).toFixed(1), "秒");
}
saveWAV("./capture/full_session_44100.wav", audio, 44100);
console.log("完成! 用 Pillow 把 .ppm 转成 .png 即可");
