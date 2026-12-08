/* BDF user font loader: font.c PAL_InitFont with cfg->pszFontFile (PAL_LoadUserFont), loading
 * the input file itself. File-input driver, one process per input: the loader calls
 * TerminateOnError() -> exit() on an unsupported CHARSET_REGISTRY or a SIZE other than 15/16,
 * which libFuzzer would count as a crash. */
#include "main.h"
#include "font.h"
int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: %s <font.bdf>\n", argv[0]); return 2; }
  PAL_LoadConfig(FALSE);
  CONFIGURATION cfg = gConfig;
  cfg.pszMsgFile = (char *)"none.msg"; /* non-NULL: skip the embedded wor16 font */
  cfg.pszFontFile = argv[1];
  PAL_InitFont(&cfg);
  for (WCHAR c = 0x20; c < 0x80; c += 9) (void)PAL_CharWidth(c);
  for (WCHAR c = 0x4e00; c < 0x5000; c += 17) (void)PAL_CharWidth(c);
  PAL_FreeFont();
  return 0;
}
