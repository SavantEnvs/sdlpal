/* RetroArch shader preset parser: glslp.c parse_glslp + serialize_glslp. */
#include "fuzz_common.h"
#include "glslp.h"
int LLVMFuzzerInitialize(int *argc, char ***argv) { fz_init(); return 0; }
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  GLSLP g;
  memset(&g, 0, sizeof g);
  fz_write("input.glslp", data, size);
  if (parse_glslp("input.glslp", &g)) {
    char *s = serialize_glslp(&g);
    free(s);
  }
  destroy_glslp(&g);
  return 0;
}
