/* cms-mem -- read and write CMS's own memory from the guest, one CPUID per call.
 *
 * This is the bottom of the live tier. CMS serves the Transmeta CPUID leaves from a handler that
 * computes an address from the requested leaf and loads four words from it, and the two words the
 * boot hook plants turn that handler into a reader or a writer of any CMS address. Every tool in
 * this directory that reaches CMS-private memory THROUGH CPUID goes through a driver whose
 * innermost step is the CPUID this program issues. That qualifier is the whole claim: `rom-banks`
 * reaches the north bridge instead, and `band-write` reaches the memory CMS reserves as PHYSICAL
 * memory once `tom-shrink` has exposed it -- which is how it stores the words arming this one, so
 * it is not a tool that fails to reach that memory but one that reaches it another way.
 *
 *   cc -O1 -o cms-mem cms-mem.c              # on the part; it has to run as x86
 *   ./cms-mem 0x08e000                       # four words of CMS memory
 *   ./cms-mem 0x18e000 --count 64            # 64 lines from there, under the read patch
 *   ./cms-mem 0x18e5d0 --write 0x001b2f00    # store one word, under the store patch
 *   ./cms-mem --help
 *
 * THIS IS THE ONE OF THE PAIR THAT NEEDS NOTHING ARRANGED. `cms-mem.sh` beside it does the same
 * two things over a connection, one word at a time and verified, through the driver `cms-rw` --
 * which turns each operation into one call of THIS program on the part, so what a reader arranges
 * there is a way to reach their part and nothing else. This file needs a compiler and a part: the
 * name is shared because the task is the same, and the extension says whether you build it or
 * run it.
 *
 * THE ADDRESS IS CARRIED IN THE LEAF. The handler computes
 *
 *     %r34 = floor + stride * ((EAX - 0x80860000) mod 2^28)
 *
 * so a CMS address A becomes the leaf 0x80860000 + (A - floor) / stride. On a stock handler the
 * floor is `base - 112` and the stride is 16, where `base` is the handler's own data-region
 * constant -- 0x00191ee0 on CMS 4.5.2, which `cms-map` prints as `vendor_base` for any image you
 * supply. Two further planted words set the floor to 0 and the stride to 4, after which the leaf
 * is just 0x80860000 + (A >> 2) and every 4-aligned address is reachable; that is the form the
 * overview's worked example uses, and it is --floor 0 --stride 4 here. Pass --base for a build
 * whose constant differs, --floor and --stride for a part whose map has been moved.
 *
 * WHICH PATCH IS IN PLACE DECIDES WHAT A CALL DOES. Patched for reading, one word removes the
 * handler's range check, so a call returns A, A+4, A+8 and A+12 and stores nothing. With the
 * store patch one quarter's load has become a store, so EBX goes to A on the same CPUID that reads
 * it -- every call writes, and a read is a write of whatever you passed. --write is refused unless
 * you say which you mean, because the difference is a word of CMS's memory.
 *
 * FOUR ZEROS ARE ALSO THE UNPATCHED ANSWER. A part with neither patch answers a wrapped leaf with
 * zeros, so
 * read a cell whose contents you know before trusting a cell whose contents you do not: on CMS
 * 4.5.2, A = 0x08e000 is the first word of the image and reads 00000000 14800003 13b97f0d
 * 83b00600.
 */
#include <stdio.h>
#include <stdlib.h>
#include <errno.h>
#include <limits.h>
#include <string.h>
#include <signal.h>
#include <unistd.h>

#define LEAF0   0x80860000u
#define IDXMASK 0x0fffffffu
#define DEFBASE 0x00191ee0u

/* THE EXTENDED DISPATCHER, which is how an address the vendor map cannot name gets written.
 *
 * The vendor path computes %r34 = floor + stride*index, so at the shipped stride of 16 it names
 * only addresses 16 bytes apart and a payload laid down 4 bytes apart is three quarters
 * unreachable. The EXTENDED path computes %r34 = imm32 + 16*index from a word of CMS's own code at
 * A = 0x0a8510, and joins the same tail that carries the store patch -- so pointing that imm32 at
 * a target and calling index 0 stores to the target exactly, whatever its alignment. The cell is
 * 0 mod 16, which is why the vendor route can write it with the map left alone. The gate at
 * 0x0a8410 admits seven extended leaves, so one base move reaches T, T+16 ... T+96; this moves the
 * base per record and does not rely on that.
 *
 * WIDENING THE MAP INSTEAD IS NOT THE CHEAPER ROUTE, and that is measured rather than argued. The
 * stride word is 8 mod 16, so the vendor route cannot reach it at all; setting the stride before
 * the floor puts the floor word AND this cell below the floor, where no leaf names them and the
 * configuration can neither be finished nor undone for the rest of that boot.
 *
 * THREE HAZARDS, each handled here rather than noted, and each measured rather than anticipated:
 *   1. A write into the base cell reaches DRAM, but whether the handler executing the NEXT CPUID
 *      fetches it is intermittent. A missed move is NOT an error -- the store goes to the stock
 *      base and a readback through the same %r34 agrees with itself. So every record certifies
 *      against the word the caller says the cell already holds, which is a word this program did
 *      not write, and a record whose claim equals its word is refused because that comparison
 *      cannot fail.
 *   2. Any CPUID in the extended range runs this dispatcher, from any process. A base left aimed
 *      at a target turns every later CPUID into a writer of it, so the move, the stores and the
 *      restore are one process, the restore runs on every path, and nothing is printed until the
 *      base is back.
 *   3. A freshly written immediate may not be seen by a dependent call issued immediately after
 *      it, so a memory walk and some library code run in between. --nowalk is the control.
 *
 * TWO THINGS THIS DOES NOT DO, both stated because a reader would otherwise assume them.
 *
 * A HANG LEAVES NO RECORD OF WHICH RECORD IT STOPPED ON. Nothing is printed until the base is back,
 * which is what keeps a stray CPUID from landing in a target, and the cost is that a part which
 * does not come back names nothing. The RTC alarm registers would carry it -- they are
 * battery-backed and outside the BIOS settings checksum, so an index written there survives both a
 * hang and a power cut -- and this does not write them. A plant that hangs is therefore recovered
 * by a power cut and re-run from the start, which the per-record claims make safe.
 *
 * A FAILED --verify MAY HAVE CHANGED THE CELL IT FAILED ON. In verify mode the claim IS the payload
 * word, so the probe stores that word -- and on a record that does not match, the probe has written
 * the expected value into whatever cell the base named. Where the aim was right that repairs the
 * cell. It is still a write, so a verify is not a read. */
#define EXT_CELL  0x000a8510u
#define EXT_STOCK 0x00191e00u
#define XLEAF     0x80000000u
#define VBASE_CELL 0x000a8420u
#define WALKMB    4
#define TRIES     32

static int usage(int rc)
{
    fprintf(rc ? stderr : stdout,
            "usage: cms-mem <A> [--base B] [--floor F] [--stride N]\n"
            "                 [--count N] [--write WORD]\n"
            "  <A>            a CMS address the live map can name\n"
            "  --base B       the handler's data-region base (default 0x%08x, CMS 4.5.2)\n"
            "  --floor F      the map's floor (default base - 112)\n"
            "  --stride N     the map's stride (default 16; 4 once the map is widened)\n"
            "  --count N      N consecutive 4-word lines from A; READ PATCH ONLY\n"
            "  --write WORD   store WORD at A; needs the store patch, and every call writes\n"
            "  --via-ext      reach A through the EXTENDED dispatcher instead of the vendor one,\n"
            "                 which names any 4-aligned address whatever the map's stride. Needs\n"
            "                 --write. The base is aimed, the store issued and the base put back\n"
            "                 in one call; the +8/+12 quarters are printed as they are on the\n"
            "                 vendor route, and they are what tells a caller the aim landed\n"
            "       cms-mem --plant FILE [--nowalk]\n"
            "  --plant FILE   write every record of a plant list through the EXTENDED\n"
            "                 dispatcher, which reaches any 4-aligned address whatever the\n"
            "                 map's stride. A record is `ADDRESS WORD CLAIM`, hex, and a\n"
            "                 leading label column is skipped; `-` reads stdin. Needs the\n"
            "                 store patch. CLAIM is what the cell holds NOW and every record\n"
            "                 is certified against it before the next is issued\n"
            "  --nowalk       skip the memory walk between a base move and its dependent\n"
            "                 call; the control for whether the walk is what makes it land\n"
            "  --double       write the extended base TWICE per record. Measured NOT to be\n"
            "                 sufficient on its own; kept as the control\n"
            "  --tries N      how many times to re-aim before giving up on a record (default\n"
            "                 %d). A re-aim is a no-op at the two addresses a STALE aim reaches;\n"
            "                 on the first record of a run, where there is no predecessor, an\n"
            "                 unfetched move reaches the stock base instead and the probe lands\n"
            "                 there, which the refusal says\n"
            "  --verify       with --plant: check the list is already in place instead of\n"
            "                 writing it. Each record is rewritten its own word, so a cell\n"
            "                 that holds the payload does not move, and the free reads at\n"
            "                 +8 and +12 are checked as the aim guard\n"
            "Needs an armed part. Exits 2 on a refusal.\n", DEFBASE, TRIES);
    return rc;
}

static int number(const char *s, unsigned int *out)
{
    char *end;
    unsigned long v;

    if (!s || !*s)
        return 0;
    errno = 0;
    v = strtoul(s, &end, 0);
    if (*end || errno == ERANGE || (s[0] == '0' && s[1] == 'x' && !s[2]))
        return 0;
    *out = (unsigned int)v;
    return 1;
}

static void cpuid_eb(unsigned int leaf, unsigned int ebx_in, unsigned int *out)
{
    unsigned int eax = leaf, ebx = ebx_in, ecx = 0, edx = 0;

    __asm__ __volatile__(
        "xchgl %%ebx, %1\n\t"
        "cpuid\n\t"
        "xchgl %%ebx, %1"
        : "+a"(eax), "+r"(ebx), "+c"(ecx), "=d"(edx));
    out[0] = eax; out[1] = ebx; out[2] = ecx; out[3] = edx;
}

/* The word columns are bare hex, which is the manifest convention and is why they cannot go
   through `number()`: that takes base 0, so `d8393f00` stops at the first digit and is refused
   while `138ac6ff` would read as decimal 138 with trailing junk. Bare hex, nothing else. */
static int hexword(const char *t, unsigned int *out)
{
    char *end;
    unsigned long v;

    if (!t || !*t || t[0] == '-' || t[0] == '+')
        return 0;
    if (t[0] == '0' && (t[1] == 'x' || t[1] == 'X'))
        return 0;                   /* a prefixed word is a column in the wrong place */
    v = strtoul(t, &end, 16);
    if (*end)
        return 0;
    *out = (unsigned int)v;
    return 1;
}

static char *walkbuf;
static size_t walklen;

/* THE WINDOW HAS TO CLOSE ON EVERY PATH, INCLUDING A SIGNAL. While the extended base is aimed at a
 * target, EVERY extended-leaf CPUID on the machine -- from any process, and ld.so issues one at
 * each process start -- stores into that target. A run that dies to a Ctrl-C or a kill in that
 * window would leave the machine quietly corrupting one CMS address for the rest of the boot, with
 * nothing to say so. So the aiming leaf is published to a file-scope volatile as soon as it is
 * known, and these handlers put the base back before the default action runs. */
static volatile sig_atomic_t aim_leaf_set;
static volatile unsigned int aim_leaf;

static void restore_base_and_die(int sig)
{
    if (aim_leaf_set) {
        unsigned int r[4];

        cpuid_eb(aim_leaf, EXT_STOCK, r);
        cpuid_eb(aim_leaf, EXT_STOCK, r);
        /* AND SAY SO IF IT DID NOT LAND. The whole point of this handler is that dying with the
           base aimed leaves every later CPUID on the machine storing into one CMS address, so a
           restore it cannot confirm is the same catastrophe reported as a clean exit. `write` is
           async-signal-safe where `printf` is not, which is why this is a fixed string.
           THE LENGTH COMES FROM `sizeof` AND NOT FROM COUNTING. It was a literal 158 against a
           155-byte string, so the handler read three bytes past the end of its own message on the
           one path it exists to report. A hand-counted length beside editable text is the defect,
           not the miscount. */
        if (r[0] != EXT_STOCK) {
            static const char warn[] =
                "cms-mem: THE BASE DID NOT RESTORE ON THE WAY OUT. Every extended-leaf CPUID "
                "on this machine now stores into whatever it holds. Re-run a plant, or reboot.\n";
            write(2, warn, sizeof warn - 1);
        }
    }
    signal(sig, SIG_DFL);
    raise(sig);
}

/* Touch WALKMB MiB and run some library code, so neither a data line nor a recently executed
   library path is what keeps the previous immediate alive. No syscalls. */
static void walk(void)
{
    size_t i;
    volatile unsigned long acc = 0;
    char tmp[64];

    if (!walkbuf)
        return;
    for (i = 0; i < walklen; i += 32) {
        walkbuf[i] ^= (char)i;
        acc += (unsigned char)walkbuf[i];
    }
    for (i = 0; i < 400; i++) {
        memset(tmp, (int)i, sizeof tmp);
        acc += strlen(tmp);
    }
    walkbuf[0] = (char)acc;
}

#define MAXREC 512

struct rec {
    unsigned int addr, word, pre, got, g8, g12;
    /* What the failing comparison actually wanted, and which of the two it was: the probe's
       comparison wants `pre`, the store that follows it wants the probe. Reporting `pre` for both
       named the wrong expected value on the one branch that means the aim moved mid-record. */
    unsigned int expect;
    int post;
};

/* A record per line: ADDRESS WORD CLAIM, hex, and a leading label column is skipped so
   `build-payload`'s own manifest can be fed in unchanged.

   THE ADDRESS COLUMN CARRIES `0x` AND THE OTHER TWO DO NOT, which is the convention every other
   manifest reader in this release already requires, and it is load-bearing rather than tidy. With
   `%x %x %x` tried first against an unanchored line, a LABEL that happens to look like hex shifts
   every column one to the left -- `b0 0x1b2f00 138ac6ff 00000000` parses as address 0xb0 holding
   0x1b2f00 -- and the alignment check catches that only when the shifted value happens not to be
   4-aligned, which is three times in four. A `-4` parses as 0xfffffffc and passes alignment.
   Requiring the prefix on the address and refusing it on the words makes a shifted line impossible
   to read as a record at all. `band-write` records the same defect from the other direction: a
   looser rule there read a block summary row as an address holding a word.
   A ROW THAT IS NOT A PAYLOAD CELL IS REFUSED BY NAME. A manifest carrying an `entry` row would
   plant the decode-table entry in the same batch as the payload, which is the ordering that is the
   safety property rather than a convention: an entry pointed at a half-written payload is live for
   every process on the machine, so the entry is written after the payload has been verified and
   not alongside it. */
static int read_plant(const char *path, struct rec *r, int *n)
{
    char buf[256];
    FILE *f = strcmp(path, "-") ? fopen(path, "r") : stdin;

    if (!f) {
        fprintf(stderr, "cms-mem: cannot open %s\n", path);
        return 0;
    }
    *n = 0;
    while (fgets(buf, sizeof buf, f)) {
        char *p = buf;
        unsigned int addr, word, pre;

        while (*p == ' ' || *p == '\t')
            p++;
        if (*p == '#' || *p == '\n' || !*p)
            continue;
        {
            char lbl[64], a[32], w[32], c[32], junk[8];
            int nf = sscanf(p, "%63s %31s %31s %31s %7s", lbl, a, w, c, junk);

            if (nf == 3) {                      /* no label: ADDRESS WORD CLAIM */
                memmove(c, w, sizeof c); memmove(w, a, sizeof w); memmove(a, lbl, sizeof a);
                lbl[0] = '\0';
            } else if (nf != 4) {
                fprintf(stderr, "cms-mem: %s: a record is `[LABEL] 0xADDRESS WORD CLAIM`, and this "
                        "line has %d field(s): %s", path, nf < 0 ? 0 : nf, buf);
                if (f != stdin) fclose(f);
                return 0;
            }
            if (lbl[0] && !strcmp(lbl, "entry")) {
                fprintf(stderr, "cms-mem: %s: this manifest carries an `entry` row for A = %s. The "
                        "decode-table entry is not planted in the same pass as the payload it "
                        "points at -- an entry pointed at a half-written payload is live for every "
                        "process on the machine. Plant the payload, verify it, then write the entry "
                        "with `--write`.\n", path, a);
                if (f != stdin) fclose(f);
                return 0;
            }
            if (!(a[0] == '0' && (a[1] == 'x' || a[1] == 'X'))) {
                fprintf(stderr, "cms-mem: %s: the address column is `0x`-prefixed and this one is "
                        "`%s`. Without the prefix a label that looks like hex shifts every column "
                        "one to the left and reads as a record.\n", path, a);
                if (f != stdin) fclose(f);
                return 0;
            }
            if (!number(a, &addr) || !hexword(w, &word) || !hexword(c, &pre)) {
                fprintf(stderr, "cms-mem: %s: cannot read `%s %s %s` as an `0x`-prefixed address "
                        "and two bare-hex words\n", path, a, w, c);
                if (f != stdin) fclose(f);
                return 0;
            }
        }
        if (*n == MAXREC) {
            fprintf(stderr, "cms-mem: more than %d records\n", MAXREC);
            if (f != stdin) fclose(f);
            return 0;
        }
        r[*n].addr = addr; r[*n].word = word; r[*n].pre = pre;
        r[*n].got = r[*n].g8 = r[*n].g12 = r[*n].expect = 0;
        r[*n].post = 0;
        (*n)++;
    }
    if (f != stdin)
        fclose(f);
    return 1;
}

/* Every gate runs over the WHOLE list before a single store is issued, because a list that is
   refused half way through has already written the half in front of the refusal. */
static int gate_plant(struct rec *r, int n, unsigned int floor, unsigned int stride, int verify)
{
    int i, j, bad = 0;

    if (!n) {
        fprintf(stderr, "cms-mem: the plant list is empty\n");
        return 0;
    }
    if ((EXT_CELL - floor) % stride) {
        fprintf(stderr, "cms-mem: no leaf names the extended base cell %08x under floor %08x "
                "stride %u, so this route cannot be aimed on this map\n",
                EXT_CELL, floor, stride);
        return 0;
    }
    for (i = 0; i < n; i++) {
        if (r[i].addr & 3u) {
            fprintf(stderr, "cms-mem: record %d: A = %08x is not 4-byte aligned\n", i, r[i].addr);
            bad = 1;
        }
        /* A store into either dispatcher base is a store into this program's own mechanism: the
           vendor base is what the aiming leaf is computed through, and the extended base is what
           the aiming writes, so overwriting either loses the ability to put it back. */
        if (r[i].addr == EXT_CELL || r[i].addr == VBASE_CELL) {
            fprintf(stderr, "cms-mem: record %d: A = %08x is a dispatcher base and this route's "
                    "own mechanism\n", i, r[i].addr);
            bad = 1;
        }
        /* THE CLAIM IS THE CERTIFICATION, so it must be able to fail. EAX comes back equal to the
           EBX passed when the quarter does not load, so claim == word is true both when the cell
           already held the word and when nothing was read at all. */
        if (r[i].pre == r[i].word && !verify) {
            fprintf(stderr, "cms-mem: record %d: A = %08x claims it already holds %08x, which is "
                    "the word being written -- that comparison cannot fail, so it certifies "
                    "nothing\n", i, r[i].addr, r[i].word);
            bad = 1;
        }
        for (j = 0; j < i; j++)
            if (r[j].addr == r[i].addr) {
                fprintf(stderr, "cms-mem: records %d and %d both write A = %08x; the second's "
                        "claim is about the first's result\n", j, i, r[i].addr);
                bad = 1;
            }
        /* THE PROBE CANNOT DISTINGUISH THE TWO CELLS IT CAN REACH IF THEY HOLD THE SAME WORD.
         * The aim is proved by storing the PREVIOUS record's word and requiring this record's
         * claim back; a stale aim reads the previous cell, which holds that previous word. So if
         * this record's claim EQUALS the previous record's word, a stale aim returns exactly what
         * a correct one would, certification passes, and the real store goes to the previous
         * record's address -- destroying it and reporting success. Under --verify the claim IS the
         * word, so the condition degenerates to two adjacent records carrying the same word, and a
         * run of three or more equal words defeats the +8/+12 guard as well. Refused over the whole
         * list before anything is issued, because there is no way to detect it afterwards. */
        if (i && r[i - 1].word == r[i].pre) {
            fprintf(stderr, "cms-mem: record %d claims A = %08x holds %08x, which is the word "
                    "record %d writes to A = %08x -- a stale aim at that cell would answer this "
                    "record's claim exactly, so the certification could not fail and a store could "
                    "land there instead. Reorder the list so the two differ, or split it.\n",
                    i, r[i].addr, r[i].pre, i - 1, r[i - 1].addr);
            bad = 1;
        }
    }
    return !bad;
}

int main(int argc, char **argv)
{
    unsigned int a = 0, base = DEFBASE, word = 0, leaf, floor, stride = 16, count = 1, n;
    unsigned int eax, ebx = 0, ecx = 0, edx = 0;
    int have_a = 0, writing = 0, have_floor = 0, i;
    const char *plant = NULL;
    int dowalk = 1, nrec = 0, stopped = -1, verify = 0, nbad = 0, nguard = 0, dbl = 0, via_ext = 0;
    int tries = TRIES, t, nretry = 0, worst = 0, j, guardfail = 0;
    /* initialized only to satisfy a compiler that cannot see `gate_plant` guarantees at least one
       record, so the loop below always assigns it before any path that reports it. */
    unsigned int probe = 0;
    static struct rec recs[MAXREC];
    unsigned int r[4], ext_leaf, restored;

    for (i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h"))
            return usage(0);
        if (!strcmp(argv[i], "--base")) {
            if (++i == argc || !number(argv[i], &base)) {
                fprintf(stderr, "cms-mem: --base needs a number\n");
                return 2;
            }
            continue;
        }
        if (!strcmp(argv[i], "--floor")) {
            if (++i == argc || !number(argv[i], &floor)) {
                fprintf(stderr, "cms-mem: --floor needs a number\n");
                return 2;
            }
            have_floor = 1;
            continue;
        }
        if (!strcmp(argv[i], "--stride")) {
            if (++i == argc || !number(argv[i], &stride) || !stride) {
                fprintf(stderr, "cms-mem: --stride needs a nonzero number\n");
                return 2;
            }
            continue;
        }
        if (!strcmp(argv[i], "--count")) {
            if (++i == argc || !number(argv[i], &count) || !count) {
                fprintf(stderr, "cms-mem: --count needs a positive number of lines\n");
                return 2;
            }
            continue;
        }
        if (!strcmp(argv[i], "--plant")) {
            if (++i == argc) {
                fprintf(stderr, "cms-mem: --plant needs a file\n");
                return 2;
            }
            plant = argv[i];
            continue;
        }
        if (!strcmp(argv[i], "--via-ext")) {
            via_ext = 1;
            continue;
        }
        if (!strcmp(argv[i], "--nowalk")) {
            dowalk = 0;
            continue;
        }
        if (!strcmp(argv[i], "--verify")) {
            verify = 1;
            continue;
        }
        if (!strcmp(argv[i], "--double")) {
            dbl = 1;
            continue;
        }
        if (!strcmp(argv[i], "--tries")) {
            unsigned int v;
            if (++i == argc || !number(argv[i], &v) || !v || v > 0x7fffffffu) {
                fprintf(stderr, "cms-mem: --tries needs a positive number no greater than %d\n",
                        INT_MAX);
                return 2;
            }
            tries = (int)v;
            continue;
        }
        if (!strcmp(argv[i], "--write")) {
            if (++i == argc || !number(argv[i], &word)) {
                fprintf(stderr, "cms-mem: --write needs a number\n");
                return 2;
            }
            writing = 1;
            continue;
        }
        if (argv[i][0] == '-') {
            fprintf(stderr, "cms-mem: no such option %s\n", argv[i]);
            return 2;
        }
        if (!number(argv[i], &a)) {
            fprintf(stderr, "cms-mem: %s is not an address\n", argv[i]);
            return 2;
        }
        have_a = 1;
    }
    if (plant && (have_a || writing || count > 1)) {
        fprintf(stderr, "cms-mem: --plant carries its own addresses and words; it does not take "
                "an address, --write or --count\n");
        return 2;
    }
    if (!plant && !have_a)
        return usage(2);

    if (!have_floor)
        floor = base - 112u;

    if (plant) {
        if (!read_plant(plant, recs, &nrec))
            return 2;
        /* UNDER --verify THE CLAIM IS THE PAYLOAD, not what the cell held before the plant. A
         * record is rewritten its own word, so a cell that holds it does not move; what makes
         * that a measurement rather than a tautology is the aim guard below, because EAX alone
         * equals the EBX passed whenever the quarter does not load. */
        /* A VERIFY IS A PLANT WHOSE WORD IS ALREADY THERE. Setting the claim to the payload
         * word makes the loop below re-write each cell its own value, so a cell that holds the
         * payload does not move; the certification is the PROBE's comparison, not the final
         * store's, and the probe is the previous record's word exactly as in a plant -- so a
         * stale aim is still a no-op and still retried. Pinning tries to 1 here was wrong: it
         * turned the one hazard this route has into a destructive read. */
        if (verify)
            for (i = 0; i < nrec; i++)
                recs[i].pre = recs[i].word;
        if (!gate_plant(recs, nrec, floor, stride, verify))
            return 2;
        ext_leaf = LEAF0 + (((EXT_CELL - floor) / stride) & IDXMASK);
        aim_leaf = ext_leaf;
        aim_leaf_set = 1;
        signal(SIGINT, restore_base_and_die);
        signal(SIGTERM, restore_base_and_die);
        signal(SIGHUP, restore_base_and_die);
        signal(SIGQUIT, restore_base_and_die);
        walklen = (size_t)WALKMB << 20;
        walkbuf = malloc(walklen);
        if (!walkbuf)
            walklen = 0;

        /* --- NO OUTPUT AND NO SYSCALL FROM HERE TO THE RESTORE ---
         *
         * AIM, PROVE THE AIM WITH A STORE THAT CANNOT DO HARM, THEN STORE FOR REAL.
         *
         * A base move that DRAM accepts may not be the immediate the next CPUID executes, and the
         * one it does execute is the PREVIOUS record's -- measured here, twice, at record 19 of 272
         * and record 22 of 253, each time reading back the previous target's own content. Writing
         * the base twice is not sufficient; that was the second measurement.
         *
         * So the aim is tested rather than assumed, and the test is free. The probe stored is the
         * PREVIOUS record's word, which makes both outcomes harmless:
         *   aimed right -> %r34 is this target, EAX returns its claim, and the probe leaves the
         *                  previous word in a cell the real store overwrites a moment later;
         *   aimed stale -> %r34 is the previous target, which already holds that very word, so the
         *                  probe changes nothing at all and EAX returns it. Re-aim and try again.
         * Record 0 has no predecessor, so it probes with its own claim, which is a no-op when the
         * aim is right and detected when it is not. */
        for (i = 0; i < nrec && stopped < 0; i++) {
            probe = i ? recs[i - 1].word : recs[i].pre;
            for (t = 0; t < tries; t++) {
                cpuid_eb(ext_leaf, recs[i].addr, r);    /* aim the extended base at the target */
                if (dbl)
                    cpuid_eb(ext_leaf, recs[i].addr, r);
                if (dowalk)
                    walk();
                cpuid_eb(XLEAF, probe, r);              /* the harmless probe */
                if (r[0] == recs[i].pre) {
                    /* THE PROBE'S OWN READ IS THE MEASUREMENT, not the real store's. This call
                     * read the cell before anything of ours displaced it, and its +8/+12 quarters
                     * are the aim guard. The real store below reads back only what the probe just
                     * left there, so taking EAX from it reports every cell as holding its
                     * predecessor's word -- a clean off-by-one that looks like a shifted payload. */
                    recs[i].got = r[0];
                    recs[i].g8 = r[2];
                    recs[i].g12 = r[3];
                    break;                              /* %r34 held the claim: this is the target */
                }
                if (r[0] != probe) {                    /* neither cell: do not guess, stop */
                    recs[i].got = r[0];
                    recs[i].expect = recs[i].pre;
                    stopped = i;
                    break;
                }
                nretry++;
            }
            if (stopped >= 0)
                break;
            if (t >= tries) {                           /* never certified */
                recs[i].got = r[0];
                recs[i].expect = recs[i].pre;
                stopped = i;
                break;
            }
            if (t > worst)
                worst = t;
            /* THE AIM GUARD ON THE PLANT PATH TOO. The probe's +8 and +12 quarters are free
             * reads this program did not pass, so where the list carries those neighbors they
             * confirm the base named THIS cell and not one that merely holds the same word. The
             * claim comparison alone cannot do that, which is the hole `gate_plant` refuses
             * statically; this catches the same class from the other side, at run time, for free. */
            for (j = 0; j < nrec; j++) {
                if (recs[j].addr == recs[i].addr + 8u && recs[i].g8 != recs[j].pre)
                    guardfail = 1;
                if (recs[j].addr == recs[i].addr + 12u && recs[i].g12 != recs[j].pre)
                    guardfail = 1;
            }
            if (guardfail) {
                recs[i].expect = recs[i].pre;
                stopped = i;
                break;
            }
            cpuid_eb(XLEAF, recs[i].word, r);           /* the real store, aim now proven */
            /* After a certified probe the cell holds `probe`, so that is what the real store
               displaces. Record 0's probe was its own claim, so there it is the claim. */
            if (r[0] != probe) {
                recs[i].got = r[0];
                recs[i].expect = probe;
                recs[i].post = 1;
                stopped = i;
                break;
            }
        }
        cpuid_eb(ext_leaf, EXT_STOCK, r);
        cpuid_eb(ext_leaf, EXT_STOCK, r);
        restored = r[0];
        aim_leaf_set = 0;
        /* --- output is safe again --- */

        printf("%s %s: %d record(s), extended base %06x via leaf %08x, walk %s, base written "
               "%s per record\n", verify ? "verify" : "plant", plant, nrec, EXT_CELL, ext_leaf,
               dowalk ? "4MiB+libc" : "none", dbl ? "TWICE" : "once");
        printf("base restored to %08x, read back %08x\n", EXT_STOCK, restored);
        if (!verify)
            printf("re-aims needed: %d over %d record(s), worst %d on one record (cap %d)\n",
                   nretry, nrec, worst, tries);
        if (restored != EXT_STOCK)
            printf("THE RESTORE DID NOT READ BACK. Every extended-leaf CPUID on this machine, "
                   "from any process, now stores into %08x until it is put back.\n", restored);
        if (stopped >= 0 && guardfail)
            printf("record %d's aim guard FAILED: the +8/+12 quarters read %08x/%08x, and the list "
                   "says the cells 8 and 12 past A = %08x hold something else -- so the base named "
                   "a cell that is not this one, however well the claim compared\n",
                   stopped, recs[stopped].g8, recs[stopped].g12, recs[stopped].addr);
        if (stopped >= 0) {
            printf("record %d FAILED at A = %08x: read back %08x, expected %08x%s\n",
                   stopped, recs[stopped].addr, recs[stopped].got, recs[stopped].expect,
                   recs[stopped].post ? " from the store that followed a certified probe, so the "
                                        "aim changed INSIDE this record" : "");
            /* WHICH STORE HAPPENED DEPENDS ON THE BRANCH, and naming the wrong one sends a
               reader to repair a cell that did not move. The probe runs before the claim is
               tested, so it has always happened; the real store has happened only on the branch
               that runs after a certified probe. */
            printf("  A STORE HAS ALREADY HAPPENED, at whatever address the base was actually "
                   "holding: %08x, %s. It went to one of:\n",
                   recs[stopped].post ? recs[stopped].word : probe,
                   recs[stopped].post ? "this record's own word, from the store that followed a "
                                        "certified probe"
                                      : "the PROBE -- this record's word was never issued");
            if (stopped)
                printf("    %08x, the PREVIOUS record's target, if the base move was not fetched "
                       "and the immediate in force was the one before it -- which is what the "
                       "word read back tells you: it is this cell's content. Re-run; --tries "
                       "raises the re-aim cap and --nowalk is the control for whether the memory "
                       "walk is what makes an aim land.\n", recs[stopped - 1].addr);
            printf("    %08x, the stock base, if no move has been fetched at all.\n", EXT_STOCK);
            printf("  Repair that cell before re-running, with a record whose claim is what it "
                   "holds now. %d record(s) before this one were certified; %d were not issued.\n",
                   stopped, nrec - stopped - 1);
            return 1;
        }
        if (verify) {
            /* THE AIM GUARD. EAX equal to the EBX passed is also what a quarter that does not
             * load returns, so EAX alone cannot tell a cell holding the payload from a call that
             * read nothing. The +8 and +12 quarters are free reads from the same CPUID and this
             * program did not pass them, so a record whose neighbors are in the list and agree
             * was certainly read at the address the base named. A record with no neighbor in the
             * list is counted separately rather than reported as guarded. */
            for (i = 0; i < nrec; i++) {
                int j, g = 0;
                unsigned int w8 = 0, w12 = 0;

                for (j = 0; j < nrec; j++) {
                    if (recs[j].addr == recs[i].addr + 8u) { w8 = recs[j].word; g |= 1; }
                    if (recs[j].addr == recs[i].addr + 12u) { w12 = recs[j].word; g |= 2; }
                }
                if (recs[i].got != recs[i].word) {
                    printf("  [%06x] holds %08x, the list says %08x\n",
                           recs[i].addr, recs[i].got, recs[i].word);
                    nbad++;
                } else if (g == 3 && recs[i].g8 == w8 && recs[i].g12 == w12) {
                    nguard++;
                } else if (g == 3) {
                    printf("  [%06x] matches, but its aim guard does not: +8 read %08x for %08x, "
                           "+12 read %08x for %08x -- the cell was not read at this address\n",
                           recs[i].addr, recs[i].g8, w8, recs[i].g12, w12);
                    nbad++;
                }
            }
            printf("%d of %d record(s) match the list; %d of them also carry a matching aim "
                   "guard at +8 and +12\n", nrec - nbad, nrec, nguard);
            if (nbad)
                return 1;
            return restored == EXT_STOCK ? 0 : 1;
        }
        printf("%d of %d record(s) stored, each certified against the word it displaced\n",
               nrec, nrec);
        return restored == EXT_STOCK ? 0 : 1;
    }

    /* A RANGE UNDER THE STORE PATCH IS A RANGE OVERWRITTEN. Patched for reading, a call returns
     * four words and stores nothing, so N calls read N lines. With the store patch every call
     * stores
     * EBX at its own address, so the same N calls would write N lines of CMS's memory with
     * whatever EBX held -- and the only reason to ask for a run is that you do not know what is
     * there. Nothing here can detect which patch is in place, so the combination is refused and a
     * reader who means it writes the words one at a time and says so each time. */
    if (count > 1 && writing) {
        fprintf(stderr, "cms-mem: --count with --write would store the same word into every "
                "line of the run. A range is a READ, and a read stores nothing only under the "
                "read patch; write one address at a time.\n");
        return 2;
    }

    /* ONE WORD THROUGH THE EXTENDED DISPATCHER, for an address the vendor map cannot name. The
     * whole-list form above moves the base per record and certifies each one against a word it did
     * not write; a single op cannot do that, because the word to leave behind is the caller's and
     * not this program's. So the aim is not certified here -- it is REPORTED, through the +8 and
     * +12 quarters, which the caller supplied and this program did not, and a caller that checks
     * them can tell a stale aim from a cell holding something unexpected. A stale aim has already
     * stored by the time it is visible, which is the same contract the vendor route has and is why
     * the line names what it displaced. */
    if (via_ext) {
        unsigned int r[4], ext_leaf, restored, got, q8, q12;

        if (!writing) {
            fprintf(stderr, "cms-mem: --via-ext is a store route and needs --write. A read "
                    "through it would leave the caller's probe in the cell either way, and the "
                    "vendor route already reads what it can name.\n");
            return 2;
        }
        if (count > 1) {
            fprintf(stderr, "cms-mem: --via-ext takes one address; a run belongs on --plant\n");
            return 2;
        }
        if (a & 3u) {
            fprintf(stderr, "cms-mem: A = %08x is not 4-byte aligned\n", a);
            return 2;
        }
        if (a == EXT_CELL || a == VBASE_CELL) {
            fprintf(stderr, "cms-mem: A = %08x is a dispatcher base and this route's own "
                    "mechanism\n", a);
            return 2;
        }
        if ((EXT_CELL - floor) % stride) {
            fprintf(stderr, "cms-mem: no leaf names the extended base cell %08x under floor %08x "
                    "stride %u, so this route cannot be aimed on this map\n",
                    EXT_CELL, floor, stride);
            return 2;
        }
        ext_leaf = LEAF0 + (((EXT_CELL - floor) / stride) & IDXMASK);
        aim_leaf = ext_leaf;
        aim_leaf_set = 1;
        signal(SIGINT, restore_base_and_die);
        signal(SIGTERM, restore_base_and_die);
        signal(SIGHUP, restore_base_and_die);
        signal(SIGQUIT, restore_base_and_die);
        walklen = (size_t)WALKMB << 20;
        walkbuf = malloc(walklen);
        if (!walkbuf)
            walklen = 0;
        setvbuf(stdout, NULL, _IONBF, 0);

        /* --- no output and no syscall until the base is back --- */
        cpuid_eb(ext_leaf, a, r);
        if (dbl)
            cpuid_eb(ext_leaf, a, r);
        if (dowalk)
            walk();
        cpuid_eb(XLEAF, word, r);
        /* HELD BEFORE THE RESTORE OVERWRITES THEM. `r` is reused by the two restore calls below,
           so the store's own quarters are copied out here; printing the vendor route's `eax`,
           `ecx` and `edx` instead -- which this path never sets -- reported whatever those held. */
        got = r[0];
        q8 = r[2];
        q12 = r[3];
        cpuid_eb(ext_leaf, EXT_STOCK, r);
        cpuid_eb(ext_leaf, EXT_STOCK, r);
        restored = r[0];
        aim_leaf_set = 0;
        /* --- output is safe again --- */

        printf("A = %06x via the extended dispatcher, base %06x aimed through leaf %08x\n",
               a, EXT_CELL, ext_leaf);
        printf("  [%06x] <- %08x   readback %08x   +8 %08x  +12 %08x\n",
               a, word, got, q8, q12);
        printf("base restored to %08x, read back %08x\n", EXT_STOCK, restored);
        return restored == EXT_STOCK ? 0 : 1;
    }

    /* THE MAP DECIDES WHICH ADDRESSES EXIST. A leaf names floor + stride*index, so an address
     * that is not a multiple of the stride away from the floor has no leaf at all. Refusing here
     * rather than rounding is the point: a rounded address is a different cell, and under the
     * store patch a different cell is a word of CMS's memory overwritten. */
    if ((a - floor) % stride) {
        fprintf(stderr, "cms-mem: no leaf names A = %08x -- it is not a multiple of the "
                "stride %u from the floor %08x\n", a, stride, floor);
        return 2;
    }

    setvbuf(stdout, NULL, _IONBF, 0);
    printf("A = %06x via leaf %08x (floor %08x, stride %u)%s\n", a,
           LEAF0 + (((a - floor) / stride) & IDXMASK), floor, stride,
           count > 1 ? ", read patch" : "");

    for (n = 0; n < count; n++) {
        unsigned int at = a + 16u * n;

        /* EACH LINE GETS THE SAME REFUSAL AS THE FIRST. A range walks by 16 and the stride can be
         * 4, so a run that starts on a leaf need not stay on one -- and a line the map cannot
         * name would otherwise be printed from whatever the wrapped leaf returned. */
        if ((at - floor) % stride) {
            fprintf(stderr, "cms-mem: no leaf names %08x, line %u of the run -- it is not a "
                    "multiple of the stride %u from the floor %08x\n", at, n, stride, floor);
            return 2;
        }
        leaf = LEAF0 + (((at - floor) / stride) & IDXMASK);

        eax = leaf;
        if (writing)
            ebx = word;
        __asm__ __volatile__(
            "xchgl %%ebx, %1\n\t"
            "cpuid\n\t"
            "xchgl %%ebx, %1"
            : "+a"(eax), "+r"(ebx), "+c"(ecx), "=d"(edx));

        if (writing)
            /* THE +8 AND +12 QUARTERS ARE PRINTED BECAUSE THEY ARE THE AIM GUARD. They are free
               reads from the same `CPUID` -- the store replaced one quarter's load, not all four --
               and this program did not supply them, so a caller that knows what those two cells
               hold can tell "the cell held something unexpected" from "the arithmetic did not land
               where you meant". Printing only EAX left the second indistinguishable from the first,
               and a driver built on this had nothing to check its own aim against. */
            printf("  [%06x] <- %08x   readback %08x   +8 %08x  +12 %08x\n",
                   at, word, eax, ecx, edx);
        else
            printf("  [%06x] %08x   [%06x] %08x   [%06x] %08x   [%06x] %08x\n",
                   at, eax, at + 4, ebx, at + 8, ecx, at + 12, edx);
    }
    return 0;
}
