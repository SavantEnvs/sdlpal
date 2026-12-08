/* Embedded game font: font.c PAL_InitFont with no message file (PAL_LoadEmbeddedFont reads
 * wor16.asc, BIG5 character codes, and wor16.fon, the glyph bitmaps, from the game path).
 * Input layout: 2-byte little-endian length of wor16.asc, then wor16.asc, then wor16.fon. */
#include "fuzz_common.h"
#include "font.h"
static CONFIGURATION cfg;
int LLVMFuzzerInitialize(int *argc, char ***argv) {
  fz_init();
  cfg = gConfig;
  cfg.pszMsgFile = NULL;
  cfg.pszFontFile = NULL;
  return 0;
}
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  if (size < 2) return -1;
  size_t n = data[0] | (data[1] << 8);
  data += 2; size -= 2;
  if (n > size) n = size;
  fz_write("wor16.asc", data, n);
  fz_write("wor16.fon", data + n, size - n);
  PAL_InitFont(&cfg);
  for (WCHAR c = 0x4e00; c < 0x5000; c += 17) (void)PAL_CharWidth(c);
  PAL_FreeFont();
  return 0;
}
