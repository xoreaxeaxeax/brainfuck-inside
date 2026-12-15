# The disassembler

[`cms-dis`](../tools/cms-dis) turns a Code Morphing Software (CMS) image — the firmware that
implements x86 on a Transmeta CPU — into native VLIW (very long instruction word) listings. Given
an image it identifies the build, sets the decode bounds, and prints any address range.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

A reader with no image can still run [the payload example](#example-a-payload-file) below.

## The bundle

Operations printed at one address are slots of one bundle, 64 or 128 bits wide, and issue
together: a line can carry an ALU0 and an ALU1 operation, a load or store, and a branch at once. Each line carries its operation's
address, and a bundle's operations can print from an address above the one a branch targets, so a
range starting exactly at a target may show its first line a few bytes higher.
[The instruction set](../isa/README.md) defines the spellings a listing prints: the slot names
`ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store
touches; the integer registers `%rNN`, among them `%zero`, `%sink` and `%sp`; and the special
registers written `srNN`
([`isa/bundle-packing.asm`](../isa/bundle-packing.asm) annotates the window below).

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0f9970-0x0f99b0 --no-words
```

```asm
0f9970  ALU1  shri       %r44,%r58,12
0f9978  LSU   ld         %r37,[%r36]  ; sel=20
0f9978  ALU1  rdsr2      %sink,sr44
0f9980  ALU0  addi       %r34,%r37,1
0f9980  BRU   br.ne      0x0f9a30
0f9988  LSU   st         [%r39],%r38  ; sel=28
0f9988  ALU1  sub        %sink,%r35,%zero
0f9990  LSU   st         [%r36],%r34  ; sel=28
0f9990  BRU   br.eq      0x0f9a90
0f99a0  ALU1  or         %r41,%r26,%zero
0f99a0  BRU   call       0x0fd980
```

## Example: A payload file

A payload about to be planted is not in an image yet, and `--code-start` with `--data-start` points
the decoder at a bare file, where an offset is its address. The program in
[`demos/pi/`](../demos/pi/README.md) is in this tree, so this runs with no firmware — the chain
that divides is 32 bundles long, starting `0x250` into the file
[`demos/pi/pi.asm`](../demos/pi/pi.asm):

```sh
$ python3 tools/cms-dis demos/pi/pi.bin 0x248-0x260 --code-start 0x0 --data-start 0x1000 --no-words
```

```asm
000248  ALU1  shli.c     %r46,%r38,1
000250  ALU0  shl1s.c    %r46,%r46,1
000250  ALU1  divstep    %r45,%r45,%r39
000258  ALU0  shl1s.c    %r46,%r46,1
000258  ALU1  divstep    %r45,%r45,%r39
```

Each bundle pairs the processor's own divide step with the shift that collects
its quotient bit, which is why the two operations share an address: one bundle,
two slots, issued together.

The same invocation reads any payload. Over [`bf/handler.bin`](../bf/handler.bin), the Brainfuck
interpreter, its first three bundles are register moves [`bf/handler.asm`](../bf/handler.asm):

```sh
$ python3 tools/cms-dis bf/handler.bin 0x0-0x40 --code-start 0x0 --data-start 0x1000
```

```asm
000000  ALU1  138ac6ff  or         %r43,%r6,%zero
000008  ALU1  1388c3ff  or         %r35,%r3,%zero
000010  ALU1  138b07ff  or         %r44,%r7,%zero
```

Be cautious in writing binary payloads, simple mistakes can radically change the
byte interpretation; for example a zero where a bundle header belongs makes the
decoder take sixteen bytes where eight were meant.
[[`bundle-trap.asm`](bundle-trap.asm)] The second word of a bundle carries its
header, and a zero there declares type 0, the 128-bit form. Zeroing the second
word of the first bundle above, and leaving the second bundle untouched, gives
this, and the sixteen bytes ship so the command runs with no firmware of your
own:

```sh
$ python3 tools/cms-dis disassembler/bundle-trap.bin 0x0-0x10 --code-start 0x0 --data-start 0x1000
```

```asm
000000  LSU   d4800003  nop.2      %r0,[%r0]  ; sel=0
000000  ALU1  1388c3ff  or         %r35,%r3,%zero
000000  ALU0  00000000  000000000.w0 %r0,%r0,%r0
000000  imm            0x138ac6ff
```

Two bundles became one: the second bundle's operation prints as a slot of the bundle that ate it,
the first bundle's operation has become that bundle's 32-bit immediate, and the all-zero ALU0 word
prints its raw opcode bits where a mnemonic would be. Writing a payload one bundle per sixteen-byte
line, with the gaps left as zeros, lays exactly this trap: each gap becomes a header.

## Names

The mnemonics differ in standing. Transmeta published no native instruction set, so every name here
was read off the images or measured on a part: some are settled by a measurement no other
explanation of the encoding fits, some are read off the x86 interpreter's decode table, and some are
this project's label for a slot whose meaning is bounded. An encoding with no established name
prints its nine opcode bits instead
[[`unnamed-encoding.asm`](unnamed-encoding.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x16d188-0x16d198
```

```asm
16d188  ALU0  subi      %sink,%r40,-1
16d188  ALU1  ori       %r58,%zero,1
16d190  LSU   ld        %r35,[%sp]  sel=4
16d190  ALU1  001111011 %r59,%r40,11
16d190  ALU0  addi      %r36,%sp,4
16d190  BRU   br.eq     0x16d268
```

The five operations beside `001111011` are named. `cms-dis --legend` prints what each mnemonic
rests on — worth reading before you build on one.

## Usage

```sh
python3 tools/cms-dis cms.image 0x0f9970-0x0f99b0                 # the operations in a range
python3 tools/cms-dis cms.image --words 0x0f9970-0x0f9990         # the 32-bit words, four to a line
python3 tools/cms-dis cms.image --build                           # the build and its decode bounds
python3 tools/cms-dis --legend                                    # what each mnemonic rests on
python3 tools/cms-dis payload.bin 0x0-0x40 --code-start 0x0 --data-start 0x1000
```

`--words` prints the input the decode reads, four words to a line:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x0f9970-0x0f9990
```

```text
0f9970: 09bb3a0c d4800003 160facb7 a5095493
0f9980: aa01f346 f038a501 170fa3ff a447269f
```

[Back to the overview](../README.md)

## Annotated listings

- [`bundle-trap.asm`](bundle-trap.asm): Lays the sixteen bytes a zeroed header word makes the decoder read as one bundle
- [`unnamed-encoding.asm`](unnamed-encoding.asm): Writes a later shift's count operand with an encoding that has no established name

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
