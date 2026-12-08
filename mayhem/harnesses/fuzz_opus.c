/* Bundled libopusfile (+ libogg, celt/silk), as used by opusplay.c. */
#include <stdint.h>
#include <stdlib.h>
#include "opusfile.h"
static opus_int16 pcm[120 * 48 * 2];
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  int err;
  OggOpusFile *of = op_open_memory(data, size, &err);
  if (!of) return 0;
  (void)op_head(of, -1);
  (void)op_tags(of, -1);
  for (int i = 0; i < 64; i++)
    if (op_read_stereo(of, pcm, sizeof pcm / sizeof pcm[0]) <= 0) break;
  if (op_seekable(of)) (void)op_pcm_seek(of, 0);
  op_free(of);
  return 0;
}
