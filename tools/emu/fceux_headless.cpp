// Minimal headless driver for upstream FCEUX 2.8.1 core.
//
// Links directly against unmodified FCEUX core, bundled Lua 5.1, bundled zlib,
// and FCEUX's built-in PNG snapshot and WAV audio recorders without Qt, SDL,
// OpenGL, X11, or audio device dependencies.

#include <chrono>
#include <cstdarg>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

#include <unistd.h>

#include "types.h"
#include "driver.h"
#include "emufile.h"
#include "fceu.h"
#include "fceulua.h"
#include "file.h"
#include "git.h"
#include "input.h"
#include "movie.h"
#include "palette.h"
#include "version.h"
#include "video.h"
#include "wave.h"
#include "drivers/common/os_utils.h"

extern "C" {
#include "lua.h"
#include "lauxlib.h"
}

namespace fs = std::filesystem;

// Declared in FCEUX core without a shared header across drivers.
extern int luaRunning;
extern int FCEU_LoadLuaCode(const char *filename, const char *arg);
extern void FCEU_ResetPalette(void);

// Globals referenced by FCEUX core / lua-engine.cpp.
int KillFCEUXonFrame = 0;
int pal_emulation = 0;
int dendy = 0;
int eoptions = 0;
int closeFinishedMovie = 0;
bool swapDuty = false;
bool turbo = false;
int32 fps_scale = 256;

namespace {

struct Rgb {
	uint8 r;
	uint8 g;
	uint8 b;
};

Rgb g_palette[256] = {};
uint32 g_joypad = 0;
bool g_exitRequested = false;
bool g_luaError = false;
bool g_quiet = false;
bool g_verbose = false;
bool g_keepCwd = false;
std::string g_origCwd;
std::string g_luaDir;
std::string g_shareLuaDir;

bool onGuiMessage(const char *msg, bool /*isMovieMsg*/) {
	if (g_verbose && msg && msg[0]) {
		fprintf(stderr, "[osd] %s\n", msg);
		fflush(stderr);
	}
	// Suppress video-buffer OSD text so screenshots stay pixel-clean.
	return true;
}

void cleanupWaveOnExit() {
	if (FCEUI_WaveRecordRunning()) {
		FCEUI_EndWaveRecord();
	}
}

void appendLuaPackagePath(lua_State *L, const std::string &dir) {
	if (!L || dir.empty()) return;
	lua_getglobal(L, "package");
	if (!lua_istable(L, -1)) {
		lua_pop(L, 1);
		return;
	}
	lua_getfield(L, -1, "path");
	const char *cur = lua_tostring(L, -1);
	std::string next = cur ? cur : "";
	std::string entry = dir + "/?.lua";
	if (next.find(entry) == std::string::npos) {
		if (!next.empty()) next += ";";
		next += entry;
		lua_pushlstring(L, next.data(), next.size());
		lua_setfield(L, -3, "path");
	}
	lua_pop(L, 2);
}

bool luaHasCallbacks() {
	lua_State *L = FCEU_GetLuaState();
	if (!L) return false;
	static const char *const kKeys[] = {
		"CALL_BEFOREEMULATION",
		"CALL_AFTEREMULATION",
		"FCEU.GUI",
	};
	for (const char *k : kKeys) {
		lua_getfield(L, LUA_REGISTRYINDEX, k);
		bool isFn = lua_isfunction(L, -1);
		lua_pop(L, 1);
		if (isFn) return true;
	}
	static const char *const kHookTables[] = {
		"MEMHOOK_READ",
		"MEMHOOK_WRITE",
		"MEMHOOK_EXEC",
	};
	for (const char *k : kHookTables) {
		lua_getfield(L, LUA_REGISTRYINDEX, k);
		if (lua_istable(L, -1)) {
			lua_pushnil(L);
			if (lua_next(L, -2) != 0) {
				lua_pop(L, 3);
				return true;
			}
		}
		lua_pop(L, 1);
	}
	return false;
}

std::string resolveExeDir() {
	std::error_code ec;
	fs::path exe = fs::read_symlink("/proc/self/exe", ec);
	if (ec) return "";
	return exe.parent_path().string();
}

std::string toAbsPath(const std::string &p) {
	if (p.empty()) return "";
	std::error_code ec;
	fs::path abs = fs::weakly_canonical(fs::absolute(fs::path(p), ec), ec);
	if (ec) return p;
	return abs.string();
}

bool loadPaletteFile(const std::string &pathArg, const std::string &sharePalDir) {
	std::vector<std::string> candidates;
	candidates.push_back(pathArg);
	if (!sharePalDir.empty()) {
		candidates.push_back(sharePalDir + "/" + pathArg);
		candidates.push_back(sharePalDir + "/" + pathArg + ".pal");
	}
	for (const std::string &cand : candidates) {
		std::ifstream in(cand, std::ios::binary);
		if (!in) continue;
		std::vector<uint8> data((std::istreambuf_iterator<char>(in)),
		                        std::istreambuf_iterator<char>());
		if (data.size() >= 64 * 3) {
			int entries = static_cast<int>(data.size() / 3);
			if (entries > 512) entries = 512;
			if (entries != 64 && entries != 512) entries = 64;
			FCEUI_SetUserPalette(data.data(), entries);
			return true;
		}
	}
	fprintf(stderr, "Failed to load palette file: %s\n", pathArg.c_str());
	return false;
}

bool parseInt(const char *s, int &out) {
	if (!s || !*s) return false;
	char *end = nullptr;
	long v = std::strtol(s, &end, 10);
	if (*end != '\0') return false;
	out = static_cast<int>(v);
	return true;
}

bool isBoolLiteral(const char *s) {
	if (!s) return false;
	return strcmp(s, "0") == 0 || strcmp(s, "1") == 0 ||
	       strcmp(s, "true") == 0 || strcmp(s, "false") == 0;
}

bool parseBoolVal(const char *s) {
	return strcmp(s, "1") == 0 || strcmp(s, "true") == 0;
}

void printUsage(const char *prog) {
	printf(
		"%s (headless CLI driver)\n"
		"Usage: %s [options] <rom.nes|rom.nsf>\n"
		"\n"
		"Execution:\n"
		"  --loadlua <file>       Load and execute a Lua 5.1 script\n"
		"  --luaargs <string>     String passed as global 'arg' to Lua\n"
		"  --keep-cwd             Keep caller working directory when loading Lua\n"
		"  --frames <N>           Run at most N frames\n"
		"  --movielength <N>      Alias for --frames N\n"
		"  --playmov <file>       Play an .fm2 movie (read-only)\n"
		"  --loadstate <file|0-9> Load savestate file or slot before running\n"
		"  --snapshot <file.png>  Save final frame PNG (requires --frames >= 1)\n"
		"  --basedir <dir>        FCEUX base directory (default: $HOME/.fceux)\n"
		"\n"
		"Video / PPU / Region:\n"
		"  --newppu [0|1]         Use cycle-accurate New PPU (default: 0)\n"
		"  --nospritelim [0|1]    Disable 8-sprites-per-scanline limit (default: 0)\n"
		"  --pal [0|1]            Force PAL mode (default: auto from ROM)\n"
		"  --ntsc                 Force NTSC mode\n"
		"  --palette, -p <file>   Load 64- or 512-color .pal (or name in share/fceux/palettes)\n"
		"  --slstart <0-239>      First rendered scanline (default: 0)\n"
		"  --slend <0-239>        Last rendered scanline (default: 239)\n"
		"\n"
		"Audio:\n"
		"  --sound, -s <0|1>      Enable sound emulation (default: 1)\n"
		"  --soundrate <Hz>       Sample rate in Hz (default: 44100)\n"
		"  --soundq <0|1|2>       Sound quality: 0=low, 1=high, 2=highest (default: 1)\n"
		"  --soundrecord <wav>    Record mono 16-bit PCM WAV\n"
		"  --soundlog <wav>       Alias for --soundrecord\n"
		"  --volume <0-150>       Master volume (default: 150)\n"
		"  --square1vol <0-256>   Pulse 1 volume (default: 256)\n"
		"  --square2vol <0-256>   Pulse 2 volume (default: 256)\n"
		"  --trianglevol <0-256>  Triangle volume (default: 256)\n"
		"  --noisevol <0-256>     Noise volume (default: 256)\n"
		"  --pcmvol <0-256>       DMC/PCM volume (default: 256)\n"
		"  --lowpass [0|1]        Low-pass filter (default: 0)\n"
		"\n"
		"Misc:\n"
		"  --nogui, --no-config   Accepted for CLI compatibility\n"
		"  --quiet, -q            Suppress FCEUX info messages on stderr\n"
		"  --verbose, -v          Also log OSD messages to stderr\n"
		"  --version              Print FCEUX version and exit\n"
		"  --help, -h             Show this help message\n",
		FCEU_NAME_AND_VERSION, prog);
}

} // namespace

// ---------------------------------------------------------------------------
// Driver callbacks required by FCEUX core & lua-engine.cpp
// ---------------------------------------------------------------------------

void fceuWrapperRequestAppExit(void) {
	g_exitRequested = true;
}

void PrintToWindowConsole(intptr_t /*hDlgAsInt*/, const char *str) {
	if (!str) return;
	// FCEUX's Lua print() appends CRLF for the Win32 textbox; emit LF on POSIX.
	for (const char *p = str; *p; ++p) {
		if (p[0] == '\r' && p[1] == '\n') continue;
		fputc(static_cast<unsigned char>(*p), stdout);
	}
	fflush(stdout);
}

int LuaPrintfToWindowConsole(const char *__restrict format, ...) throw() {
	char buf[2048];
	va_list ap;
	va_start(ap, format);
	int n = vsnprintf(buf, sizeof(buf), format, ap);
	va_end(ap);
	if (strstr(buf, "Lua thread bombed out") ||
	    strstr(buf, "Lua error") ||
	    strstr(buf, "Failed to compile")) {
		g_luaError = true;
	} else {
		fputs(buf, stderr);
		fflush(stderr);
	}
	return n;
}

static int headlessLuaExit(lua_State * /*L*/) {
	// Upstream lua-engine.cpp returns early from FCEU_LuaFrameBoundary() when
	// luaRunning is false, skipping its exitScheduled check in callback-only
	// scripts (e.g. emu.registerafter without a frameadvance loop).
	g_exitRequested = true;
	return 0;
}

static void overrideLuaExit(lua_State *L, const char *tableName) {
	if (!L) return;
	lua_getglobal(L, tableName);
	if (lua_istable(L, -1)) {
		lua_pushcfunction(L, headlessLuaExit);
		lua_setfield(L, -2, "exit");
	}
	lua_pop(L, 1);
}

void WinLuaOnStart(intptr_t /*hDlgAsInt*/) {
	if (g_keepCwd && !g_origCwd.empty()) {
		if (chdir(g_origCwd.c_str()) != 0) {
			fprintf(stderr, "Warning: failed to restore cwd to %s\n", g_origCwd.c_str());
		}
	}
	lua_State *L = FCEU_GetLuaState();
	appendLuaPackagePath(L, g_luaDir);
	appendLuaPackagePath(L, g_shareLuaDir);
	overrideLuaExit(L, "emu");
	overrideLuaExit(L, "FCEU");
}

void WinLuaOnStop(intptr_t /*hDlgAsInt*/) {}

uint32 GetGamepadPressedImmediate(void) {
	return g_joypad;
}

FILE *FCEUD_UTF8fopen(const char *fn, const char *mode) {
	return std::fopen(fn, mode);
}

EMUFILE_FILE *FCEUD_UTF8_fstream(const char *fn, const char *m) {
	return new EMUFILE_FILE(fn, m);
}

ArchiveScanRecord FCEUD_ScanArchive(std::string /*fname*/) {
	return ArchiveScanRecord();
}

FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord & /*asr*/, std::string & /*fname*/, int /*innerIndex*/) {
	return nullptr;
}

FCEUFILE *FCEUD_OpenArchiveIndex(ArchiveScanRecord & /*asr*/, std::string & /*fname*/, int /*innerIndex*/, int * /*userCancel*/) {
	return nullptr;
}

FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord & /*asr*/, std::string & /*fname*/, std::string * /*innerFilename*/) {
	return nullptr;
}

FCEUFILE *FCEUD_OpenArchive(ArchiveScanRecord & /*asr*/, std::string & /*fname*/, std::string * /*innerFilename*/, int * /*userCancel*/) {
	return nullptr;
}

const char *FCEUD_GetCompilerString() {
	return "gcc " __VERSION__ " (headless)";
}

void FCEUD_SetPalette(uint8 index, uint8 r, uint8 g, uint8 b) {
	g_palette[index].r = r;
	g_palette[index].g = g;
	g_palette[index].b = b;
}

void FCEUD_GetPalette(uint8 index, uint8 *r, uint8 *g, uint8 *b) {
	*r = g_palette[index].r;
	*g = g_palette[index].g;
	*b = g_palette[index].b;
}

void FCEUD_PrintError(const char *s) {
	if (s) {
		fprintf(stderr, "FCEUX error: %s\n", s);
		fflush(stderr);
	}
}

void FCEUD_Message(const char *s) {
	if (!g_quiet && s) {
		fputs(s, stderr);
		fflush(stderr);
	}
}

int FCEUD_SendData(void * /*data*/, uint32 /*len*/) { return 0; }
int FCEUD_RecvData(void * /*data*/, uint32 /*len*/) { return 0; }
void FCEUD_NetplayText(uint8 * /*text*/) {}
void FCEUD_NetworkClose(void) {}

void FCEUD_BlitScreen(uint8 * /*XBuf*/) {}
void FCEUD_BlitScreenDummy(void) {}

uint64 FCEUD_GetTime(void) {
	using namespace std::chrono;
	return static_cast<uint64>(
		duration_cast<microseconds>(steady_clock::now().time_since_epoch()).count());
}

uint64 FCEUD_GetTimeFreq(void) {
	return 1000000ULL;
}

void FCEUD_SoundToggle(void) {}
void FCEUD_SoundVolumeAdjust(int /*n*/) {}

void FCEUD_SaveStateAs(void) {}
void FCEUD_LoadStateFrom(void) {}

void FCEUD_SetInput(bool fourscore, bool /*microphone*/, ESI port0, ESI port1, ESIFC fcexp) {
	FCEUI_SetInputFourscore(fourscore);
	if (fourscore) {
		FCEUI_SetInput(0, SI_GAMEPAD, &g_joypad, 0);
		FCEUI_SetInput(1, SI_GAMEPAD, &g_joypad, 0);
	} else {
		FCEUI_SetInput(0, port0, port0 == SI_GAMEPAD ? static_cast<void *>(&g_joypad) : nullptr, 0);
		FCEUI_SetInput(1, port1, port1 == SI_GAMEPAD ? static_cast<void *>(&g_joypad) : nullptr, 0);
	}
	FCEUI_SetInputFC(fcexp, nullptr, 0);
}

void FCEUD_MovieRecordTo(void) {}
void FCEUD_MovieReplayFrom(void) {}
void FCEUD_LuaRunFrom(void) {}

bool FCEUD_ShouldDrawInputAids() { return false; }
void FCEUD_OnCloseGame(void) {}

void FCEUD_AviRecordTo(void) {}
void FCEUD_AviStop(void) {}

int FCEUI_AviBegin(const char * /*fname*/) { return 0; }
void FCEUI_AviEnd(void) {}
void FCEUI_AviVideoUpdate(const unsigned char * /*buffer*/) {}
void FCEUI_AviSoundUpdate(void * /*soundData*/, int /*soundLen*/) {}
bool FCEUI_AviIsRecording() { return false; }
bool FCEUI_AviEnableHUDrecording() { return false; }
void FCEUI_SetAviEnableHUDrecording(bool /*enable*/) {}
bool FCEUI_AviDisableMovieMessages() { return true; }
void FCEUI_SetAviDisableMovieMessages(bool /*disable*/) {}

void RefreshThrottleFPS(void) {}
void FCEUI_UseInputPreset(int /*preset*/) {}

void GetMouseData(uint32 (&d)[3]) {
	d[0] = 0;
	d[1] = 0;
	d[2] = 0;
}

unsigned int *GetKeyboard(void) {
	static unsigned int keys[512] = {};
	return keys;
}

void FCEUD_SetEmulationSpeed(int /*cmd*/) {}
void FCEUD_TurboOn(void) { turbo = true; }
void FCEUD_TurboOff(void) { turbo = false; }
void FCEUD_TurboToggle(void) { turbo = !turbo; }

int FCEUD_ShowStatusIcon(void) { return 0; }
void FCEUD_ToggleStatusIcon(void) {}
void FCEUD_HideMenuToggle(void) {}
void FCEUD_CmdOpen(void) {}

void FCEUD_DebugBreakpoint(int /*bp_num*/) {}
void FCEUD_TraceInstruction(uint8 * /*opcode*/, int /*size*/) {}
void FCEUD_FlushTrace() {}
void FCEUD_UpdateNTView(int /*scanline*/, bool /*drawall*/) {}
void FCEUD_UpdatePPUView(int /*scanline*/, bool /*drawall*/) {}
void FCEUD_UpdatePPUView(int /*scanline*/, int /*drawall*/) {}

bool FCEUD_PauseAfterPlayback() { return false; }
void FCEUD_VideoChanged() {}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

int main(int argc, char **argv) {
	std::string romPath;
	std::string luaPath;
	std::string luaArgs;
	std::string moviePath;
	std::string statePath;
	std::string wavePath;
	std::string palettePath;
	std::string snapshotPath;
	std::string baseDir;

	int maxFrames = -1;
	int useNewPpu = 0;
	int noSpriteLim = 0;
	int palOverride = -1; // -1 = auto, 0 = NTSC, 1 = PAL
	int slStart = 0;
	int slEnd = 239;
	int soundEnable = 1;
	int soundRate = 44100;
	int soundQuality = 1;
	int volume = 150;
	int square1Vol = 256;
	int square2Vol = 256;
	int triangleVol = 256;
	int noiseVol = 256;
	int pcmVol = 256;
	int lowPass = 0;

	for (int i = 1; i < argc; ++i) {
		std::string arg = argv[i];
		std::string eqVal;
		bool hasEq = false;
		if (arg.rfind("--", 0) == 0) {
			size_t pos = arg.find('=');
			if (pos != std::string::npos) {
				eqVal = arg.substr(pos + 1);
				arg = arg.substr(0, pos);
				hasEq = true;
			}
		}

		auto needVal = [&](const char *name) -> const char * {
			if (hasEq) return eqVal.c_str();
			if (i + 1 >= argc) {
				fprintf(stderr, "Missing value for %s\n", name);
				std::exit(2);
			}
			return argv[++i];
		};

		auto optBool = [&]() -> int {
			if (hasEq) return parseBoolVal(eqVal.c_str()) ? 1 : 0;
			if (i + 1 < argc && isBoolLiteral(argv[i + 1])) {
				return parseBoolVal(argv[++i]) ? 1 : 0;
			}
			return 1;
		};

		auto needInt = [&](const char *name, int &dst) {
			const char *v = needVal(name);
			if (!parseInt(v, dst)) {
				fprintf(stderr, "Invalid integer for %s: %s\n", name, v);
				std::exit(2);
			}
		};

		if (arg == "--help" || arg == "-h") {
			printUsage(argv[0]);
			return 0;
		} else if (arg == "--version") {
			printf("%s (headless)\n", FCEU_NAME_AND_VERSION);
			return 0;
		} else if (arg == "--loadlua") {
			luaPath = needVal("--loadlua");
		} else if (arg == "--luaargs") {
			luaArgs = needVal("--luaargs");
		} else if (arg == "--keep-cwd") {
			g_keepCwd = (optBool() != 0);
		} else if (arg == "--frames" || arg == "--movielength") {
			needInt(arg.c_str(), maxFrames);
		} else if (arg == "--playmov") {
			moviePath = needVal("--playmov");
		} else if (arg == "--loadstate") {
			statePath = needVal("--loadstate");
		} else if (arg == "--snapshot") {
			snapshotPath = needVal("--snapshot");
		} else if (arg == "--basedir" || arg == "--config-dir") {
			baseDir = needVal(arg.c_str());
		} else if (arg == "--newppu") {
			useNewPpu = optBool();
		} else if (arg == "--nospritelim") {
			noSpriteLim = optBool();
		} else if (arg == "--pal") {
			palOverride = optBool();
		} else if (arg == "--ntsc") {
			palOverride = 0;
		} else if (arg == "--palette" || arg == "-p") {
			palettePath = needVal(arg.c_str());
		} else if (arg == "--slstart") {
			needInt("--slstart", slStart);
		} else if (arg == "--slend") {
			needInt("--slend", slEnd);
		} else if (arg == "--sound" || arg == "-s") {
			needInt(arg.c_str(), soundEnable);
		} else if (arg == "--soundrate") {
			needInt("--soundrate", soundRate);
		} else if (arg == "--soundq") {
			needInt("--soundq", soundQuality);
		} else if (arg == "--soundrecord" || arg == "--soundlog") {
			wavePath = needVal(arg.c_str());
		} else if (arg == "--volume") {
			needInt("--volume", volume);
		} else if (arg == "--square1vol") {
			needInt("--square1vol", square1Vol);
		} else if (arg == "--square2vol") {
			needInt("--square2vol", square2Vol);
		} else if (arg == "--trianglevol") {
			needInt("--trianglevol", triangleVol);
		} else if (arg == "--noisevol") {
			needInt("--noisevol", noiseVol);
		} else if (arg == "--pcmvol") {
			needInt("--pcmvol", pcmVol);
		} else if (arg == "--lowpass") {
			lowPass = optBool();
		} else if (arg == "--quiet" || arg == "-q") {
			g_quiet = true;
		} else if (arg == "--verbose" || arg == "-v") {
			g_verbose = true;
			g_quiet = false;
		} else if (arg == "--nogui" || arg == "--no-config") {
			(void)optBool();
		} else if (arg == "--fullscreen" || arg == "--frameskip") {
			(void)needVal(arg.c_str());
		} else if (arg == "--") {
			if (i + 1 < argc) romPath = argv[++i];
			break;
		} else if (!arg.empty() && arg[0] == '-') {
			fprintf(stderr, "Unknown option: %s\n", arg.c_str());
			return 2;
		} else if (romPath.empty()) {
			romPath = arg;
		} else {
			fprintf(stderr, "Unexpected positional argument: %s\n", arg.c_str());
			return 2;
		}
	}

	if (romPath.empty()) {
		printUsage(argv[0]);
		return 2;
	}

	if (maxFrames < 0 && luaPath.empty() && moviePath.empty()) {
		fprintf(stderr, "Error: specify at least one of --frames, --loadlua, or --playmov.\n");
		return 2;
	}

	if (!wavePath.empty() && (!soundEnable || soundRate <= 0)) {
		fprintf(stderr, "Error: --soundrecord requires sound enabled with --soundrate > 0.\n");
		return 2;
	}

	std::error_code ec;
	g_origCwd = fs::current_path(ec).string();
	const std::string exeDir = resolveExeDir();
	const std::string sharePalDir = exeDir.empty() ? "" : (exeDir + "/share/fceux/palettes");
	g_shareLuaDir = exeDir.empty() ? "" : (exeDir + "/share/fceux/luaScripts");

	if (baseDir.empty()) {
		const char *home = std::getenv("HOME");
		baseDir = (home && *home) ? (std::string(home) + "/.fceux") : "/tmp/fceux";
	}
	baseDir = toAbsPath(baseDir);
	fceu_mkpath(baseDir.c_str());
	for (const char *sub : {"fcs", "snaps", "sav", "cheats", "movies", "tools"}) {
		std::string d = baseDir + "/" + sub;
		fceu_mkpath(d.c_str());
	}

	const std::string romAbs = toAbsPath(romPath);
	const std::string luaAbs = toAbsPath(luaPath);
	const std::string movieAbs = toAbsPath(moviePath);
	const std::string waveAbs = toAbsPath(wavePath);
	const std::string snapshotAbs = toAbsPath(snapshotPath);
	if (!luaAbs.empty()) {
		g_luaDir = fs::path(luaAbs).parent_path().string();
	}

	std::atexit(cleanupWaveOnExit);

	if (!FCEUI_Initialize()) {
		fprintf(stderr, "FCEUI_Initialize failed.\n");
		return 1;
	}

	FCEUI_SetBaseDirectory(baseDir);
	vidGuiMsgEna = false;
	FCEU_SetGuiMessageHandler(onGuiMessage);
	FCEUI_SetRenderedLines(slStart, slEnd, slStart, slEnd);
	FCEUI_DisableSpriteLimitation(noSpriteLim);

	FCEUI_SetSoundVolume(volume);
	FCEUI_SetSoundQuality(soundQuality);
	FCEUI_Sound(soundEnable ? soundRate : 0);
	FCEUI_SetSquare1Volume(square1Vol);
	FCEUI_SetSquare2Volume(square2Vol);
	FCEUI_SetTriangleVolume(triangleVol);
	FCEUI_SetNoiseVolume(noiseVol);
	FCEUI_SetPCMVolume(pcmVol);
	FCEUI_SetLowPass(lowPass);

	FCEUD_SetInput(false, false, SI_GAMEPAD, SI_GAMEPAD, SIFC_NONE);

	newppu = useNewPpu ? 1 : 0;
	if (palOverride >= 0) {
		FCEUI_SetVidSystem(palOverride);
	}

	FCEUGI *gi = FCEUI_LoadGame(romAbs.c_str(), palOverride < 0 ? 1 : 0, g_quiet);
	if (!gi) {
		fprintf(stderr, "Failed to load ROM: %s\n", romAbs.c_str());
		FCEUI_Kill();
		return 1;
	}

	if (palOverride >= 0) {
		FCEUI_SetRegion(palOverride ? 1 : 0, 0);
	}

	if (!palettePath.empty()) {
		if (!loadPaletteFile(palettePath, sharePalDir)) {
			FCEUI_CloseGame();
			FCEUI_Kill();
			return 1;
		}
	} else {
		FCEU_ResetPalette();
	}

	if (!statePath.empty()) {
		if (statePath.size() == 1 && statePath[0] >= '0' && statePath[0] <= '9' &&
		    !fs::exists(statePath, ec)) {
			FCEUI_SelectState(statePath[0] - '0', 0);
			FCEUI_LoadState(nullptr, false);
		} else {
			std::string stateAbs = toAbsPath(statePath);
			if (!fs::exists(stateAbs, ec)) {
				fprintf(stderr, "Savestate file not found: %s\n", stateAbs.c_str());
				FCEUI_CloseGame();
				FCEUI_Kill();
				return 1;
			}
			FCEUI_LoadState(stateAbs.c_str(), false);
		}
	}

	if (!movieAbs.empty()) {
		if (!FCEUI_LoadMovie(movieAbs.c_str(), true, 0)) {
			fprintf(stderr, "Failed to load movie: %s\n", movieAbs.c_str());
			FCEUI_CloseGame();
			FCEUI_Kill();
			return 1;
		}
	}

	if (!waveAbs.empty()) {
		if (!FCEUI_BeginWaveRecord(waveAbs.c_str())) {
			fprintf(stderr, "Failed to open WAV output: %s\n", waveAbs.c_str());
			FCEUI_CloseGame();
			FCEUI_Kill();
			return 1;
		}
	}

	bool hasLua = false;
	bool luaCallbackOnly = false;
	if (!luaAbs.empty()) {
		if (!FCEU_LoadLuaCode(luaAbs.c_str(), luaArgs.empty() ? nullptr : luaArgs.c_str())) {
			fprintf(stderr, "Failed to load Lua script: %s\n", luaAbs.c_str());
			cleanupWaveOnExit();
			FCEUI_CloseGame();
			FCEUI_Kill();
			return 1;
		}
		hasLua = true;
		// If the script's top-level coroutine already returned without calling
		// emu.frameadvance(), stay alive only while registered callbacks exist.
		if (!luaRunning && luaHasCallbacks()) {
			luaCallbackOnly = true;
		}
	}

	int frames = 0;
	while (!g_exitRequested && !g_luaError) {
		if (maxFrames >= 0 && frames >= maxFrames) break;
		if (!movieAbs.empty() && maxFrames < 0 && !hasLua && FCEUMOV_IsFinished()) break;
		if (hasLua && maxFrames < 0) {
			if (luaCallbackOnly) {
				if (!luaHasCallbacks()) break;
			} else if (!luaRunning) {
				break;
			}
		}

		if (maxFrames > 0 && frames == maxFrames - 1 && !snapshotAbs.empty()) {
			FCEUI_SetSnapshotAsName(snapshotAbs);
			FCEUI_SaveSnapshotAs();
		}

		uint8 *gfx = nullptr;
		int32 *sound = nullptr;
		int32 ssize = 0;
		FCEUI_Emulate(&gfx, &sound, &ssize, 0);
		++frames;
	}

	cleanupWaveOnExit();
	if (hasLua) {
		FCEU_LuaStop();
	}
	FCEUI_CloseGame();
	FCEUI_Kill();

	return g_luaError ? 1 : 0;
}
