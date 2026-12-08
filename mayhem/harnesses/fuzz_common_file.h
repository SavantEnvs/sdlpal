/* Shared by the file-input (one process per input) drivers: reads argv[1] into memory. */
#ifndef SDLPAL_FUZZ_COMMON_FILE_H
#define SDLPAL_FUZZ_COMMON_FILE_H
#include <stdio.h>
#include <stdlib.h>
static unsigned char *fz_read_arg(int argc, char **argv, size_t *size) {
  if (argc < 2) { fprintf(stderr, "usage: %s <input-file>\n", argv[0]); exit(2); }
  FILE *fp = fopen(argv[1], "rb");
  if (!fp) { perror(argv[1]); exit(2); }
  size_t cap = 4096, n = 0, r;
  unsigned char *buf = (unsigned char *)malloc(cap);
  while ((r = fread(buf + n, 1, cap - n, fp)) > 0) {
    n += r;
    if (n == cap) buf = (unsigned char *)realloc(buf, cap *= 2);
  }
  fclose(fp);
  *size = n;
  return buf;
}
#endif
