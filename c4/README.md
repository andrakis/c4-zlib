# zlib for C4IX

This branch, `c4`, is zlib at upstream's tag `v1.4` (madler/zlib) with
C4IX's port on top. c4 (andrakis/c4) has it as the submodule `ports/zlib`
and includes `c4.mk` from it (c4's `ports/README.md`). NetSurf is what it
is for: its URL database and its messages file.

Upstream's files are as they are, `zconf.h` too. c4lc compiles every unit of
the library as it comes, at 32 and at 64 bits, with what zlib's own
`./configure` would give a Unix, as `-D`s (`ZL_DEFS` in `c4.mk`):

- `STDC`: c4lc defines neither `__STDC__` nor `__STDC_VERSION__`, from
  which `zconf.h` would learn it. Without it zlib takes the compiler for a
  pre-ANSI one: `zconf.h` defines `const` away in every file that includes
  `zlib.h`, and `gzprintf` is a stub that writes nothing.
- `HAVE_UNISTD_H=1`, `HAVE_STDARG_H=1`: `read`, `write`, `lseek` and
  `close` declared, not implicit (at 64 bits an implicit `lseek` would lose
  the top half of its answer), and `gzprintf` variadic.
- `HAVE_VSNPRINTF`: `gzprintf` by `vsnprintf`, which C4IX's libc has;
  zlib looks for it by `__STDC_VERSION__`.

At 64 bits, also `Z_TESTW=8`: crc32 reads its input a word at a time, and
for a compiler that is neither `__x86_64__` nor `__aarch64__` the word is a
4-byte `unsigned`. c4lc's `unsigned` takes eight bytes of memory at 64 bits
(it computes in 32), so each word read so is the wrong four bytes, and every
CRC of more than a few bytes is wrong. `Z_TESTW=8`, zlib's own switch, makes
the word an 8-byte `unsigned long`, as on x86-64.

A port that uses zlib compiles with `$(ZL_CFLAGS)` (`-I ports/zlib` and
`ZL_DEFS`), so that `zlib.h` means the same there. `make test-zlib`
(`c4/tests`) holds both word sizes to gcc's answers. The port is:

| path | what it is |
|---|---|
| `c4.mk` | c4's rules: the library's units by c4lc for 32 and 64 bits (`.zlib/32`, `.zlib/64`) and by `gcc -m32` for the reference (`.zlib/host`) |
| `c4-images.sh` | its part of c4's image builds: the library kept beside libc |
| `c4/units.txt` | the units: all of the library's (`contrib/`, `examples/` and `test/` are not built) |
| `c4/tests` | `ztest.c`, `test-zlib.sh`, and `mkdisk.py` (pcre2's, for this program) |

It is a static library, `libz.c4l`, every unit in one object, which a
program links whole: c4rlink keeps only the functions it reaches. There is no
program, and nothing of it on C4IX's disk.

`ztest.c` compresses 120 000 bytes of words, noise and runs at every level,
with each strategy, at three window sizes and in the zlib, gzip and raw
wrappers, and shows each result by its length and CRC: equal lines mean
equal bytes. It inflates each again, 97 bytes at a time, and checks
adler32 and crc32 with their `_combine`s, `compress2` and `uncompress`, a
damaged stream, and a gzip file written with `gzwrite`, `gzprintf` and
`gzputs` and read back with `gzread` and `gzgets`.
