/* Translation message file parser: text.c PAL_InitText with gConfig.pszMsgFile set
 * (PAL_ReadMessageFile, PAL_UnescapeText). PAL_ReadMessageFile writes the [BEGIN LAYOUT]
 * values and fUseCustomScreenLayout into gConfig and PAL_InitText sets dwWordLength, and
 * PAL_FreeText resets none of them: gConfig is restored from a snapshot before every input. */
#include "fuzz_common.h"
static CONFIGURATION cfg;
int LLVMFuzzerInitialize(int *argc, char ***argv) {
  fz_init();
  free(gConfig.pszMsgFile);
  gConfig.pszMsgFile = strdup("input.msg");
  cfg = gConfig;
  return 0;
}
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  gConfig = cfg;
  fz_write("input.msg", data, size);
  if (PAL_InitText() == 0) {
    for (int i = 0; i < 64; i += 7) { (void)PAL_GetWord(i); (void)PAL_GetMsg(i); }
  }
  PAL_FreeText();
  return 0;
}
