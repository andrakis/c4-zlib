# c4.mk -- zlib's part of c4's Makefile. c4 includes it from ports/zlib/c4.mk,
# its submodule, and runs it from c4's root, with c4's tools and variables
# (ports/README.md in c4). Without it, c4 builds everything else.

# libz is upstream's units as they are, compiled by c4lc against C4IX's libc,
# with the switches its ./configure gives a Unix (ZL_DEFS: c4/README.md). A
# static library, one object, which a program links whole: c4rlink keeps only
# the functions it reaches. Twice: .zlib/32 for the 32-bit disk, and .zlib/64
# for c4pc's 64-bit one, which takes it from there (c4-images.sh c4ix64). A
# port that uses it compiles with $(ZL_CFLAGS), so that zlib.h means there
# what it means here. At 64 bits also .zlib/lp64, the same units -mlp64 (a
# 4-byte int, c4's plan-lp64 L8c), for LP64 programs: the 64-bit disk keeps
# it in $T/lib/lp64, beside libc's LP64 copy.
ZL        := ports/zlib
ZL_UNITS  := $(shell cat $(ZL)/c4/units.txt)
ZL_HDRS   := $(wildcard $(ZL)/*.h) \
             $(wildcard src/c4ix/libc/include/*.h src/c4ix/libc/include/sys/*.h)
ZL_DEFS   := -D HAVE_UNISTD_H=1 -D HAVE_STDARG_H=1
ZL_CFLAGS := -I $(ZL) $(ZL_DEFS)
ZL_FLAGS  := -O $(IMG_G) -mfuse -conforming -fno-builtin -c -D __C4IX_UNSIGNED_SIZE_T=2 $(ZL_CFLAGS) -I src/c4ix/libc/include
define ZL_RULES
.zlib/$(1)/%.c4o: $$(ZL)/%.c $$(ZL_HDRS) $$(C4LC_LISP) .img_g | $(3)
	@mkdir -p .zlib/$(1)
	$(2) $$(ZL_FLAGS) $(5) $$< $$@ > /dev/null
.zlib/$(1)/libz.c4l: $$(ZL_UNITS:%=.zlib/$(1)/%.c4o) | $(4)
	./$(4) -r $$^ -o $$@ > /dev/null
endef
# at 64 bits crc32's words are 8-byte unsigned longs, not 4-byte unsigneds,
# which c4lc keeps in 8 bytes there (c4/README.md); under -mlp64 an unsigned
# is 4 bytes, and the word is 8 as x86-64's
$(eval $(call ZL_RULES,32,$(call lc32,-c 400000),$(LC32_BIN),c4rlink32,))
$(eval $(call ZL_RULES,64,$(call lc64,-c 400000),$(LC64_BIN),c4rlink,-D Z_TESTW=8))
$(eval $(call ZL_RULES,lp64,$(call lc64,-c 400000),$(LC64_BIN),c4rlink,-mlp64 -D Z_TESTW=8))
zlib-objs: .zlib/32/libz.c4l
PORT_OBJS += zlib-objs
PHONY += zlib-objs
.c4pc/disk64.tar: .zlib/64/libz.c4l .zlib/lp64/libz.c4l

# ... and by gcc for the host, 32-bit as c4 is, for test-zlib's reference
ZL_HOSTCC := gcc -m32 -O1 -w -fno-pie $(ZL_CFLAGS)
.zlib/host/%.o: $(ZL)/%.c $(ZL_HDRS)
	@mkdir -p .zlib/host
	$(ZL_HOSTCC) -c $< -o $@
.zlib/host/libz.a: $(ZL_UNITS:%=.zlib/host/%.o)
	rm -f $@ && ar rcs $@ $^

# test-zlib: c4/tests/ztest.c at both word sizes, and LP64 at 64, held to
# gcc's answers
.zlib/host/ztest: $(ZL)/c4/tests/ztest.c .zlib/host/libz.a
	$(ZL_HOSTCC) -no-pie -o $@ $^
define ZL_TEST
.zlib/$(1)/ztest.c4r: $$(ZL)/c4/tests/ztest.c .zlib/$(1)/libz.c4l $$(ZL_HDRS) $$(C4LC_LISP) | $(3) $(4)
	$(2) $$(ZL_FLAGS) $(6) $$< .zlib/$(1)/ztest.c4o > /dev/null
	./$(4) .zlib/$(1)/ztest.c4o .zlib/$(1)/libz.c4l -l $(5)/libc.c4s -o $$@ > /dev/null
endef
$(eval $(call ZL_TEST,32,$(call lc32,-c 400000),$(LC32_BIN),c4rlink32,src/c4bb/images/build/lib,))
$(eval $(call ZL_TEST,64,$(call lc64,-c 400000),$(LC64_BIN),c4rlink,.c4pc/d64/lib,))
$(eval $(call ZL_TEST,lp64,$(call lc64,-c 400000),$(LC64_BIN),c4rlink,.c4pc/d64/lib/lp64,-mlp64))
.zlib/32/ztest.c4r: | c4bb-images
.zlib/64/ztest.c4r .zlib/lp64/ztest.c4r: | .c4pc/disk64.tar
test-zlib: .zlib/host/ztest .zlib/32/ztest.c4r .zlib/64/ztest.c4r .zlib/lp64/ztest.c4r c4bb-images c4pc-host c4pc-host64w .c4pc/disk64.tar
	bash $(ZL)/c4/tests/test-zlib.sh
PORT_TESTS += test-zlib
PHONY += test-zlib
