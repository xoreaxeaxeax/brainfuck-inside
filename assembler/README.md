# The assembler

[`cms-asm`](../tools/cms-asm) composes a native VLIW (very long instruction word) bundle from a
header and the operand fields it fills in. Hand it a Code Morphing Software (CMS) image — the
firmware that implements x86 on a Transmeta CPU — and the header comes out of a real instruction
there, so the bundle has a provenance in code the CPU already runs, and no form that image never
uses can be emitted. Hand it none and the header, the layouts and the candidate set for each
field come from [`isa-bundles.json`](../data/isa-bundles.json) shipped beside it:
ten layouts, 1,038 candidate sets taking a mnemonic to an operation word, and the filler words.

`gate`, `templates`, `degenerate` and `compare` report counts over an image and need one. The
others do not: `asm` and `fields` compose from those tables, `names` reports on them, `emit` takes
its file positionally, and `build` reads nothing but its source. So every example here except
[the templates](#the-templates) and [the round trip](#example-the-round-trip-over-a-whole-image)
runs on the published tree alone.

The listings that name an image are from a CMS 4.5.2 image
— [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

## Example: From text to a word

Three native instructions, each printed as its operation word and the word beside it that completes
the bundle:

```sh
$ echo 'ALU1 ori  %r34,%zero,5
ALU1 addi %r34,%r34,1
ALU1 or   %r35,%r34,%zero' | python3 tools/cms-asm asm
```

```text
13b8bf05 d4b00000    ; ALU1  ori  %r34,%zero,5
1038a201 d4b00000    ; ALU1  addi %r34,%r34,1
1388e2ff d4b00000    ; ALU1  or   %r35,%r34,%zero
```

Each line is one 8-byte bundle of layout type 2, holding the operation in the second arithmetic
slot, ALU1, and filler in the first, ALU0, whose top three bits are the header. The filler word is
the shipped table's, since this invocation names no image; `--image` takes it from a bundle that
image already holds. Feeding the hex back through [`cms-dis`](../disassembler/README.md) decodes to
the same three instructions.

## Example: A whole program

[`demos/pi/pi.asm`](../demos/pi/pi.asm) computes pi in Q28 fixed point and
printing `3.14159265` out of the serial port — and `build` turns it back into
the binary that ships beside it:

```sh
$ python3 tools/cms-asm build demos/pi/pi.asm --expect demos/pi/pi.bin
```

```text
build: identical to demos/pi/pi.bin, 1608 bytes
```

**`build` reads nothing but its source**, which names every field: where `asm` above took its header
from the shipped table, a payload's source carries the whole bundle, so `build` emits every
layout the program uses rather than the single type-2 form the shipped table supplied above.

## The templates

With `--image`, a header comes from a template — a bundle that image already holds — whose other
slots are kept while the chosen slot's operand fields are replaced, so no emitted bundle carries a
header the CPU has never executed. A bundle's slots are the arithmetic pair `ALU0` and `ALU1`, the
load/store slot `LSU` and the branch slot `BRU`, and a form that takes a 32-bit immediate has a
template of its own. The shipped table's filler words stand in where no image is named.
The top three bits are part of that header in the ALU and LSU slots, and a rendered operation
does not carry them.

```sh
$ python3 tools/cms-asm --image cms-4.5.2.image templates   # this one needs the image
```

```text
ALU0         template 0x08e0e8  bundle type 2  4659 sites in that layout
ALU0  imm32  template 0x08e028  bundle type 2  3906 sites in that layout
ALU1         template 0x08e030  bundle type 2  11717 sites in that layout
ALU1  imm32  template 0x08e000  bundle type 0  1146 sites in that layout
LSU          template 0x08e010  bundle type 1  8293 sites in that layout
LSU   imm32  template 0x08e270  bundle type 0  574 sites in that layout
BRU          template 0x08e570  bundle type 3  4548 sites in that layout
```

## Fields

The field mode is used for when a token two branch types render identically.
[[`ambiguous-branch.asm`](ambiguous-branch.asm)] illustrates the problem:
`ret.eq` admits
`type=1,cond=4,b24=0,ind=0,target=0` at 193 sites and `type=3,cond=4,...` at 99, and no renderer
change reaches that, because neither type is dropping a field — they are two encodings of the
conditional return under one name. `cms-asm --image` refuses such a line as ambiguous and names the
field-mode command that reaches each candidate. The refusal needs the image, because it rests on
how many sites carry each encoding; with no `--image` the same line
assembles by rule and names the alternatives in a trailing note instead. The `fields` form takes
the field values directly and emits the one word, and an out-of-range field is refused rather than
masked:

```sh
$ python3 tools/cms-asm fields --slot ALU1 --op 0x13b --rd 34 --ra 63 --imm 5
```

```text
13b8bf05 d4b00000    ; ALU1  ori        %r34,%zero,5
```

## Example: The round trip over a whole image

`gate` assembles every operation the disassembler reads and compares the result to the original
word:

```sh
$ python3 tools/cms-asm --image cms-4.5.2.image gate
```

```text
   exact                     155178   live  130773
   ambiguous-key               2927   live     873
   filler-unprinted           74715   live       0
   note-not-operand              22   live      22
   sr-operands-unprinted       5149   live    5149
   exact over all 237991 slots         65.20%
   exact over 136817 live operations  95.58%
   bits 29-31: the bundle's own header at 105043 of 211532 ALU/LSU slots and a live operation field at 106489;
               one discovered template per slot already holds them at 109958 (52.0%)
               in the BRU slot they are the branch type, and they come from the text's own candidate set
   forced failures: a perturbed expectation fails the comparison, a refusing class refuses, an empty comparison fails, and all 21 degenerate inputs refuse
```

The classes below `exact` are the operations `cms-asm` declines to assemble from text alone —
filler the renderer leaves unprinted, special-register operands, the ambiguous keys — so the figure
to take from it is the 95.58% of live operations that round-trip bit-identical. This is the tool
that built the Brainfuck handler behind the [new instruction](../bf/README.md).

## Example: A payload as source, and back

A payload is a file of bundles, and `emit` writes one as source while `build` reads it back:

```sh
$ python3 tools/cms-asm emit bf/handler.bin --base 0x1b2f00 --out handler.asm
$ python3 tools/cms-asm build handler.asm --expect bf/handler.bin
```

```text
handler.asm: 137 bundles, 553 lines, 0 field tails, 0 raw-word escapes
build: identical to bf/handler.bin, 1096 bytes
```

Neither `emit` nor `build` opens an image, so this round trip runs on the files named in it.
What `emit` adds to the dialect [the second example](#example-a-whole-program) uses is the reverse
direction: a binary nobody wrote source for comes back as source.

One line per slot, and every field on it:

```asm
.org 0x1b2f00
        ALU1  or         %r43,%r6,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
L_1b2f48:
        ALU1  sub        %sink,%r46,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
```

`;;` closes a bundle, `cmit` sets its commit bit, a label names a branch target, and `.org` sets
the load address, so moving a payload is one edit rather than one per branch [[`relocate.asm`](relocate.asm)]. Six words at one origin, rebuilt at another, move one word and no other:

```sh
$ python3 tools/cms-asm build assembler/relocate.asm --out relocate.bin   # .org 0x100000
$ xxd -p relocate.bin
```

```text
ffe28813030080d404233910030080d400000280030080f4
```

Editing its `.org` to `0x200000` and rebuilding gives `00000480` in place of `00000280`, the
branch word, with the other five words unchanged. Nothing is defaulted.
The filler slots are written out; a branch line carries `{t=N}`, the three top bits of a slot that
does not hold the bundle's header; and a line that does not determine its word takes a field tail —
`{w=}` for a width the name does not carry, `{op=0xNNN}` where the opcode table names several
operations the same way or none, `{rd=} {ra=} {rb=}` where the rendering prints no register, and
`{word=0x…}` as the last resort.

## Usage

```sh
python3 tools/cms-asm asm                            # one operation per line, from text
python3 tools/cms-asm fields --slot ALU1 --op 0x13b --rd 34 --ra 63 --imm 5
python3 tools/cms-asm --image cms.image templates    # the template per slot
python3 tools/cms-asm --image cms.image gate         # round-trip every operation in the image
python3 tools/cms-asm --image cms.image degenerate   # every under-specified input must refuse
python3 tools/cms-asm emit payload.bin --base 0x1b2f00 --out payload.asm
python3 tools/cms-asm build payload.asm --expect payload.bin
```

[Back to the overview](../README.md)

## Annotated listings

- [`relocate.asm`](relocate.asm): Holds six words at one origin, of which only the branch changes when the origin moves
- [`ambiguous-branch.asm`](ambiguous-branch.asm): Carries a branch whose condition field is set and which is taken regardless, beside two that clear that field

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
