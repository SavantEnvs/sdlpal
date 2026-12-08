/* Shared setup for the sdlpal harnesses: a private scratch directory under $TMPDIR (cwd and
 * game path), default configuration, and a helper that writes the input to a file there.
 * State kept across inputs: gConfig holds its defaults (re-loaded per input by the config
 * target); the scratch files are rewritten from scratch on every input. */
#ifndef SDLPAL_FUZZ_COMMON_H
#define SDLPAL_FUZZ_COMMON_H
#include "main.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static char fz_dir[1024];

static void fz_init(void) {
  const char *t = getenv("TMPDIR");
  if (!t || !*t) t = "/tmp";
  snprintf(fz_dir, sizeof fz_dir, "%s/sdlpalfz-XXXXXX", t);
  if (!mkdtemp(fz_dir) || chdir(fz_dir) != 0) abort();
  PAL_LoadConfig(FALSE);
}

static void fz_write(const char *name, const uint8_t *data, size_t size) {
  FILE *fp = fopen(name, "wb");
  if (!fp) abort();
  if (size && fwrite(data, 1, size, fp) != size) abort();
  fclose(fp);
}
#endif
