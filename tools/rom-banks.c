/* rom-banks -- dump the boot ROM's four banks from a running part, and carve the loader window.
 *
 * The 2 MB boot ROM is four 512 KiB banks and only one of them is decoded at a time. The north
 * bridge's ROMCTL register picks which, so a guest that walks the bank select reads all four
 * through the one window at 0xFFF80000. `bootchain`, the warm-reset chapter and the boot chapter
 * each take a 64 KiB window carved from bank 0, and --loader writes exactly that file.
 *
 *   cc -O1 -o rom-banks rom-banks.c         # on the part; it reads the part's own window
 *   sudo ./rom-banks --probe                # read ROMCTL and stop
 *   sudo ./rom-banks --loader loader.bin    # the 64 KiB `bootchain` takes
 *   sudo ./rom-banks --out rom              # all four: rom.bank0.bin .. rom.bank3.bin
 *
 * C RATHER THAN A SCRIPT, AND THE REASON IS THE WINDOW. On 32-bit x86 a read() of /dev/mem stops at
 * the top of RAM and 0xFFF80000 is far above it, so the window is reachable only by mmap -- and
 * the parts this runs on carry Python 2.6, where that offset does not survive the interpreter's
 * own off_t. mmap from C takes it directly.
 *
 * ROMCTL IS WRITABLE ONLY WHERE THE OEM TABLE SAYS SO. Bits 2:1 of `00:00.0 +0xA1` are the bank
 * select and a secure bit in the OEM table gates the write. Where that bit is set the write is
 * refused and the readback still shows the old bank, which this program reports and then dumps
 * nothing, rather than writing a file full of the wrong bank.
 *
 * THE WINDOW IS NOT THE BIOS WHILE A NON-BIOS BANK IS SELECTED. Bank 3 holds the x86 BIOS and is
 * what a part runs with; while bank 0, 1 or 2 is mapped, a firmware callback or an SMI fetching
 * from 0xFFF80000 reads whatever is there now. So one bank is selected at a time and every step
 * prints before it happens -- a part that stops names the bank that stopped it. The bank loop
 * reads the booting bank first as its control and restores nothing between later selects, so the
 * window is off bank 3 from the first select after that control; the reset
 * default goes back after the last of them, whatever else happens, and its readback is printed.
 *
 * TOW IS NEVER SET. Bit 3 of ROMCTL is the top-of-window override; this refuses to run at all if
 * it is already set, and never sets it.
 *
 * THE CONTROL IS INTRINSIC. The window is read once before ROMCTL is touched, which is the bank
 * the part boots with, and that same bank's dump through the bank select has to reproduce it byte
 * for byte. A mismatch means the bank numbering or the dump path is wrong and the other three
 * banks would mean nothing, so the run stops instead of writing them.
 */
/* pread/pwrite are XSI, and the compilers on these parts are old enough to need saying so:
 * gcc 4.4.5 without this emits an implicit declaration, after which the file offset is passed as
 * an int. Harmless for ROMCTL at 0xa1 and wrong the moment an offset needs more than 32 bits. */
#define _XOPEN_SOURCE 500

#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#define CFG        "/proc/bus/pci/00/00.0"
#define ROMCTL     0xa1
#define WINDOW     0xfff80000UL
#define BANKSZ     0x80000UL
#define LOADER_OFF 0x70000UL           /* the loader runs in place out of bank 0's top 64 KiB */
#define LOADER_LEN 0x10000UL
#define LOADER_BASE 0x3ff0000UL        /* where `bootchain` decodes that window */

static int cfg_read(unsigned char *out)
{
    int fd = open(CFG, O_RDONLY);
    ssize_t n;

    if (fd < 0) {
        fprintf(stderr, "rom-banks: cannot open %s -- this runs on the part, as root\n", CFG);
        return -1;
    }
    n = pread(fd, out, 1, ROMCTL);
    close(fd);
    if (n != 1) {
        fprintf(stderr, "rom-banks: short read of %s at %#x\n", CFG, ROMCTL);
        return -1;
    }
    return 0;
}

/* 0 when the part accepted the write, judged by reading the register back. */
static int cfg_write(unsigned char v)
{
    unsigned char got;
    int fd = open(CFG, O_RDWR);
    ssize_t n;

    if (fd < 0)
        return -1;
    n = pwrite(fd, &v, 1, ROMCTL);
    close(fd);
    if (n != 1)
        return -1;
    if (cfg_read(&got))
        return -1;
    return got == v ? 0 : -1;
}

static unsigned char *window_read(void)
{
    unsigned char *buf, *map;
    int fd = open("/dev/mem", O_RDONLY);

    if (fd < 0) {
        fprintf(stderr, "rom-banks: cannot open /dev/mem\n");
        return NULL;
    }
    map = mmap(NULL, BANKSZ, PROT_READ, MAP_SHARED, fd, (off_t)WINDOW);
    if (map == MAP_FAILED) {
        fprintf(stderr, "rom-banks: cannot map %#lx..%#lx of /dev/mem. The window sits far above "
                "RAM, so read() will not reach it and mmap is the only path\n",
                WINDOW, WINDOW + BANKSZ - 1);
        close(fd);
        return NULL;
    }
    buf = malloc(BANKSZ);
    if (buf)
        memcpy(buf, map, BANKSZ);
    munmap(map, BANKSZ);
    close(fd);
    if (!buf)
        fprintf(stderr, "rom-banks: out of memory for a %lu-byte bank\n", BANKSZ);
    return buf;
}

static int write_file(const char *path, const unsigned char *p, unsigned long n)
{
    FILE *f = fopen(path, "wb");

    if (!f || fwrite(p, 1, n, f) != n) {
        fprintf(stderr, "rom-banks: cannot write %s\n", path);
        if (f)
            fclose(f);
        return -1;
    }
    fclose(f);
    printf("wrote %s, %lu bytes\n", path, n);
    return 0;
}

static int usage(int rc)
{
    fprintf(rc ? stderr : stdout,
            "usage: rom-banks [--probe] [--loader FILE] [--out STEM]\n"
            "  --probe         print ROMCTL and the selected bank, then stop\n"
            "  --loader FILE   write bank 0's 64 KiB loader window, which `bootchain` takes\n"
            "  --out STEM      write STEM.bank0.bin through STEM.bank3.bin\n"
            "Needs a part, root, /dev/mem and %s.\n", CFG);
    return rc;
}

int main(int argc, char **argv)
{
    const char *loader = NULL, *stem = NULL;
    unsigned char orig, got, want[4];
    unsigned char *banks[4], *baseline = NULL;
    int probe = 0, nwant = 0, sel, i, k, rc = 0;
    char path[512];

    for (i = 0; i < 4; i++)
        banks[i] = NULL;
    for (i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h"))
            return usage(0);
        else if (!strcmp(argv[i], "--probe"))
            probe = 1;
        else if (!strcmp(argv[i], "--loader") && i + 1 < argc)
            loader = argv[++i];
        else if (!strcmp(argv[i], "--out") && i + 1 < argc)
            stem = argv[++i];
        else {
            fprintf(stderr, "rom-banks: no such option %s\n", argv[i]);
            return 2;
        }
    }
    if (!probe && !loader && !stem)
        return usage(2);

    if (cfg_read(&orig))
        return 1;
    sel = (orig >> 1) & 3;
    printf("ROMCTL 0x%02x: bank select %d, serial bit %d, TOW %d\n",
           orig, sel, orig & 1, (orig >> 3) & 1);
    if (probe)
        return 0;
    if (orig & 0x08) {
        fprintf(stderr, "rom-banks: TOW is already set in ROMCTL (0x%02x); refusing to run\n", orig);
        return 1;
    }

    printf("reading the window at %#lx as the part boots it -- bank %d, the control\n",
           WINDOW, sel);
    baseline = window_read();
    if (!baseline)
        return 1;

    /* The booting bank goes first: it is the control, and nothing is written until it agrees. */
    want[nwant++] = (unsigned char)sel;
    for (i = 0; i < 4; i++)
        if (i != sel && (stem || (loader && i == 0)))
            want[nwant++] = (unsigned char)i;

    for (k = 0; k < nwant; k++) {
        int bank = want[k];
        unsigned char v = (unsigned char)((orig & ~0x06 & ~0x08) | (bank << 1));

        printf("\nBANK %d\n  ROMCTL <- 0x%02x\n", bank, v);
        if (cfg_write(v)) {
            if (cfg_read(&got) == 0)
                printf("  readback 0x%02x selects bank %d, so the write did not take. The OEM "
                       "table's secure bit gates it on this part\n", got, (got >> 1) & 3);
            if (bank == sel) {
                fprintf(stderr, "rom-banks: the control bank itself could not be selected\n");
                rc = 1;
                break;
            }
            rc = 1;
            continue;
        }
        printf("  reading %#lx..%#lx\n", WINDOW, WINDOW + BANKSZ - 1);
        banks[bank] = window_read();
        if (!banks[bank]) {
            rc = 1;
            break;
        }
        printf("  %lu bytes\n", BANKSZ);
        if (bank == sel) {
            if (memcmp(banks[bank], baseline, BANKSZ)) {
                fprintf(stderr, "rom-banks: bank %d read through the bank select does not match "
                        "the same bank read before ROMCTL was touched, so the bank numbering or "
                        "the dump path is wrong and the other banks would mean nothing\n", bank);
                rc = 1;
                break;
            }
            printf("  matches the pre-ROMCTL read of the same bank, so the path is good\n");
        }
    }

    printf("\nROMCTL <- 0x%02x, the reset default\n", orig);
    if (cfg_write(orig))
        fprintf(stderr, "rom-banks: ROMCTL did not go back to 0x%02x -- read it before trusting "
                "the next thing that touches the window\n", orig);
    if (cfg_read(&got) == 0)
        printf("ROMCTL 0x%02x\n", got);

    if (!rc && stem)
        for (i = 0; i < 4; i++)
            if (banks[i]) {
                snprintf(path, sizeof(path), "%s.bank%d.bin", stem, i);
                if (write_file(path, banks[i], BANKSZ))
                    rc = 1;
            }
    if (!rc && loader) {
        if (!banks[0]) {
            fprintf(stderr, "rom-banks: bank 0 was not read, so there is no loader window\n");
            rc = 1;
        } else if (write_file(loader, banks[0] + LOADER_OFF, LOADER_LEN) == 0) {
            printf("  bytes %#lx..%#lx of bank 0, which `bootchain` decodes at native base %#lx\n",
                   LOADER_OFF, LOADER_OFF + LOADER_LEN - 1, LOADER_BASE);
        } else {
            rc = 1;
        }
    }
    free(baseline);
    for (i = 0; i < 4; i++)
        free(banks[i]);
    return rc;
}
