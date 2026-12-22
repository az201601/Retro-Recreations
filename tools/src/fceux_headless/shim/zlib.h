/* Minimal zlib ABI declarations for linking FCEUX core against system libz.so.1
 * on slim images that ship the runtime shared library without zlib1g-dev.
 * Also defines the standard zlib typedefs/macros used by minizip headers so
 * FCEUX's bundled utils/unzip.h parses cleanly.
 */
#ifndef FCEUX_HEADLESS_ZLIB_SHIM_H
#define FCEUX_HEADLESS_ZLIB_SHIM_H

#ifndef _ZLIB_H
#define _ZLIB_H
#endif

#ifdef __cplusplus
extern "C" {
#endif

typedef unsigned char Bytef;
typedef unsigned int uInt;
typedef unsigned long uLong;
typedef unsigned long uLongf;
typedef void *voidp;
typedef void *voidpf;
typedef const void *voidpc;
typedef long z_off_t;

#ifndef OF
#define OF(args) args
#endif
#ifndef ZEXPORT
#define ZEXPORT
#endif
#ifndef Z_ERRNO
#define Z_ERRNO (-1)
#endif

#define Z_OK 0
#define Z_NO_COMPRESSION 0
#define Z_BEST_SPEED 1
#define Z_BEST_COMPRESSION 9
#define Z_DEFAULT_COMPRESSION (-1)

typedef struct gzFile_s *gzFile;

uLong crc32(uLong crc, const Bytef *buf, uInt len);
unsigned long compressBound(unsigned long sourceLen);
int compress(Bytef *dest, uLong *destLen, const Bytef *source, uLong sourceLen);
int compress2(Bytef *dest, uLong *destLen, const Bytef *source, uLong sourceLen, int level);
int uncompress(Bytef *dest, uLong *destLen, const Bytef *source, uLong sourceLen);

gzFile gzopen(const char *path, const char *mode);
int gzgetc(gzFile file);
z_off_t gzseek(gzFile file, z_off_t offset, int whence);
int gzread(gzFile file, voidp buf, unsigned int len);
int gzwrite(gzFile file, voidpc buf, unsigned int len);
int gzclose(gzFile file);

#ifdef __cplusplus
}
#endif

#endif
