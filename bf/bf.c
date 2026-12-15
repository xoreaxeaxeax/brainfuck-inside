/* bf -- call the new instruction, and check it against a reference interpreter.
 *
 * `0f 37` is two bytes and takes its operands in registers: ESI the Brainfuck program, EBX the
 * tape, EDI the output buffer, ECX a step budget, and it returns the number of commands executed
 * in EAX. This issues it, prints what came back, and -- unless told not to -- runs the same
 * program through a reference interpreter in C and compares the output, the step count and the
 * first four tape cells. A new instruction that merely returns is not evidence that it computed
 * anything, so the comparison is the default and `--no-check` is the flag.
 *
 *   cc -O1 -o bf bf.c           # on the part; `0f 37` is x86 and so is this
 *   ./bf hello.b                # the program as a file, run to completion
 *   ./bf -e '++++++++[>+<-]>.'  # or on the command line
 *   ./bf hello.b --budget 100   # stop after 100 commands
 *   ./bf --help
 *
 * THE OPCODE HAS TO BE INSTALLED FIRST and this says so rather than dying. On a part whose decode
 * table has not been pointed at a planted handler, `0f 37` is an undefined opcode and the kernel
 * delivers SIGILL -- which as a bare crash looks like a bug in this program. So SIGILL is caught
 * and reported as what it is, with the entry address to look at.
 *
 * DS AND ES MUST AGREE. The handler loads the tape through the DS base and stores the output
 * through the ES base, so a caller whose segments differ reads and writes two different places.
 * Under Linux's flat model they agree, and this checks rather than assuming it.
 *
 * THE OUTPUT LENGTH IS NOT RETURNED. EAX is a command count, not a byte count, so the buffer is
 * filled with a sentinel first and printed up to the last cell that changed. A program whose own
 * output contains the sentinel byte would be truncated, which is why the sentinel is stated here
 * and settable.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <setjmp.h>

#define TAPE_CELLS 30000
#define OUT_BYTES  65536
/* Large enough for the generated programs under `programs/`, the largest of which is a little
   over half a megabyte. It was 65536, which silently truncated anything longer: a truncated
   program is still balanced often enough to run, and when it is not the bracket checker reports
   an offset that reads like a real diagnosis of the file rather than of the buffer. */
#define PROG_BYTES (1 << 21)
#define SENTINEL   0xa5

static sigjmp_buf jb;
static volatile sig_atomic_t caught;

static void onsig(int s)
{
    caught = s;
    siglongjmp(jb, 1);
}

/* A number or nothing. `strtoul` alone reads `--budget abc` as 0, which is this tool's spelling of
   "run to completion" -- so a typo would silently change what ran. */
static int number(const char *t, unsigned int *out)
{
    char *end;
    unsigned long v;

    if (!t || !*t)
        return 0;
    v = strtoul(t, &end, 0);
    if (*end)
        return 0;
    *out = (unsigned int)v;
    return 1;
}

static int usage(int rc)
{
    fprintf(rc ? stderr : stdout,
            "usage: bf <program.b> [--budget N] [--no-check] [--sentinel B]\n"
            "       bf -e <program> [--budget N] [--no-check] [--sentinel B]\n"
            "  <program.b>    a file holding the Brainfuck program\n"
            "  -e <program>   the program as an argument instead of a file\n"
            "  --budget N     stop after N commands; 0 runs to completion (default 0)\n"
            "  --no-check     do not compare against the reference interpreter\n"
            "  --sentinel B   the byte the output buffer is filled with (default 0x%02x)\n"
            "Needs `0f 37` pointed at a planted handler; without that it is an undefined\n"
            "opcode and this says so. Exits 2 on a refusal, 1 on a disagreement.\n", SENTINEL);
    return rc;
}

/* AN UNBALANCED PROGRAM IS REFUSED RATHER THAN COMPARED. Where a `[` has no `]` the two sides
 * cannot be scored against each other: this reference has to decide what a failed bracket scan
 * does and the handler has already decided something else, so a disagreement would be a difference
 * of convention reported as a defect in the part. Refusing also removes the only unbounded loop
 * here -- a backward scan that runs off the front used to stop at index 0, be counted, and resume
 * at index 1, which re-reached the same `]` forever on a program as short as `+++]>+.`.
 * Returns -1 when balanced, or the byte offset of the bracket that has no partner. */
static long unbalanced_at(const char *prog)
{
    size_t i, n = 0;
    long open[4096];

    for (i = 0; prog[i]; i++) {
        if (prog[i] == '[') {
            if (n == sizeof open / sizeof *open)
                return (long)i;     /* deeper than this checker goes: refuse, do not guess */
            open[n++] = (long)i;
        } else if (prog[i] == ']') {
            if (!n)
                return (long)i;
            n--;
        }
    }
    return n ? open[n - 1] : -1;
}

/* The reference. Deliberately the plainest implementation of the eight commands, because its job
 * is to disagree with the handler when the handler is wrong -- not to be fast or clever. The
 * semantics it implements are the ones the chapter states: 8-bit wrapping cells, no input stream
 * so `,` stores zero, and a byte matching no command is ignored and not counted.
 *
 * EVERY ACCESS IS BOUNDED, and a program that leaves the tape or fills the buffer stops the
 * reference rather than running off either. `cell` is signed for that reason: it was a size_t, and
 * a `<` at cell 0 then wrote to tape[(size_t)-1], which is not the tape.
 *
 * ON `[` AND `]` RESUMING AFTER THE MATCHING BRACKET: a taken `[` jumps PAST its `]` and a taken
 * `]` jumps back TO its `[`, which the loop's own `pc++` then steps past -- so neither bracket is
 * re-tested, and that is the convention `bf/handler.asm`'s scan implements. The step counts agree
 * with the project's own reference only because both resume the same way; the convention is stated
 * here because nothing else in this file would reveal it. */
static unsigned int reference(const char *prog, unsigned char *tape, size_t tapelen,
                             unsigned char *out, size_t outcap,
                             unsigned int budget, size_t *outlen, const char **stop)
{
    unsigned int steps = 0;
    long pc = 0, cell = 0;
    size_t o = 0;

    *stop = NULL;
    for (; prog[pc]; pc++) {
        int depth;

        if (budget && steps >= budget)
            break;
        switch (prog[pc]) {
        case '+': tape[cell]++; break;
        case '-': tape[cell]--; break;
        case '>':
            if ((size_t)cell + 1 >= tapelen) { *stop = "the tape's right edge"; goto done; }
            cell++;
            break;
        case '<':
            if (cell == 0) { *stop = "the tape's left edge"; goto done; }
            cell--;
            break;
        case '.':
            if (o == outcap) { *stop = "the output buffer's end"; goto done; }
            out[o++] = tape[cell];
            break;
        case ',': tape[cell] = 0; break;
        case '[':
            if (!tape[cell]) {
                /* The program is balanced, so this scan terminates on its own `]`. */
                for (depth = 1; depth; ) {
                    pc++;
                    if (prog[pc] == '[') depth++;
                    else if (prog[pc] == ']') depth--;
                }
            }
            break;
        case ']':
            if (tape[cell]) {
                for (depth = 1; depth; ) {
                    pc--;
                    if (prog[pc] == ']') depth++;
                    else if (prog[pc] == '[') depth--;
                }
            }
            break;
        default:
            continue;               /* not a command: ignored, and not counted */
        }
        steps++;
    }
done:
    *outlen = o;
    return steps;
}

static int segments_agree(void)
{
    unsigned short ds = 0, es = 0;

    __asm__ __volatile__("movw %%ds, %0" : "=rm"(ds));
    __asm__ __volatile__("movw %%es, %0" : "=rm"(es));
    return ds == es;
}

static void show(const char *what, const unsigned char *b, size_t n)
{
    size_t i;

    printf("%s %lu byte(s): \"", what, (unsigned long)n);
    for (i = 0; i < n; i++) {
        if (b[i] == '\n') printf("\\n");
        else if (b[i] == '\t') printf("\\t");
        else if (b[i] >= 0x20 && b[i] < 0x7f) putchar(b[i]);
        else printf("\\x%02x", b[i]);
    }
    printf("\"\n");
}

int main(int argc, char **argv)
{
    char *prog = NULL;
    const char *path = NULL;
    unsigned char *tape, *out, *rtape, *rout;
    unsigned int budget = 0, eax = 0, rsteps, sentinel = SENTINEL, ctl = 0;
    const char *rstop = NULL;
    size_t plen = 0, olen = 0, rolen = 0, i;
    int check = 1, inline_prog = 0, bad = 0;

    for (i = 1; i < (size_t)argc; i++) {
        if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h"))
            return usage(0);
        if (!strcmp(argv[i], "-e")) {
            if (++i == (size_t)argc)
                return usage(2);
            prog = argv[i];
            plen = strlen(prog);
            inline_prog = 1;
            continue;
        }
        if (!strcmp(argv[i], "--budget")) {
            if (++i == (size_t)argc || !number(argv[i], &budget)) {
                fprintf(stderr, "bf: --budget needs a number\n");
                return 2;
            }
            continue;
        }
        if (!strcmp(argv[i], "--sentinel")) {
            if (++i == (size_t)argc || !number(argv[i], &sentinel) || sentinel > 0xffu) {
                fprintf(stderr, "bf: --sentinel needs a byte\n");
                return 2;
            }
            continue;
        }
        if (!strcmp(argv[i], "--no-check")) {
            check = 0;
            continue;
        }
        if (argv[i][0] == '-' && argv[i][1]) {
            fprintf(stderr, "bf: no such option %s\n", argv[i]);
            return 2;
        }
        if (path || inline_prog) {
            fprintf(stderr, "bf: more than one program given\n");
            return 2;
        }
        path = argv[i];
    }
    if (!path && !inline_prog)
        return usage(2);

    if (path) {
        FILE *f = fopen(path, "rb");

        if (!f) {
            fprintf(stderr, "bf: cannot open %s\n", path);
            return 2;
        }
        prog = malloc(PROG_BYTES);
        if (!prog) {
            fprintf(stderr, "bf: out of memory\n");
            fclose(f);
            return 2;
        }
        plen = fread(prog, 1, PROG_BYTES - 1, f);
        /* A file that filled the buffer may have had more to give, and running the part that fit
           would report a program the file does not contain. */
        if (plen == PROG_BYTES - 1 && getc(f) != EOF) {
            fprintf(stderr, "bf: %s is larger than the %ld bytes this program reads, and a "
                    "truncated Brainfuck program is a different program. Nothing was issued.\n",
                    path, (long)(PROG_BYTES - 1));
            fclose(f);
            free(prog);
            return 2;
        }
        fclose(f);
        /* A trailing newline is not a command, but it is also not worth leaving in the buffer the
           instruction walks: the terminator is what stops it, so the program is trimmed to its
           last command byte and NUL-terminated here. */
        while (plen && (prog[plen - 1] == '\n' || prog[plen - 1] == '\r'))
            plen--;
        prog[plen] = '\0';
    }

    /* BOTH CHECKS COME BEFORE THE INSTRUCTION, because both failure modes are silent. */
    {
        long bad = unbalanced_at(prog);

        if (bad >= 0) {
            fprintf(stderr, "bf: the bracket at byte %ld has no partner, and an unbalanced program "
                    "cannot be scored: this program and the handler would each have to decide what "
                    "a failed bracket scan does, and a difference of convention would report as a "
                    "defect in the part. Nothing was issued. Use --no-check to run it anyway.\n",
                    bad);
            if (check)
                return 2;
        }
    }
    /* The tape would be read through one base and the output written through another, and the
       buffer this program then prints is not the one the handler wrote. */
    if (!segments_agree()) {
        fprintf(stderr, "bf: DS and ES do not agree, and the handler reads the tape through the "
                "DS base while storing output through the ES base. Nothing was issued.\n");
        return 2;
    }

    tape = calloc(TAPE_CELLS, 1);
    rtape = calloc(TAPE_CELLS, 1);
    out = malloc(OUT_BYTES);
    rout = malloc(OUT_BYTES);
    if (!tape || !rtape || !out || !rout) {
        fprintf(stderr, "bf: out of memory\n");
        return 2;
    }
    memset(out, (int)sentinel, OUT_BYTES);
    memset(rout, (int)sentinel, OUT_BYTES);

    /* Unbuffered, because the next thing this does is issue the instruction: with stdout buffered
       and stderr not, a SIGILL report overtakes the banner describing the run it refers to. */
    setvbuf(stdout, NULL, _IONBF, 0);
    printf("bf: program %lu byte(s) from %s, tape %d zeroed cell(s), budget %u, "
           "output sentinel %02x\n", (unsigned long)plen,
           inline_prog ? "the command line" : path, TAPE_CELLS, budget, sentinel);

    caught = 0;
    if (sigsetjmp(jb, 1) == 0) {
        signal(SIGILL, onsig);
        signal(SIGSEGV, onsig);
        __asm__ __volatile__(".byte 0x0f, 0x37"
                             : "=a"(eax)
                             : "S"(prog), "b"(tape), "D"(out), "c"(budget)
                             : "memory");
    }
    signal(SIGILL, SIG_DFL);
    signal(SIGSEGV, SIG_DFL);

    if (caught == SIGILL) {
        fprintf(stderr, "bf: `0f 37` raised SIGILL, so it is still an undefined opcode on this "
                "part -- the decode-table entry has not been pointed at a planted handler. On CMS "
                "4.5.2 that entry is A = 0x18e5d0 and it holds 0x00101228 when stock.\n");
        return 2;
    }
    if (caught) {
        fprintf(stderr, "bf: the instruction raised signal %d\n", (int)caught);
        return 2;
    }

    for (olen = OUT_BYTES; olen && out[olen - 1] == (unsigned char)sentinel; olen--)
        ;
    printf("bf: returned, EAX = %u step(s)\n", eax);
    show("bf: output", out, olen);
    printf("bf: tape[0..3] = %02x %02x %02x %02x\n", tape[0], tape[1], tape[2], tape[3]);

    if (!check) {
        printf("bf: not compared -- --no-check was given, so this run says the instruction "
               "returned and nothing about what it computed\n");
        return 0;
    }

    /* THE CONTROL SEPARATES "THIS ENTRY CHANGED" FROM "NOTHING RAISES #UD ANY MORE". `0f 3f` is a
     * different undefined two-byte opcode sharing the same stock raiser, so it must still trap. If
     * it does not, the run above says nothing about the decode-table entry: the part has stopped
     * delivering #UD, or something else is planted behind that encoding too. */
    caught = 0;
    if (sigsetjmp(jb, 1) == 0) {
        signal(SIGILL, onsig);
        __asm__ __volatile__(".byte 0x0f, 0x3f"
                             : "=a"(ctl)
                             : "S"(prog), "b"(rtape), "D"(rout), "c"(0u)
                             : "memory");
    }
    signal(SIGILL, SIG_DFL);
    if (caught != SIGILL) {
        printf("bf: CONTROL FAILED -- `0f 3f` did not raise SIGILL, so this part is not delivering "
               "#UD for an undefined two-byte opcode and the run above does not show that the "
               "`0f 37` entry is what changed\n");
        bad = 1;
    } else {
        printf("bf: control: `0f 3f` still raises SIGILL, so #UD delivery is intact\n");
    }
    memset(rout, (int)sentinel, OUT_BYTES);
    memset(rtape, 0, TAPE_CELLS);

    rsteps = reference(prog, rtape, TAPE_CELLS, rout, OUT_BYTES, budget, &rolen, &rstop);
    if (rstop)
        printf("bf: the reference stopped at %s after %u step(s); the comparison below covers only "
               "what it ran\n", rstop, rsteps);
    if (eax != rsteps) {
        printf("bf: STEP COUNT DISAGREES: the instruction returned %u, the reference ran %u\n",
               eax, rsteps);
        bad = 1;
    }
    /* MEASURED THE SAME WAY ON BOTH SIDES. `olen` is derived by scanning back over the sentinel,
       because the instruction returns a command count and not a byte count; taking the reference's
       exact `rolen` against it reported OUTPUT DISAGREES for identical buffers whenever a program's
       own last output byte happened to BE the sentinel. The reference's buffer is scanned the same
       way, so the asymmetry is gone and the residual limit is stated in the header. */
    for (rolen = OUT_BYTES; rolen && rout[rolen - 1] == (unsigned char)sentinel; rolen--)
        ;
    if (olen != rolen || memcmp(out, rout, olen)) {
        printf("bf: OUTPUT DISAGREES\n");
        show("  reference", rout, rolen);
        bad = 1;
    }
    for (i = 0; i < 4; i++)
        if (tape[i] != rtape[i]) {
            printf("bf: TAPE DISAGREES at cell %lu: %02x against the reference's %02x\n",
                   (unsigned long)i, tape[i], rtape[i]);
            bad = 1;
        }
    if (bad) {
        if (rstop)
            printf("bf: THIS IS NOT A VERDICT ON THE PART. The reference stopped early, so the two "
                   "ran different amounts of the program; what the handler does past %s is outside "
                   "what this tool models.\n", rstop);
        return 1;
    }
    printf("bf: agrees with the reference interpreter on the output, the step count and the "
           "first four tape cells\n");
    return 0;
}
