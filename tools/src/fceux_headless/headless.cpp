/*
 * Headless frontend for the FCEUX emulation core (TASEmulators/fceux v2.6.6).
 *
 * Provides frame-accurate NTSC/PAL emulation with direct access to:
 *   - Frame stepping + NES controller 1/2 input injection
 *   - CPU RAM ($0000-$07FF), CPU bus read/write, PPU memory ($0000-$3FFF)
 *   - PPU OAM (SPRAM), palette RAM (PALRAM), master palette RGB values
 *   - Raw 256x240 palette-index frame buffer and RGB PNG screenshots
 *   - Save states, PRG ROM / CHR memory binary dumps
 *   - Exact per-frame 16-bit mono PCM audio capture -> .wav
 *
 * Protocol: one command per line on stdin, one "OK ..." or "ERR ..." line per
 * command on a dedicated fd (kept separate from core stdout/stderr logging).
 */

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdarg>
#include <cstdint>
#include <string>
#include <vector>
#include <sstream>
#include <iostream>
#include <unistd.h>
#include <sys/stat.h>
#include <time.h>

#include "types.h"
#include "driver.h"
#include "fceu.h"
#include "file.h"
#include "emufile.h"
#include "git.h"
#include "ppu.h"
#include "palette.h"
#include "video.h"

/* Globals inside FCEUX core (ppu.cpp / palette.cpp / state.cpp / video.cpp) */
extern uint8 PALRAM[0x20], SPRAM[0x100], NTARAM[0x800];
extern bool compressSavestates;
extern bool vidGuiMsgEna;

static FILE *g_out = NULL;
static bool g_loaded = false;
static uint64 g_frame = 0;
static uint8 s_pad[2] = {0, 0};
static uint8 joybuf[16];
static std::vector<int16> g_audio;
static int g_last_samples = 0;
static uint32 g_sample_rate = 44100;

static pal s_pal_cache[256];
static bool s_pal_have[256] = {false};

static void protocol_reply(const std::string &s) {
    fwrite(s.data(), 1, s.size(), g_out);
    fputc('\n', g_out);
    fflush(g_out);
}

static unsigned long parse_u(const std::string &s) {
    return strtoul(s.c_str(), NULL, 0);
}

static std::vector<unsigned char> parse_hex_bytes(const std::string &s) {
    std::vector<unsigned char> out;
    std::string clean;
    for (size_t i = 0; i < s.size(); i++) {
        if (!isspace((unsigned char)s[i])) clean.push_back(s[i]);
    }
    for (size_t i = 0; i + 1 < clean.size(); i += 2) {
        unsigned int v = (unsigned int)strtoul(clean.substr(i, 2).c_str(), NULL, 16);
        out.push_back((unsigned char)(v & 0xFF));
    }
    return out;
}

static std::string to_hex(const uint8 *data, size_t n) {
    static const char *hd = "0123456789abcdef";
    std::string s;
    s.reserve(n * 2);
    for (size_t i = 0; i < n; i++) {
        s.push_back(hd[(data[i] >> 4) & 0xF]);
        s.push_back(hd[data[i] & 0xF]);
    }
    return s;
}

static void apply_post_load_defaults(void) {
    bindSavestate = false;
    compressSavestates = false;
    vidGuiMsgEna = 0;
    FCEU_ResetMessages();

    memset(joybuf, 0, sizeof(joybuf));
    s_pad[0] = s_pad[1] = 0;
    FCEUI_SetInput(0, SI_GAMEPAD, joybuf, 0);
    FCEUI_SetInput(1, SI_GAMEPAD, joybuf, 0);
    FCEUI_SetInputFC(SIFC_NONE, NULL, 0);

    FCEUI_DisableSpriteLimitation(0); /* original NES 8-sprites-per-scanline limit */
    FCEUI_SetRenderPlanes(true, true);
    FCEUI_SetRenderedLines(0, 239, 0, 239);

    FCEUI_Sound(44100);
    FCEUI_SetSoundQuality(1);
    FCEUI_SetSoundVolume(150);
    FCEUI_SetTriangleVolume(256);
    FCEUI_SetSquare1Volume(256);
    FCEUI_SetSquare2Volume(256);
    FCEUI_SetNoiseVolume(256);
    FCEUI_SetPCMVolume(256);

    /* Seed our RGB cache with the active master palette if populated. */
    if (palo) {
        for (int i = 0; i < 256; i++) {
            s_pal_cache[i] = palo[i & 0xFF];
        }
    }
}

/* ---------------- Driver hooks required by FCEUX core ---------------- */

FILE *FCEUD_UTF8fopen(const char *fn, const char *mode) {
    return ::fopen(fn, mode);
}

EMUFILE_FILE *FCEUD_UTF8_fstream(const char *n, const char *m) {
    return new EMUFILE_FILE(n, m);
}

ArchiveScanRecord FCEUD_ScanArchive(std::string fname) {
    (void)fname;
    return ArchiveScanRecord();
}

FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord &, std::string &, std::string *) { return NULL; }
FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord &, std::string &, std::string *, int *) { return NULL; }
FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord &, std::string &, int) { return NULL; }
FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord &, std::string &, int, int *) { return NULL; }

const char *FCEUD_GetCompilerString(void) { return "gcc (fceux-headless)"; }

void FCEUD_SetPalette(uint8 index, uint8 r, uint8 g, uint8 b) {
    s_pal_cache[index].r = r;
    s_pal_cache[index].g = g;
    s_pal_cache[index].b = b;
    s_pal_have[index] = true;
}

void FCEUD_GetPalette(uint8 i, uint8 *r, uint8 *g, uint8 *b) {
    /* XBuf stores (color | 0x80) in normal rendering; PALRAM stores 0x00-0x3F.
     * Map both to the active master palette palo[0..63]. */
    if (palo) {
        uint8 idx = (uint8)(i & 0x3F);
        *r = palo[idx].r;
        *g = palo[idx].g;
        *b = palo[idx].b;
    } else if (s_pal_have[i]) {
        *r = s_pal_cache[i].r;
        *g = s_pal_cache[i].g;
        *b = s_pal_cache[i].b;
    } else {
        *r = *g = *b = 0;
    }
}

void FCEUD_PrintError(const char *s) { fprintf(stderr, "[FCEUX ERROR] %s\n", s ? s : ""); fflush(stderr); }
void FCEUD_Message(const char *s) { fprintf(stderr, "[FCEUX] %s", s ? s : ""); fflush(stderr); }

void FCEUD_SetInput(bool, bool, ESI, ESI, ESIFC) {}
void FCEUD_SoundToggle(void) {}
void FCEUD_SoundVolumeAdjust(int) {}
void FCEUD_SaveStateAs(void) {}
void FCEUD_LoadStateFrom(void) {}
void FCEUD_MovieRecordTo(void) {}
void FCEUD_MovieReplayFrom(void) {}
void FCEUD_LuaRunFrom(void) {}
void FCEUD_NetworkClose(void) {}
int FCEUD_SendData(void *, uint32) { return 0; }
int FCEUD_RecvData(void *, uint32) { return 0; }
void FCEUD_NetplayText(uint8 *) {}
void FCEUI_UseInputPreset(int) {}

uint64 FCEUD_GetTime(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64)ts.tv_sec * 1000000ULL + (uint64)ts.tv_nsec / 1000ULL;
}
uint64 FCEUD_GetTimeFreq(void) { return 1000000ULL; }

/* Driver globals referenced by FCEUX core (defined in Qt/SDL frontends upstream). */
int dendy = 0;
int pal_emulation = 0;
bool turbo = false;
bool swapDuty = false;
bool paldeemphswap = false;
int eoptions = 0;
int KillFCEUXonFrame = 0;
int closeFinishedMovie = 0;

/* Misc frontend hooks referenced by core; all safe no-ops headless. */
void RefreshThrottleFPS(void) {}
void FCEUD_VideoChanged(void) {}
void FCEUD_FlushTrace(void) {}
void FCEUD_DebugBreakpoint(int) {}
void FCEUD_TraceInstruction(uint8 *, int) {}
void FCEUD_SetEmulationSpeed(int) {}
void FCEUD_TurboOn(void) { turbo = true; }
void FCEUD_TurboOff(void) { turbo = false; }
void FCEUD_TurboToggle(void) { turbo = !turbo; }
void FCEUD_HideMenuToggle(void) {}
void FCEUD_ToggleStatusIcon(void) {}
int FCEUD_ShowStatusIcon(void) { return 0; }
bool FCEUD_PauseAfterPlayback(void) { return false; }
bool FCEUD_ShouldDrawInputAids(void) { return false; }
void GetMouseData(uint32 (&md)[3]) { md[0] = md[1] = md[2] = 0; }
unsigned int *GetKeyboard(void) { static unsigned int k[0x60] = {0}; return k; }
uint32 ModernDeemphColorMap(const uint8 *t, const uint8 *x, int i) {
    (void)t; (void)x; (void)i; return 0;
}

/* AVI recording hooks referenced by core but implemented by Qt/SDL drivers. */
bool FCEUI_AviIsRecording(void) { return false; }
bool FCEUI_AviEnableHUDrecording(void) { return false; }
void FCEUI_AviVideoUpdate(const unsigned char *) {}
void FCEUD_AviRecordTo(void) {}
void FCEUD_AviStop(void) {}
bool FCEUI_AviDisableMovieMessages(void) { return true; }

/* Taseditor hooks referenced outside Lua guards in some core files. */
void TaseditorAutoFunction(void) {}
void TaseditorManualFunction(void) {}

/* Zip archives are disabled in this headless build (uncompressed .nes ROMs are
 * loaded directly). Returning NULL from unzOpen makes FCEUX's FCEU_fopen fall
 * straight through to its regular plain-file path. */
#include "utils/unzip.h"
extern "C" {
unzFile ZEXPORT unzOpen(const char *path) { (void)path; return NULL; }
int ZEXPORT unzClose(unzFile file) { (void)file; return UNZ_OK; }
int ZEXPORT unzGoToFirstFile(unzFile file) { (void)file; return UNZ_END_OF_LIST_OF_FILE; }
int ZEXPORT unzGoToNextFile(unzFile file) { (void)file; return UNZ_END_OF_LIST_OF_FILE; }
int ZEXPORT unzOpenCurrentFile(unzFile file) { (void)file; return UNZ_BADZIPFILE; }
int ZEXPORT unzCloseCurrentFile(unzFile file) { (void)file; return UNZ_OK; }
int ZEXPORT unzReadCurrentFile(unzFile file, voidp buf, unsigned len) {
    (void)file; (void)buf; (void)len; return 0;
}
int ZEXPORT unzGetCurrentFileInfo(unzFile file, unz_file_info *pfile_info,
                                  char *szFileName, uLong fileNameBufferSize,
                                  void *extraField, uLong extraFieldBufferSize,
                                  char *szComment, uLong commentBufferSize) {
    (void)file; (void)pfile_info; (void)szFileName; (void)fileNameBufferSize;
    (void)extraField; (void)extraFieldBufferSize; (void)szComment; (void)commentBufferSize;
    return UNZ_END_OF_LIST_OF_FILE;
}
}

/* ---------------- Small PNG writer (uses system zlib compress2) ---------------- */

#include <zlib.h>

static uint32 crc32_calc(const uint8 *buf, size_t len) {
    uint32 crc = 0xFFFFFFFFu;
    for (size_t i = 0; i < len; i++) {
        crc ^= buf[i];
        for (int b = 0; b < 8; b++) {
            crc = (crc & 1) ? ((crc >> 1) ^ 0xEDB88320u) : (crc >> 1);
        }
    }
    return ~crc;
}

static void be32(std::vector<uint8> &out, uint32 v) {
    out.push_back((uint8)(v >> 24));
    out.push_back((uint8)(v >> 16));
    out.push_back((uint8)(v >> 8));
    out.push_back((uint8)(v));
}

static void write_png_chunk(FILE *f, const char type[4], const std::vector<uint8> &data) {
    uint8 hdr[4] = {(uint8)(data.size() >> 24), (uint8)(data.size() >> 16),
                    (uint8)(data.size() >> 8), (uint8)(data.size())};
    fwrite(hdr, 1, 4, f);
    fwrite(type, 1, 4, f);
    if (!data.empty()) fwrite(&data[0], 1, data.size(), f);
    std::vector<uint8> c;
    c.insert(c.end(), type, type + 4);
    c.insert(c.end(), data.begin(), data.end());
    uint32 crc = crc32_calc(&c[0], c.size());
    uint8 cb[4] = {(uint8)(crc >> 24), (uint8)(crc >> 16), (uint8)(crc >> 8), (uint8)crc};
    fwrite(cb, 1, 4, f);
}

static bool save_png(const char *path, int w, int h, const uint8 *rgb) {
    std::vector<uint8> raw;
    raw.reserve((w * 3 + 1) * h);
    for (int y = 0; y < h; y++) {
        raw.push_back(0); /* filter type 0 (None) */
        raw.insert(raw.end(), rgb + y * w * 3, rgb + (y + 1) * w * 3);
    }
    uLongf destLen = compressBound((uLong)raw.size());
    std::vector<uint8> comp(destLen);
    if (compress2(&comp[0], &destLen, &raw[0], (uLong)raw.size(), 6) != Z_OK) {
        return false;
    }
    comp.resize(destLen);

    FILE *f = fopen(path, "wb");
    if (!f) return false;
    const uint8 sig[8] = {0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A};
    fwrite(sig, 1, 8, f);
    std::vector<uint8> ihdr;
    be32(ihdr, w);
    be32(ihdr, h);
    ihdr.push_back(8); /* bit depth */
    ihdr.push_back(2); /* color type RGB */
    ihdr.push_back(0); ihdr.push_back(0); ihdr.push_back(0);
    write_png_chunk(f, "IHDR", ihdr);
    write_png_chunk(f, "IDAT", comp);
    write_png_chunk(f, "IEND", std::vector<uint8>());
    fclose(f);
    return true;
}

static void write_u16le(std::vector<uint8> &v, uint16 x) {
    v.push_back((uint8)(x & 0xFF));
    v.push_back((uint8)((x >> 8) & 0xFF));
}
static void write_u32le(std::vector<uint8> &v, uint32 x) {
    v.push_back((uint8)(x & 0xFF));
    v.push_back((uint8)((x >> 8) & 0xFF));
    v.push_back((uint8)((x >> 16) & 0xFF));
    v.push_back((uint8)((x >> 24) & 0xFF));
}

static bool save_wav(const char *path, uint32 rate) {
    std::vector<uint8> out;
    uint32 dataSize = (uint32)(g_audio.size() * 2);
    out.insert(out.end(), {'R', 'I', 'F', 'F'});
    write_u32le(out, 36 + dataSize);
    out.insert(out.end(), {'W', 'A', 'V', 'E'});
    out.insert(out.end(), {'f', 'm', 't', ' '});
    write_u32le(out, 16);
    write_u16le(out, 1); /* PCM */
    write_u16le(out, 1); /* mono */
    write_u32le(out, rate);
    write_u32le(out, rate * 2);
    write_u16le(out, 2);
    write_u16le(out, 16);
    out.insert(out.end(), {'d', 'a', 't', 'a'});
    write_u32le(out, dataSize);

    FILE *f = fopen(path, "wb");
    if (!f) return false;
    fwrite(&out[0], 1, out.size(), f);
    if (!g_audio.empty()) fwrite(&g_audio[0], sizeof(int16), g_audio.size(), f);
    fclose(f);
    return true;
}

/* ---------------- Emulation helpers ---------------- */

static void step_frames(int n) {
    for (int i = 0; i < n; i++) {
        joybuf[0] = s_pad[0];
        joybuf[1] = s_pad[1];
        uint8 *xbuf = NULL;
        int32 *snd = NULL;
        int32 sndlen = 0;
        FCEUI_Emulate(&xbuf, &snd, &sndlen, 0);
        g_frame++;
        g_last_samples = sndlen;
        if (snd && sndlen > 0) {
            for (int s = 0; s < sndlen; s++) {
                int32 v = snd[s];
                if (v > 32767) v = 32767;
                if (v < -32768) v = -32768;
                g_audio.push_back((int16)v);
            }
        }
    }
}

static uint8 ppu_peek(uint32 a) {
    a &= 0x3FFF;
    if (a < 0x3F00) {
        if (FFCEUX_PPURead) return FFCEUX_PPURead(a);
        return FFCEUX_PPURead_Default(a);
    }
    /* Palette mirror: $3F10/$14/$18/$1C mirror $3F00/$04/$08/$0C */
    uint32 m = a & 0x1F;
    if ((m & 0x13) == 0x10) m &= 0x0F;
    return PALRAM[m] & 0x3F;
}

static std::vector<std::string> split_tokens(const std::string &line) {
    std::vector<std::string> t;
    std::istringstream iss(line);
    std::string s;
    while (iss >> s) t.push_back(s);
    return t;
}

static std::string after_cmd(const std::string &line, const std::string &cmd) {
    size_t pos = line.find(cmd);
    if (pos == std::string::npos) return "";
    pos += cmd.size();
    while (pos < line.size() && line[pos] == ' ') pos++;
    return line.substr(pos);
}

static bool write_binary(const std::string &path, const uint8 *data, size_t len) {
    FILE *f = fopen(path.c_str(), "wb");
    if (!f) return false;
    size_t w = fwrite(data, 1, len, f);
    fclose(f);
    return w == len;
}

static std::string handle_command(const std::string &line) {
    std::vector<std::string> tok = split_tokens(line);
    if (tok.empty()) return "ERR empty";
    const std::string &cmd = tok[0];

    if (cmd == "quit") {
        return "QUIT";
    } else if (cmd == "ping") {
        return "OK pong";
    } else if (cmd == "load") {
        std::string path = after_cmd(line, "load");
        if (path.empty()) return "ERR load requires path";
        FCEUGI *gi = FCEUI_LoadGame(path.c_str(), 1, true);
        if (!gi) return "ERR failed to load ROM: " + path;
        apply_post_load_defaults();
        g_loaded = true;
        g_frame = 0;
        g_audio.clear();
        g_last_samples = 0;
        char buf[256];
        snprintf(buf, sizeof(buf), "OK loaded mapper=%d pal=%d width=256 height=240", gi->mappernum, (int)PAL);
        return buf;
    } else if (cmd == "info") {
        char buf[256];
        snprintf(buf, sizeof(buf), "OK frame=%llu pal=%d samples=%zu loaded=%d",
                 (unsigned long long)g_frame, (int)PAL, g_audio.size(), (int)g_loaded);
        return buf;
    } else if (cmd == "step") {
        if (tok.size() < 2) return "ERR step <count>";
        int n = (int)parse_u(tok[1]);
        step_frames(n);
        char buf[200];
        snprintf(buf, sizeof(buf), "OK frame=%llu last_samples=%d samples=%zu",
                 (unsigned long long)g_frame, g_last_samples, g_audio.size());
        return buf;
    } else if (cmd == "pad") {
        if (tok.size() < 2) return "ERR pad <p1> [p2]";
        s_pad[0] = (uint8)(parse_u(tok[1]) & 0xFF);
        if (tok.size() >= 3) s_pad[1] = (uint8)(parse_u(tok[2]) & 0xFF);
        char buf[64];
        snprintf(buf, sizeof(buf), "OK pad=0x%02x,0x%02x", s_pad[0], s_pad[1]);
        return buf;
    } else if (cmd == "step_pad") {
        if (tok.size() < 3) return "ERR step_pad <n> <p1> [p2]";
        s_pad[0] = (uint8)(parse_u(tok[2]) & 0xFF);
        if (tok.size() >= 4) s_pad[1] = (uint8)(parse_u(tok[3]) & 0xFF);
        step_frames((int)parse_u(tok[1]));
        char buf[120];
        snprintf(buf, sizeof(buf), "OK frame=%llu samples=%zu", (unsigned long long)g_frame, g_audio.size());
        return buf;
    } else if (cmd == "ram") {
        if (tok.size() < 3) return "ERR ram <addr> <len>";
        uint32 a = parse_u(tok[1]) & 0xFFFF;
        int len = (int)parse_u(tok[2]);
        if (len < 0 || len > 65536) return "ERR bad len";
        std::vector<uint8> b(len);
        for (int i = 0; i < len; i++) b[i] = RAM[(a + i) & 0x07FF];
        return "OK " + to_hex(&b[0], b.size());
    } else if (cmd == "ram_write") {
        if (tok.size() < 3) return "ERR ram_write <addr> <hexbytes>";
        uint32 a = parse_u(tok[1]) & 0x7FF;
        std::vector<unsigned char> b = parse_hex_bytes(tok[2]);
        for (size_t i = 0; i < b.size(); i++) RAM[(a + i) & 0x07FF] = b[i];
        return "OK wrote=" + std::to_string(b.size());
    } else if (cmd == "bus_read") {
        if (tok.size() < 3) return "ERR bus_read <addr> <len>";
        uint32 a = parse_u(tok[1]) & 0xFFFF;
        int len = (int)parse_u(tok[2]);
        std::vector<uint8> b(len);
        for (int i = 0; i < len; i++) {
            uint32 ad = (a + i) & 0xFFFF;
            b[i] = ARead[ad] ? ARead[ad](ad) : 0;
        }
        return "OK " + to_hex(b.empty() ? NULL : &b[0], b.size());
    } else if (cmd == "bus_write") {
        if (tok.size() < 3) return "ERR bus_write <addr> <val>";
        uint32 a = parse_u(tok[1]) & 0xFFFF;
        uint8 v = (uint8)(parse_u(tok[2]) & 0xFF);
        if (BWrite[a]) BWrite[a](a, v);
        return "OK";
    } else if (cmd == "oam") {
        return "OK " + to_hex(SPRAM, 256);
    } else if (cmd == "ppu_regs") {
        return "OK " + to_hex(PPU, 4);
    } else if (cmd == "palette") {
        std::vector<uint8> p(32);
        for (int i = 0; i < 32; i++) p[i] = PALRAM[i] & 0x3F;
        return "OK " + to_hex(&p[0], 32);
    } else if (cmd == "pal_master") {
        std::vector<uint8> rgb(64 * 3);
        for (int i = 0; i < 64; i++) {
            uint8 r, g, b;
            FCEUD_GetPalette((uint8)i, &r, &g, &b);
            rgb[i * 3] = r; rgb[i * 3 + 1] = g; rgb[i * 3 + 2] = b;
        }
        return "OK " + to_hex(&rgb[0], rgb.size());
    } else if (cmd == "ppu") {
        if (tok.size() < 3) return "ERR ppu <addr> <len>";
        uint32 a = parse_u(tok[1]);
        int len = (int)parse_u(tok[2]);
        std::vector<uint8> b(len);
        for (int i = 0; i < len; i++) b[i] = ppu_peek(a + i);
        return "OK " + to_hex(b.empty() ? NULL : &b[0], b.size());
    } else if (cmd == "ppu_file") {
        /* ppu_file <addr> <len> <path> */
        std::istringstream iss(line);
        std::string c, as, ls, path;
        iss >> c >> as >> ls;
        std::getline(iss, path);
        while (!path.empty() && path[0] == ' ') path.erase(0, 1);
        uint32 a = parse_u(as);
        int len = (int)parse_u(ls);
        if (path.empty() || len < 0) return "ERR usage: ppu_file <addr> <len> <path>";
        std::vector<uint8> b(len);
        for (int i = 0; i < len; i++) b[i] = ppu_peek(a + i);
        if (!write_binary(path, b.empty() ? NULL : &b[0], b.size())) return "ERR could not write " + path;
        return "OK bytes=" + std::to_string(len);
    } else if (cmd == "prg_file") {
        std::string path = after_cmd(line, "prg_file");
        if (path.empty()) return "ERR prg_file <path>";
        std::vector<uint8> b(32768);
        for (int i = 0; i < 32768; i++) {
            uint32 a = 0x8000 + i;
            b[i] = ARead[a] ? ARead[a](a) : 0;
        }
        if (!write_binary(path, &b[0], b.size())) return "ERR could not write " + path;
        return "OK bytes=32768";
    } else if (cmd == "screenshot") {
        std::string path = after_cmd(line, "screenshot");
        if (path.empty()) return "ERR screenshot <path.png>";
        std::vector<uint8> rgb(256 * 240 * 3);
        for (int y = 0; y < 240; y++) {
            for (int x = 0; x < 256; x++) {
                uint8 idx = XBuf[y * 256 + x];
                uint8 r, g, b;
                FCEUD_GetPalette(idx, &r, &g, &b);
                int o = (y * 256 + x) * 3;
                rgb[o] = r; rgb[o + 1] = g; rgb[o + 2] = b;
            }
        }
        if (!save_png(path.c_str(), 256, 240, &rgb[0])) return "ERR could not write png " + path;
        return "OK";
    } else if (cmd == "frame_idx") {
        std::string path = after_cmd(line, "frame_idx");
        if (path.empty()) return "ERR frame_idx <path.bin>";
        std::vector<uint8> idx(256 * 240);
        for (int y = 0; y < 240; y++)
            for (int x = 0; x < 256; x++)
                idx[y * 256 + x] = XBuf[y * 256 + x];
        if (!write_binary(path, &idx[0], idx.size())) return "ERR could not write " + path;
        return "OK";
    } else if (cmd == "save") {
        std::string path = after_cmd(line, "save");
        if (path.empty()) return "ERR save <path>";
        FCEUI_SaveState(path.c_str(), false);
        return "OK";
    } else if (cmd == "loadstate") {
        std::string path = after_cmd(line, "loadstate");
        if (path.empty()) return "ERR loadstate <path>";
        FCEUI_LoadState(path.c_str(), false);
        FCEU_ResetMessages();
        return "OK";
    } else if (cmd == "reset") {
        FCEUI_ResetNES();
        g_frame = 0;
        return "OK";
    } else if (cmd == "power") {
        FCEUI_PowerNES();
        apply_post_load_defaults();
        g_frame = 0;
        return "OK";
    } else if (cmd == "render") {
        if (tok.size() < 3) return "ERR render <bg0/1> <spr0/1>";
        int bg = (int)parse_u(tok[1]);
        int spr = (int)parse_u(tok[2]);
        FCEUI_SetRenderPlanes(spr != 0, bg != 0);
        return "OK";
    } else if (cmd == "audio_clear") {
        g_audio.clear();
        return "OK";
    } else if (cmd == "audio_save") {
        std::string path = after_cmd(line, "audio_save");
        if (path.empty()) return "ERR audio_save <path.wav>";
        if (!save_wav(path.c_str(), g_sample_rate)) return "ERR could not write wav " + path;
        return "OK samples=" + std::to_string(g_audio.size()) + " rate=" + std::to_string(g_sample_rate);
    } else if (cmd == "sound_rate") {
        if (tok.size() < 2) return "ERR sound_rate <hz>";
        g_sample_rate = (uint32)parse_u(tok[1]);
        FCEUI_Sound((int)g_sample_rate);
        return "OK rate=" + std::to_string(g_sample_rate);
    }

    return "ERR unknown command: " + cmd;
}

int main(int argc, char **argv) {
    /* Dedicated protocol channel on fd 3 (or duplicated fd) so core stdout
     * messages can never corrupt protocol responses. */
    int proto_fd = dup(STDOUT_FILENO);
    g_out = fdopen(proto_fd, "w");
    if (!g_out) return 2;
    dup2(STDERR_FILENO, STDOUT_FILENO);
    fflush(NULL); /* flush any pre-main static-ctor stdout buffers onto stderr */

    std::string rom_path;
    std::string base_dir = "/tmp/fceux-headless-home";
    for (int i = 1; i < argc; i++) {
        std::string a = argv[i];
        if (a == "--headless") continue;
        if (a == "--home" && i + 1 < argc) { base_dir = argv[++i]; continue; }
        if (!a.empty() && a[0] != '-') rom_path = a;
    }
    mkdir(base_dir.c_str(), 0755);

    if (!FCEUI_Initialize()) {
        protocol_reply("ERR FCEUI_Initialize failed");
        return 1;
    }
    FCEUI_SetBaseDirectory(base_dir);
    FCEUI_SetVidSystem(0);
    FCEUI_SetRegion(0, 0);

    if (!rom_path.empty()) {
        std::string r = handle_command("load " + rom_path);
        if (r.find("OK") != 0) {
            protocol_reply(r);
            return 1;
        }
    }

    protocol_reply("READY");

    std::string line;
    while (std::getline(std::cin, line)) {
        while (!line.empty() && (line.back() == '\r' || line.back() == '\n')) line.pop_back();
        std::string resp = handle_command(line);
        if (resp == "QUIT") {
            protocol_reply("OK bye");
            break;
        }
        protocol_reply(resp);
    }

    if (g_loaded) FCEUI_CloseGame();
    FCEUI_Kill();
    return 0;
}
