# Boot chain

From power-on to the first x86 instruction, a Transmeta CPU runs nothing but its own native code: a loader out of flash, four stages copied into low memory, the decompression of the Code Morphing Software (CMS), and CMS's startup, which ends by assembling the x86 reset state. A payload that rides the [warm-reset resume branch](../reset/README.md) into the first stage can reach the deepest point of this chain — CMS decompressed into memory and not yet running — and execute chosen native code there. [`poc/resume-plant`](../poc/resume-plant/README.md) writes the descriptor that branch reads.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

[The instruction set](../isa/README.md) defines the spellings a listing prints: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; the integer registers `%rNN`, among them `%zero` and `%sink`; and the special registers written `srNN`.

## The chain

The loader runs in place out of the top 64 KiB of boot-ROM bank 0 — bytes `0x70000`–`0x80000` of the 512 KiB bank — at native base `0x3ff0000`. It copies a trampoline to `0x50000`, which forks on the resume request [[`reset/trampoline.asm`](../reset/trampoline.asm)]; the cold path then copies three stages into low memory, each from a window of the loader's flash. Carve the loader's 64 KiB window from your bank-0 dump as `loader.bin`:

```sh
$ python3 tools/bootchain loader.bin --list
```

```text
loader       0x3ff0000   in place     flash +0x0000
trampoline   0x050000    0x050000     flash +0x2cfc
2            0x0500a8    0x0506f0     flash +0x2ea0
3            0x0518d8    0x051900     flash +0x4b24
4            0x0521c8    0x052240     flash +0x5414
```

The first address is where each stage is first decoded — the next 8-aligned address at or after
its copy destination, which for stages 2, 3 and 4 is four bytes above it: stage 2 is copied to
`0x0500a4` [[`reset/trampoline.asm`](../reset/trampoline.asm)].  The
[tools](../tools/README.md) chapter gives each stage's move from flash, which is
measured against the destination and not against this column.

Stage 4 decompresses a helper and then CMS into `0x280000`, an unpacker stub rebuilds the resident CMS image, and control reaches CMS's cold entry at `0x125330` [[`cms-entry.asm`](cms-entry.asm)]. CMS startup then assembles the x86 reset state [[`reset-state.asm`](reset-state.asm)] and the processor takes its first x86 fetch from `0xFFFFFFF0`, in the bank-3 BIOS.

## The hook ladder

Each stage hands to the next through a single branch, and that branch is a word in writable memory by the time the stage before it runs. Four payloads, one per stage boundary, each rewrite the next stage's hand-off branch:

- payload 1 at `0x57270`, reached from the resume branch, rewrites the trampoline's exit at `0x50090` [[`poc/resume-plant/return-pad.asm`](../poc/resume-plant/return-pad.asm)][[`reset/trampoline.asm`](../reset/trampoline.asm)];
- payload 2 at `0x57400` rewrites stage 2's exit at `0x50c08`;
- payload 3 at `0x57600` rewrites stage 3's exit at `0x521b0`;
- payload 4 at `0x57800` hands to stage 4 at `0x52240`.

The three stage-boundary branches take effect, and the two in the middle do not have the same shape: stage 2's exit shares its 8-byte bundle with a nop, while stage 3's shares a 128-bit bundle with a device-cell load and a register move, its branch word sitting first of the four in memory [[`stage-handoff.asm`](stage-handoff.asm)]. A patch to a bundle in the interior of a stage does not take effect: the store lands in DRAM and reads back, but the instruction the core fetches does not follow it until the writing process has retired several hundred thousand instructions. Instruction fetch is not coherent with stores on this path, so new code goes in at a stage boundary, before that stage runs.

Every plant is a DRAM write into a stage's resident copy and takes effect on the next warm reboot. No planted word survives a power cycle.

## The deepest hook

Stage 4's final `ret` is the hook that reaches CMS. In its 16-byte bundle the branch slot is the word `0x00000000` [[`stage-exit.asm`](stage-exit.asm)]; a store over that word redirects what stage 4 does with the fully built CMS image:

```sh
$ python3 tools/bootchain loader.bin --stage 4 --range 0x052910-0x052958
```

```asm
052910  ALU1  46803a6f  wrsr sr58,%r27  ; the inflater result; the ret transfers into CMS
052950  BRU   00000000  ret             ; a store over this word redirects stage 4
```

A branch to the first payload's address, `0x057270`, boots [[`poc/resume-plant/return-pad.asm`](../poc/resume-plant/return-pad.asm)]. This `ret` runs after stage 4 inflates CMS's container and before the unpacker stub rebuilds the resident image, which is where the boot hook plants the one word that turns `CPUID` into a read or a write of CMS memory (see the [overview](../README.md)).

## Before x86

Two output paths leave the chip before x86 exists. The loader drives a software-clocked bit-serial line out a debug device cell, and the enable bit for that line is set in the shipped OEM table of the platform the chain above was read on, and clear in the seven others held. The channel a payload drove is the Super I/O UART: a correctly framed byte left it from the first hook, in the gap ahead of the BIOS's first output, and a whole string followed — [serial](../serial/README.md) covers that channel.

## Where the processor begins

Once CMS is resident it assembles the x86 reset vector from two immediates, summed by its reset dispatcher into `0xfffffff0` — twice over, into `%r40` and then into `%r35`, three bundles apart [[`reset-vector.asm`](reset-vector.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0b7948-0x0b7ac8
```

```asm
0b79a0  ALU0  oril %r8,%zero,0x0000fff0   ; reset EIP
0b7ac0  ALU0  oril %r11,%zero,0xffff0000  ; reset CS base
```

(the intervening bundles are omitted.) Both are CMS words, and the CS base governs where the first x86 instruction comes from: `0x000f0000` over it moves the first fetch to the F-segment alias and the part boots from there.

Everything from the resume branch through stage-4 entry ran on CMS 4.5.2; the reset-vector immediates are read from the 4.5.2 image.

## Annotated listings

- [`cms-entry.asm`](cms-entry.asm): Zeroes two cells, sets two pointers and the stack pointer, and makes CMS's first call
- [`stage-handoff.asm`](stage-handoff.asm): Branches from one loader stage to the next, one padded with a nop and one sharing its bundle with live operations
- [`stage-exit.asm`](stage-exit.asm): Hands the inflater's result to the link register, sets a flag word and returns into CMS
- [`reset-vector.asm`](reset-vector.asm): Carries the two immediates an x86 reset vector is summed from, and the two sums that take them
- [`reset-state.asm`](reset-state.asm): Clears the privilege field in the context word and writes four neighboring cells of on-die local data

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
