#!/bin/bash
# test-zlib.sh: c4/tests/ztest.c -- checksums, deflate at every level and
# strategy, three wrappers, inflate in small pieces, gzip files -- under C4IX
# at 32 and at 64 bits, and at 64 built LP64 (-mlp64, against the LP64 libc
# and libz): what gcc's build of the same source prints. Run from c4's root
# (make test-zlib). Its disks, links to the images' files, stay in
# .zlib/disk32, .zlib/disk64 and .zlib/disklp64.
fail=0
.zlib/host/ztest > .zlib/ztest.host || exit 1
for b in 32 64 lp64; do
  if [ $b = 32 ]; then D0=src/c4bb/images/disk; H=./c4pc-host; K=src/c4bb/images/c4ix32.c4r
  else D0=.c4pc/disk64; H=./c4pc-host64w; K=$D0/c4ix.c4r; fi
  python3 -I ports/zlib/c4/tests/mkdisk.py $D0 .zlib/disk$b .zlib/$b/ztest.c4r || exit 1
  printf '/bin/ztest\nshutdown\n' | timeout 600 $H -s --mmu -hz 200 -m 160 -d .zlib/disk$b $K 2>/dev/null | tr -d '\r' |
    sed -n '/zlib [0-9]/,/^ztest: done/p' | sed '1s/^.*\(zlib [0-9]\)/\1/' > .zlib/ztest.$b
  case $b in 32) n="32 bits";; 64) n="64 bits";; *) n="64 bits LP64";; esac
  if cmp -s .zlib/ztest.host .zlib/ztest.$b; then echo "test-zlib: $n: $(grep -c . .zlib/ztest.$b) lines as gcc's OK"
  else echo "test-zlib: $n FAILED"; diff .zlib/ztest.host .zlib/ztest.$b | head -20; fail=1; fi
done
[ $fail = 0 ] && rm -rf .zlib/disk32 .zlib/disk64 .zlib/disklp64
exit $fail
