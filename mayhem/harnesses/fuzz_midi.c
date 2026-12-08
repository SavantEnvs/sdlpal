/* Standard MIDI file parser used for midi.mkf chunks: native_midi_common.c CreateMIDIEventList. */
#include "fuzz_common.h"
#include "native_midi/native_midi_common.h"
int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
  Uint16 div = 0;
  SDL_RWops *rw = SDL_RWFromConstMem(data, size);
  if (!rw) return 0;
  MIDIEvent *ev = CreateMIDIEventList(rw, &div);
  if (ev) FreeMIDIEventList(ev);
  SDL_RWclose(rw);
  return 0;
}
