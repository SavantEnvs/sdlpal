# Wrapper around upstream's unix/Makefile (run as `make -C unix -f ../mayhem/objs.mk`):
# builds every project object with upstream's own rules and flags, but stops before the
# final `sdlpal` link (harnesses link the objects themselves) and can print the object list.
include Makefile
.PHONY: objs print-objs
objs: $(OBJFILES)
print-objs:
	@echo $(OBJFILES)
# DOSBox OPL's InitTables() computes member offsets through a null `Chip *` (an offsetof idiom)
# from a static initializer, which UBSan's `null` check stops at process start-up in every
# binary. Relax only the checks that share UBSan's type-mismatch handler (null, alignment,
# object-size, vptr) and pointer-overflow (`null` alone still leaves the handler emitted), only for this one file.
../adplug/dosbox_opls$(INTER).o: override CCFLAGS += -fno-sanitize=null,alignment,object-size,vptr,pointer-overflow
# libogg's ogg_sync_pageseek() forms `oy->data + oy->returned` (NULL + 0) on the first call of
# every stream, so pointer-overflow halts every Ogg/Opus input before any parsing: relax that one
# check for framing.c only.
../liboggvorbis/src/framing$(INTER).o: override CCFLAGS += -fno-sanitize=pointer-overflow
# libogg reads the page header's 32-bit fields as `header[n]<<24` on a promoted int (same as
# upstream libogg), which shifts into the sign bit on every page with a high byte >= 0x80:
# relax shift-base for framing.c only.
../liboggvorbis/src/framing$(INTER).o: override CCFLAGS += -fno-sanitize=shift-base
# libmad's fixed-point decoder left-shifts negative samples by design (layer12.c, layer3.c, ...):
# relax only shift-base, only for libmad.
../libmad/%$(INTER).o: override CCFLAGS += -fno-sanitize=shift-base
# parse_glslp() takes &shader_params[index] on every line, before a `shaders =` line has
# allocated the array (NULL + 0): relax pointer-overflow for glslp.c only.
../glslp$(INTER).o: override CCFLAGS += -fno-sanitize=pointer-overflow
# libmad's polyphase synthesis indexes rows of its 2-D D[][] window table with negative offsets
# (ptr[31 - n] from `*Dptr - po`), in bounds of the table: relax array bounds for synth.c only.
../libmad/synth$(INTER).o: override CCFLAGS += -fno-sanitize=bounds
# libmad's fixed-point DCTs (dct32 in synth.c, fastsdct/sdctII in layer3.c) add and multiply
# mad_fixed_t samples that wrap on loud or garbage frames, by design of the fixed-point math:
# relax signed-integer-overflow for synth.c and layer3.c only.
../libmad/synth$(INTER).o: override CCFLAGS += -fno-sanitize=signed-integer-overflow
../libmad/layer3$(INTER).o: override CCFLAGS += -fno-sanitize=signed-integer-overflow
# op_read_native() is called with a NULL buffer and size 0 to refill, then memcpy()s 0 bytes to
# it: relax nonnull-attribute for opusfile.c only.
../libopusfile/src/opusfile$(INTER).o: override CCFLAGS += -fno-sanitize=nonnull-attribute
