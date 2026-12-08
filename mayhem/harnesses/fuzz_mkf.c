/* MKF archive reader + YJ1 (DOS) / YJ2 (Win95) chunk decompression: palcommon.c
 * PAL_MKFGetChunkCount / PAL_MKFReadChunk / PAL_MKFDecompressChunk. Bit 0 of the first input
 * byte picks the edition: it sets gConfig.fIsWIN95 (which PAL_MKFGetDecompressedSize reads to pick
 * the YJ2 vs "YJ_1" chunk header) and Decompress together, as PAL_InitGlobals (global.c) does. Both
 * are set on every input, so nothing carries over between inputs. Bit 1 picks
 * whether the chunks are also decompressed (the game reads some MKF archives raw, e.g.
 * PAL_MKFReadChunk on sss.mkf/data.mkf, and decompresses others), so the index paths are
 * fuzzed without every mutant ending in the YJ1/YJ2 decoder. */
#include "fuzz_common.h"
static BYTE out[65536];
int LLVMFuzzerInitialize(int *argc, char ***argv) { fz_init(); return 0; }
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  if (size < 1) return -1;
  gConfig.fIsWIN95 = (data[0] & 1) != 0;
  Decompress = gConfig.fIsWIN95 ? YJ2_Decompress : YJ1_Decompress;
  int decompress = (data[0] & 2) != 0;
  fz_write("input.mkf", data + 1, size - 1);
  FILE *fp = fopen("input.mkf", "rb");
  if (!fp) abort();
  INT n = PAL_MKFGetChunkCount(fp);
  for (INT i = 0; i < n && i < 16; i++) {
    (void)PAL_MKFGetChunkSize(i, fp);
    (void)PAL_MKFReadChunk(out, sizeof out, i, fp);
    if (decompress && PAL_MKFGetDecompressedSize(i, fp) > 0)
      (void)PAL_MKFDecompressChunk(out, sizeof out, i, fp);
  }
  fclose(fp);
  return 0;
}
