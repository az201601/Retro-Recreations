/* Minimal SDL header stub for compiling FCEUX core's legacy sdl.h include path
 * in a 100% headless build. Core does not call SDL functions in this build;
 * this only satisfies header-level macro/type declarations.
 */
#ifndef FCEUX_HEADLESS_SDL_H_STUB
#define FCEUX_HEADLESS_SDL_H_STUB

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SDL_USEREVENT 0x8000

typedef uint32_t Uint32;
typedef int32_t Sint32;
typedef uint8_t Uint8;

#ifdef __cplusplus
}
#endif

#endif
