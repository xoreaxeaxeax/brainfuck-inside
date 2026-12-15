/* promotion-cost -- time an x86 block before and after CMS translates it, from user space.
 *
 * Code Morphing Software interprets a block of x86 the first few times it runs and compiles it to
 * native VLIW once the block has run often enough. Both costs are visible to an unprivileged
 * program: fill a page with `inc eax` and a `ret`, enter it through an indirect call, and time
 * every invocation with `rdtsc`. The series shows a flat plateau, one expensive invocation where
 * the translation is built, and a floor well under it.
 *
 *   promotion-cost <base> [invocations]     # default 200
 *
 * `<base>` is a page-aligned user address this program maps itself, e.g. 0x30000000. A translation
 * is keyed on the guest address, so each case takes its own page and no address is reused.
 *
 *   Build:  gcc -static -O2 -o promotion-cost promotion-cost.c      (no flags needed)
 *   or, cross:  i686-linux-gnu-gcc -static -O2 -o promotion-cost promotion-cost.c
 *
 * WHAT IT DOES NOT DO. It writes no firmware, reads no device, makes no privileged call and needs
 * no plant: every page it times is its own anonymous mapping. It does not set the promotion
 * threshold -- the published `tools/promotion-bound` does that, and it needs a part with the
 * read/write primitive armed. And one invocation's cost is not a clean measure of one thing: an
 * interrupt inside a timed call inflates that sample, which is why every value is printed and the
 * summary reports a median rather than a mean.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#define NBODY 256                   /* `inc eax` bytes before the `ret` */
#define USER_TOP 0xc0000000UL       /* a 32-bit kernel's split; see refuse_span */

typedef void (*fn_t)(void);

static inline uint64_t rdtsc(void)
{
    uint32_t lo, hi;
    __asm__ __volatile__("rdtsc" : "=a"(lo), "=d"(hi));
    return ((uint64_t)hi << 32) | lo;
}

/* A FAILED MAPPING READS EXACTLY LIKE A NULL RESULT. Above a 32-bit kernel's user/kernel split
 * every mmap fails, the loop completes zero invocations, and the transcript is what "no spike in
 * 200 invocations" looks like. Refusing the span first, and printing a completed count beside
 * every summary, makes the two distinguishable instead of merely distinguished by the reader. */
static void refuse_span(unsigned long base, unsigned long span)
{
    if (base >= USER_TOP || span > USER_TOP - base) {
        fprintf(stderr, "REFUSING: 0x%lx + 0x%lx reaches 0x%lx, the user/kernel split on a "
                        "32-bit kernel. Every mapping there fails and the run would print a "
                        "zero-row series that reads like a null result. Pick a lower base.\n",
                base, span, USER_TOP);
        exit(3);
    }
}

static unsigned char *mkpage(unsigned long addr, int nbody)
{
    unsigned char *p = mmap((void *)addr, 4096, PROT_READ | PROT_WRITE | PROT_EXEC,
                            MAP_PRIVATE | MAP_ANONYMOUS | MAP_FIXED, -1, 0);
    if (p == MAP_FAILED || (unsigned long)p != addr) {
        fprintf(stderr, "mmap 0x%lx failed (got %p)\n", addr, p);
        exit(2);
    }
    if (nbody) memset(p, 0x40, nbody);          /* inc eax */
    p[nbody] = 0xc3;                            /* ret */
    return p;
}

static int cmp64(const void *a, const void *b)
{
    uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;
    return x < y ? -1 : (x > y ? 1 : 0);
}

static uint64_t median(const uint64_t *v, int lo, int hi)
{
    int n = hi - lo;
    if (n <= 0) return 0;
    uint64_t *t = malloc(n * sizeof *t);
    memcpy(t, v + lo, n * sizeof *t);
    qsort(t, n, sizeof *t, cmp64);
    uint64_t m = t[n / 2];
    free(t);
    return m;
}

/* One page: n invocations of a page with `nbody` body bytes, every value printed. Returns the
 * number of invocations actually timed, which is the denominator every claim below rests on. */
static int run_page(const char *tag, unsigned long addr, int nbody, int n, int print_every)
{
    unsigned char *p = mkpage(addr, nbody);
    fn_t f = (fn_t)p;
    uint64_t *v = malloc(n * sizeof *v);
    int done = 0, peak, i;
    uint64_t before, after;

    for (i = 0; i < n; i++) {
        uint64_t t0 = rdtsc();
        f();
        uint64_t t1 = rdtsc();
        v[done++] = t1 - t0;
    }

    /* INVOCATION 0 IS NOT A CANDIDATE. It pays the mapping's first fault and the first fetch of
     * these bytes as well as the interpretation, so it is the largest sample on a machine that
     * never translates anything. The promoting invocation is the most expensive one after it, and
     * taking the peak over the whole series put the plateau's median on an empty range and
     * printed "NO STEP" over a series that steps. */
    peak = 1;
    for (i = 2; i < done; i++)
        if (v[i] > v[peak]) peak = i;

    printf("%s: %d body byte(s) at 0x%lx, %d invocation(s) timed\n", tag, nbody, addr, done);
    for (i = 0; i < done; i++)
        if (i < 3 || i == peak || i >= done - 3 || (print_every && i % print_every == 0))
            printf("    %-4d %10llu%s%s\n", i, (unsigned long long)v[i],
                   i == 0 ? "   <- first execution, with the first fault" : "",
                   i == peak ? "   <- the most expensive invocation after it" : "");

    before = median(v, 1, peak);
    after = median(v, peak + 1, done);
    if (peak <= 1)
        printf("    no plateau: the most expensive invocation after the first IS the second, so "
               "nothing sits between the first execution and the step\n");
    else {
        printf("    plateau, 1..%-4d   %10llu cycles", peak - 1, (unsigned long long)before);
        if (nbody)
            printf(", %.2f per x86 instruction", (double)before / (nbody + 1));
        printf("\n");
    }
    printf("    floor after it      %10llu cycles", (unsigned long long)after);
    if (nbody)
        printf(", %.2f per x86 instruction", (double)after / (nbody + 1));
    printf("\n");
    if (before && after && before > after)
        printf("    the step            %10.1fx at invocation %d\n",
               (double)before / (double)after, peak);
    else
        printf("    NO STEP: nothing between the first execution and the floor stands above it, "
               "so this series does not show a translation being built\n");
    free(v);
    return done;
}

int main(int argc, char **argv)
{
    if (argc < 2) {
        fprintf(stderr, "usage: %s <base> [invocations]   e.g. %s 0x30000000 200\n",
                argv[0], argv[0]);
        return 1;
    }
    unsigned long base;
    int n, a, b, c;

    base = strtoul(argv[1], NULL, 0);
    n = argc > 2 ? atoi(argv[2]) : 200;
    if (base & 0xfff) {
        fprintf(stderr, "REFUSING: 0x%lx is not page-aligned\n", base);
        return 3;
    }
    if (n < 8) {
        fprintf(stderr, "REFUSING: %d invocations cannot show a plateau, a spike and a floor\n", n);
        return 3;
    }
    refuse_span(base, 3 * 0x10000);

    a = run_page("body", base, NBODY, n, 0);

    /* CONTROL 1, the body length. A page holding only `ret` pays the call and the dispatch and
     * interprets one instruction. If the plateau above were the cost of entering CMS rather than
     * of interpreting 257 instructions, this page would sit at the same height. */
    b = run_page("control, ret only", base + 0x10000, 0, n, 0);

    /* CONTROL 2, a relocated twin. Byte-identical, at another address, so its first invocation is
     * another first execution. A first-execution cost that were really a cold instruction cache
     * would not reappear here, the cache being warm for these bytes by now. */
    c = run_page("control, relocated twin", base + 0x20000, NBODY, n, 0);

    printf("completed: %d + %d + %d invocation(s) over three pages\n", a, b, c);
    return 0;
}
