/* sdlpal.cfg parser: palcfg.c PAL_LoadConfig(TRUE) reads ./sdlpal.cfg (PAL_CONFIG_PREFIX). */
#include "fuzz_common.h"
int LLVMFuzzerInitialize(int *argc, char ***argv) { fz_init(); return 0; }
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  fz_write("sdlpal.cfg", data, size);
  PAL_FreeConfig();
  PAL_LoadConfig(TRUE);
  return 0;
}
