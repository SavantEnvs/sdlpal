/* desc.dat object-description loader: ui.c PAL_LoadObjectDesc (+ codepage detection). */
#include "fuzz_common.h"
#include "ui.h"
int LLVMFuzzerInitialize(int *argc, char ***argv) { fz_init(); return 0; }
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  fz_write("desc.dat", data, size);
  LPOBJECTDESC d = PAL_LoadObjectDesc("desc.dat");
  for (WORD id = 0; id < 0x200; id += 0x3d) (void)PAL_GetObjectDesc(d, id);
  PAL_FreeObjectDesc(d);
  return 0;
}
