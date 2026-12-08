/* Bundled libmad MP3 decoder + SDLPAL resampling glue (libmad/music_mad.c, used by mp3play.c). */
#include "fuzz_common.h"
#include "libmad/music_mad.h"
static Uint8 buf[8192];
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  SDL_AudioSpec spec;
  memset(&spec, 0, sizeof spec);
  spec.format = AUDIO_S16SYS; spec.channels = 2; spec.freq = 44100;
  SDL_RWops *rw = SDL_RWFromConstMem(data, size);
  if (!rw) return 0;
  mad_data *m = mad_openFileRW(rw, &spec, 0);
  mad_start(m);
  for (int i = 0; i < 64 && mad_isPlaying(m); i++) mad_getSamples(m, buf, sizeof buf);
  mad_closeFile(m);
  SDL_RWclose(rw); /* SDL_FreeRW is a no-op under sdl_compat */
  return 0;
}
