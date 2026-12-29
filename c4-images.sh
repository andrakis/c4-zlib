# c4-images.sh c4ix|c4ix64 -- zlib's part of c4's build-images.sh (c4ix) and of
# c4pc's src/c4pc/disk64.sh (c4ix64), which source it from c4's root
# (ports/README.md in c4). No program and nothing on the disk: the static
# library make built (c4.mk), kept beside libc ($PB/lib, and the 64-bit
# disk's $T/lib) for what links with it, NetSurf. At 64 bits its LP64 copy
# (-mlp64, c4's plan-lp64 L8c) too, beside libc's in $T/lib/lp64.
case "$1" in
c4ix)   if [ -f .zlib/32/libz.c4l ]; then keep .zlib/32/libz.c4l lib/libz.c4l; fi ;;
c4ix64) cp .zlib/64/libz.c4l $T/lib/libz.c4l
        mkdir -p $T/lib/lp64 && cp .zlib/lp64/libz.c4l $T/lib/lp64/libz.c4l ;;
esac
