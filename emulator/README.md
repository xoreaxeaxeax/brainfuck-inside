# The emulator

[`cms-emu`](../tools/cms-emu) executes a Transmeta CPU's native VLIW (very long instruction word) operations on an
ordinary machine, with the standard library alone. It fetches them in bundles — 64 or
128 bits of operations that issue together — from either a Code Morphing Software (CMS) image, the
firmware that implements x86 on the CPU, or a flat payload binary at the address it will be planted
at. A run reports every port write, every physical address it reaches, and the register file at
exit, so a payload can be run here before it is installed somewhere a mistake costs a power cycle.

A CMS image and a vendor firmware-update file are yours to bring; the commands call them
`cms.image` and `update.bin`, and their addresses are a CMS 4.5.2 image's. In a trace, a store
prints its selector — the field that names the address space it touches — then the guest
address, the physical address it resolved to, and the word written.

## Example: Computing pi

The `payload` subcommand needs no image at all. [`demos/pi/`](../demos/pi/README.md) computes pi in
Q28 fixed point by Machin's formula and prints the digits out of the serial port:

```sh
$ python3 tools/cms-emu payload demos/pi/pi.bin --base 0x57270 --inf
```

```text
  057308  st sel28 00200000 -> 3eb00000 = 3243f6a8
  0575e0  out 03f8 <- 00000033 '3' w1
  0575e0  out 03f8 <- 0000002e '.' w1
  0575e0  out 03f8 <- 00000031 '1' w1
  0575e0  out 03f8 <- 00000034 '4' w1
  0575e0  out 03f8 <- 00000031 '1' w1
  0575e0  out 03f8 <- 00000035 '5' w1
  0575e0  out 03f8 <- 00000039 '9' w1
  0575e0  out 03f8 <- 00000032 '2' w1
  0575e0  out 03f8 <- 00000036 '6' w1
  0575e0  out 03f8 <- 00000035 '5' w1
  0575e0  out 03f8 <- 0000000d '.' w1
  0575e0  out 03f8 <- 0000000a '.' w1
          exit -> 050040, outside the planted region
registers (hex):
  %r29 = 3243f6a8  %r30 = 00200000  %r34 = 00448d48
```

The twelve bytes are `3`, `.`, `1`, `4`, `1`, `5`, `9`, `2`, `6`, `5`, a carriage return and a line
feed, which is what a terminal on the other end of the cable shows. `0x3243f6a8`, stored and also left in `%r29`, is the same number as a
Q28 fixed-point word — twenty-eight fraction bits — and it is the true value of pi to the bit.

Each of its divisions runs the hardware's own divide step, the operation x86's
`DIV` is built from: one bundle pairs the step with a shift and yields one quotient bit, and no
single instruction takes a dividend and a divisor and returns a quotient [[`divide-chain.asm`](divide-chain.asm)][[`multiword-shift.asm`](multiword-shift.asm)][[`multiword-subtract.asm`](multiword-subtract.asm)][[`top-bit-shift.asm`](top-bit-shift.asm)].

x86's own `DIV` worker is built the same way and runs three widths of the step in one routine:
`0x0985a0-0x098800` on 4.4.0#3 holds 149 operation slots, 56 of them `divstep` -- 32 at full
width, 16 `divstep.h` and 8 `divstep.b`
[[`divide-worker-4403.asm`](divide-worker-4403.asm)].

## Example: Rebuilding an image

The code that inflates a CMS image out of a vendor firmware-update file is itself native code
carried inside that file, so [`unpack452`](../tools/README.md#unpack452) rebuilds an image by
driving this emulator through it. Three seconds of emulation produces one:

```sh
$ python3 tools/unpack452 update.bin cms.image
```

```text
record 0: dest 08e000 size 0f83a0 packed, 2450062 bundles emulated
record 1: dest 1863a0 size 001fa0 packed, 20169 bundles emulated
record 6: dest 189a40 size 0001c0 packed, 997 bundles emulated
record 7: dest 189c00 size 007f60 raw copy of 8152 words
record 8: dest 191b60 size 027a20 raw copy of 40584 words
wrote cms.image: 0x0..0x1b95a0
```

In the 1.8 MB file it writes, file offset equals native address, which is the form
[`cms-dis`](../disassembler/README.md) and the other [tools](../tools/README.md) read.

The stub those 2.4 million bundles run is in neither file a reader holds — not in the update, which
carries it compressed, and not in the image, which is its output — so `--write-stub` writes the
inflated payload at its base `0x280000` and the stub can be read like any other image. It picks each
slot's word out of a stream of its own or substitutes a nop constant, four per bundle, and then
stores the four as one 16-byte bundle, which is the step no decompressor performs
[[`unpacker-stub.asm`](unpacker-stub.asm)]:

```sh
$ python3 tools/unpack452 update.bin cms.image --write-stub cms-stub.image
$ python3 tools/cms-dis cms-stub.image 0x2808f0-0x280918 --no-words
```

```asm
2808f0  ALU0  addi       %r36,%r3,4
2808f0  ALU1  addi       %r35,%r3,8
2808f8  LSU   st         [%r3],%r9  ; sel=28
2808f8  ALU1  addi       %r34,%r3,12
280900  LSU   st         [%r35],%r0  ; sel=28
280900  ALU1  or         %r0,%r40,%r17
280908  LSU   st         [%r36],%r5  ; sel=28
280908  ALU1  subi       %sink,%r6,7
280910  LSU   st         [%r34],%r0  ; sel=28
280910  ALU1  addi       %r3,%r3,16
280910  BRU   br.nbe     0x280ca0
```

## Example: Dry-running a payload

`payload` takes a flat binary and the address it will be planted at, because a payload's branches
are absolute. The serial-port bring-up payload in [`serial/`](../serial/README.md) runs to
completion here:

```sh
$ python3 tools/cms-emu payload serial/hello.bin --base 0x57270 --inf
```

```text
  0572b0  out 03f0 <- 00000051 'Q' w1
  0572e0  out 03f0 <- 00000023 '#' w1
  057310  out 03f0 <- 00000007 '.' w1
  057348  out 03f1 <- 00000004 '.' w1
  057380  out 03f0 <- 00000030 '0' w1
  0573b8  out 03f1 <- 00000001 '.' w1
  0573f0  out 03f0 <- 000000bb '.' w1
  057428  out 03fb <- 00000080 '.' w1
  057460  out 03f8 <- 0000000c '.' w1
  057498  out 03f9 <- 00000000 '.' w1
  0574d0  out 03fb <- 00000003 '.' w1
  057508  out 03fa <- 00000007 '.' w1
  057540  out 03f8 <- 00000068 'h' w1
  057570  out 03f8 <- 00000065 'e' w1
  0575a0  out 03f8 <- 0000006c 'l' w1
  0575d0  out 03f8 <- 0000006c 'l' w1
  057600  out 03f8 <- 0000006f 'o' w1
          exit -> 050040, outside the planted region
registers (hex):
  %r25 = 0000000a  %r39 = 11111111  %r43 = 000003f8
```

Each line is one port write, in the order the payload made it. This payload unlocks the super-I/O
chip, sets the UART divisor, and pushes `hello world` out of the transmit register; the exit line
names the branch that left the planted region, back to the loader at `0x050040`
[[`reset/trampoline.asm`](../reset/trampoline.asm)].

A payload that waits in a delay loop outlives the default budget of 100,000 bundles, and this one
spends about two million between characters, so both examples above run under `--inf`. That leaves
three stops: a branch out of the planted region, a fetch with no bundle behind it, and Ctrl-C, which
reports the trace it reached and says the run ended there rather than where the payload exits.
`--max-bundles N` is the other way, for a payload whose exit is in doubt; a run that reaches the
budget stops and names the address it stopped at.

## Example: Running from an image

`run` starts at an address in an image, and `--reg` loads the registers a caller would have passed.
A SHA-1 context initializer sits at `0x0b24e0` on 4.5.2 and takes the buffer address in `%r40` [[`hash-init.asm`](hash-init.asm)] — SHA-1 is the
hash CMS checks a signed firmware update under ([`update/`](../update/README.md)):

```sh
$ python3 tools/cms-emu run cms.image 0x0b24e0 --reg 40=0x200000
```

```text
registers (hex):
  %r0  = c3d2e1f0  %r1  = 00200010  %r2  = 10325476
  %r3  = 0020000c  %r4  = 98badcfe  %r5  = 00200008
  %r6  = efcdab89  %r7  = 00200004  %r8  = 67452301
  %r40 = 00200000
```

The five words of SHA-1 initial state are in `%r8`, `%r6`, `%r4`, `%r2` and `%r0`, and beside each
one is the address the routine stored it at: `0x200000` through `0x200010`, four bytes apart, in the
buffer `--reg` supplied.

## Usage

```sh
python3 tools/cms-emu run cms.image 0x0b24e0        # bundles from an address in an image
python3 tools/cms-emu payload bf/handler.bin --base 0x1b2f00   # a payload at its planted address
python3 tools/cms-emu coverage                       # the opcodes it executes
```

| Flag | Where | What it does |
|---|---|---|
| `--reg N=VALUE` | `run`, `payload` | load register `N` before the first bundle; repeatable |
| `--base ADDR` | `payload` | the address the payload is planted at, which its branches use |
| `--entry ADDR` | `payload` | where to start, defaulting to `--base` |
| `--max-bundles N` | `run`, `payload` | stop after `N` bundles; the default is 100,000 |
| `--inf` | `run`, `payload` | no bundle limit, so the run ends only where the payload does; a program that never exits runs until Ctrl-C, which reports the trace reached |
| `--allow-unmodeled` | `run` | print the trace for a run that met an operation outside the set `coverage` lists |

[Back to the overview](../README.md)

## Annotated listings

- [`divide-chain.asm`](divide-chain.asm): Divides by one quotient bit per step, on a chain whose length the operand widths select
- [`divide-worker-4403.asm`](divide-worker-4403.asm): x86's DIV worker on 4.4.0#3, whose 149 slots hold 56 divide steps
- [`multiword-subtract.asm`](multiword-subtract.asm): Subtracts one multi-word value from another in place, carrying a borrow between words
- [`multiword-shift.asm`](multiword-shift.asm): Shifts a multi-word value right one word at a time, carrying the bits that cross each boundary
- [`top-bit-shift.asm`](top-bit-shift.asm): Shifts a value left one bit at a time, counting the shifts and testing its top bit on each pass
- [`hash-init.asm`](hash-init.asm): Stores SHA-1's five initial words into the buffer whose address arrives in %r40
- [`unpacker-stub.asm`](unpacker-stub.asm): Picks each slot's word out of its own stream or a nop constant, then writes the four as one bundle

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
