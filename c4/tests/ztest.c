/* ztest.c: zlib under C4IX, held to gcc's build of the same source (test-zlib).
 * Checksums, deflate at every level and strategy and several window sizes,
 * zlib, gzip and raw wrappers, inflate fed in small pieces, uncompress,
 * gzip files written and read back, and a damaged stream refused. Each
 * output is shown by its length and CRC, so two builds that print the same
 * lines made the same bytes. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "zlib.h"

#define N 120000
static unsigned char src[N];
static unsigned char cmp[N + N / 8 + 1024];
static unsigned char out[N + 16];
static unsigned long seed = 12345;

static unsigned rnd(void) {
  seed = (seed * 1103515245UL + 12345UL) & 0x7fffffffUL;
  return (unsigned)(seed >> 8);
}

static const char *words[] = { "the ", "zlib ", "C4IX ", "deflate ", "window ",
  "of ", "and ", "a ", "stream ", "inflate ", "\n", "Huffman ", "1234 ", "code " };

static void fill(void) {
  int i = 0, k;
  while (i < N / 2) {                         /* text: words from a small list */
    const char *w = words[rnd() % 14];
    for (k = 0; w[k] && i < N / 2; k++) src[i++] = w[k];
  }
  while (i < 3 * N / 4) src[i++] = (unsigned char)rnd();      /* noise */
  while (i < N) { int r = rnd() % 40 + 1, c = rnd() & 255;     /* runs */
    while (r-- && i < N) src[i++] = (unsigned char)c; }
}

static unsigned long crc(const unsigned char *p, unsigned long n) {
  return crc32(0L, p, (uInt)n);
}

/* deflate all of src with these settings; inflate it again in pieces of 97 bytes */
static void one(int level, int bits, int mem, int strat) {
  z_stream s;
  unsigned long clen, olen;
  int r;
  memset(&s, 0, sizeof s);
  r = deflateInit2(&s, level, Z_DEFLATED, bits, mem, strat);
  if (r != Z_OK) { printf("deflateInit2 %d\n", r); return; }
  s.next_in = src; s.avail_in = N;
  s.next_out = cmp; s.avail_out = sizeof cmp;
  r = deflate(&s, Z_FINISH);
  clen = s.total_out;
  deflateEnd(&s);
  printf("L%d W%d M%d S%d: ", level, bits, mem, strat);
  printf("deflate %d len %lu crc %08lx", r, clen, crc(cmp, clen));
  memset(&s, 0, sizeof s);
  r = inflateInit2(&s, bits);
  if (r != Z_OK) { printf(" inflateInit2 %d\n", r); return; }
  s.next_in = cmp; s.next_out = out; s.avail_out = sizeof out;
  {
    unsigned long left = clen;
    r = Z_OK;
    while (r == Z_OK) {
      unsigned piece = left < 97 ? (unsigned)left : 97;
      s.avail_in = piece; left -= piece;
      r = inflate(&s, Z_NO_FLUSH);
      if (r == Z_BUF_ERROR && piece == 0) break;
      if (r == Z_BUF_ERROR) r = Z_OK;
      s.next_in = cmp + (clen - left);
    }
  }
  olen = s.total_out;
  inflateEnd(&s);
  printf(" inflate %d %s\n", r, olen == N && memcmp(out, src, N) == 0 ? "same" : "DIFFERENT");
}

int main(void) {
  unsigned long a, c, clen, olen;
  int r, lv;
  fill();
  printf("zlib %s\n", zlibVersion());
  printf("source crc %08lx\n", crc(src, N));
  a = adler32(1L, src, N / 3);
  printf("adler32 %08lx", a);
  printf(" combined %08lx", adler32_combine(a, adler32(1L, src + N / 3, N - N / 3), N - N / 3));
  printf(" whole %08lx\n", adler32(1L, src, N));
  c = crc32(0L, src, N / 3);
  printf("crc32 %08lx", c);
  printf(" combined %08lx", crc32_combine(c, crc32(0L, src + N / 3, N - N / 3), N - N / 3));
  printf(" bytes %08lx\n", crc32(0L, (const unsigned char *)"123456789", 9));
  printf("bound %lu\n", (unsigned long)compressBound(N));

  for (lv = 0; lv <= 9; lv++) one(lv, 15, 8, Z_DEFAULT_STRATEGY);
  one(6, 15, 8, Z_FILTERED);
  one(6, 15, 8, Z_HUFFMAN_ONLY);
  one(6, 15, 8, Z_RLE);
  one(6, 15, 8, Z_FIXED);
  one(6, 9, 1, Z_DEFAULT_STRATEGY);
  one(9, 12, 9, Z_DEFAULT_STRATEGY);
  one(6, -15, 8, Z_DEFAULT_STRATEGY);   /* raw */
  one(6, 31, 8, Z_DEFAULT_STRATEGY);    /* gzip */

  clen = sizeof cmp;
  r = compress2(cmp, &clen, src, N, Z_BEST_COMPRESSION);
  printf("compress2 %d len %lu crc %08lx\n", r, clen, crc(cmp, clen));
  olen = sizeof out;
  r = uncompress(out, &olen, cmp, clen);
  printf("uncompress %d len %lu %s\n", r, olen, olen == N && memcmp(out, src, N) == 0 ? "same" : "DIFFERENT");
  cmp[clen / 2] ^= 0x55;
  olen = sizeof out;
  r = uncompress(out, &olen, cmp, clen);
  printf("damaged: uncompress %d\n", r);

  {
    gzFile g = gzopen("/tmp/ztest.gz", "wb9");
    int n;
    if (!g) { printf("gzopen w failed\n"); return 1; }
    n = gzwrite(g, src, N / 2);
    gzprintf(g, "gzprintf %d %s\n", 42, "line");
    gzputs(g, "gzputs line\n");
    n += gzwrite(g, src + N / 2, N - N / 2);
    printf("gzwrite %d close %d\n", n, gzclose(g));
    g = gzopen("/tmp/ztest.gz", "rb");
    if (!g) { printf("gzopen r failed\n"); return 1; }
    memset(out, 0, sizeof out);
    n = gzread(g, out, N / 2);
    printf("gzread %d %s", n, memcmp(out, src, N / 2) == 0 ? "same" : "DIFFERENT");
    {
      char line[64];
      int k;
      for (k = 0; k < 2; k++) {
        if (!gzgets(g, line, sizeof line)) strcpy(line, "(none)");
        line[strcspn(line, "\n")] = 0;
        printf(" [%s]", line);
      }
    }
    n = gzread(g, out, N);
    printf(" rest %d %s eof %d\n", n, memcmp(out, src + N / 2, N - N / 2) == 0 ? "same" : "DIFFERENT", gzeof(g));
    gzclose(g);
    remove("/tmp/ztest.gz");
  }
  printf("ztest: done\n");
  return 0;
}
