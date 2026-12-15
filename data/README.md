# The instruction set as data

Three machine-readable files, so a reader can build on the architecture without re-deriving it from
an image and without this project's tools. All three describe the **instruction set**; none
describes where anything sits inside a particular firmware build. `ALU0`, `ALU1`, `LSU` and `BRU`
in a record are the slot names [the instruction set](../isa/README.md) defines, one per unit that
can issue an operation.

| file | what it is a fact about |
|---|---|
| [`native-isa.json`](native-isa.json) | the vendor's own vocabulary: 249 operation names, read out of one CMS build's pointer table and string pool, with the thirteen groups 245 of them fall into |
| [`isa-opcodes.json`](isa-opcodes.json) | the encoding table, counted over the CMS 4.4.0#3 reference image: 512 opcodes, 250 of them emitted by the firmware and 262 never, over 381 (opcode, slot) pairs of which 185 carry a name |
| [`isa-bundles.json`](isa-bundles.json) | the bundle encoding itself: ten layouts with their slot offsets, the 1,038 mnemonic-to-word candidate sets the assembler keys on, 730 branch field sets and the filler words, over the same 381 slot records |

## `native-isa.json`

CMS carries its own mnemonic table: 249 names from `AAND` to `ZZFB`, indexed
by the **8-bit operation code an intermediate-representation node holds** — the routine at
`0x147fd0` in a CMS 4.1.7 image, the build this file's `source` field names, indexes
this table with it [[`index-routine.asm`](index-routine.asm)] — which is *not* the 9-bit hardware opcode the other
file is keyed on.
The two indexes are different things and the files do not join on them.

```json
{ "source": "CMS 4.1.7 ...", "count": 249,
  "atoms": { "0": "AAND", "1": "AANDI", "2": "AANDN", "3": "ABRCC", ... },
  "groups": { "commit / rollback": ["CATB", "CATBE", ..., "CMIT", "ROLLBK"], ... } }
```

The groups are where the architecture shows through: a `commit / rollback` family, a
`translation & alias checking` family, and separate load and store families — the operations a
dynamic translator needs.

## `isa-opcodes.json`

One record per 9-bit opcode, and one sub-record per slot it has been seen in:

```json
"100": { "base": "040", "bin": "100000000", "form": "register", "cond_select": "none",
         "sets_condition": false, "long_immediate": false, "status": "used", "total": 1717,
         "slots": { "ALU0": { "count": 589, "hardware": true, "name": "add" },
                    "ALU1": { "count": 1128, "name": "add" } } }
```

`status` is `used` when the firmware emits the encoding anywhere and `unused-in-image` otherwise —
**262 of the 512 are never emitted**, so half the encoding space has no sample in the image.
The image is CMS 4.4.0#3, and every `count`, `total` and `status` here is that build's census:
another build moves them, and 379 of these pairs occur in a 4.5.2 image against 381 in this one.
`form`, `cond_select`, `sets_condition` and `long_immediate` are the encoding's shape; `count` is
how many sites in that image carry that pair, and `total` the same across slots. `hardware` is
present on the 32 pairs whose operation was run on a part, so a named pair without it is one whose
meaning comes from the image alone — 153 of them — and the two together are the 187 that carry a
name at all.

**One opcode can mean different operations in different slots**, which is why the table is keyed
on the pair [[`names.asm`](names.asm)]. 381 pairs occur; 185 carry a name, and the remaining 196 print their nine opcode bits
in a listing rather than a mnemonic, except where the disassembler builds one from the operation
word itself instead of from this file. A pair with no name carries no `name` key at all, which is
how the disassembler's own tables spell it. The count moves as pairs are named.

**And one pair can mean two operations**, split by a field of the operation word rather than by
the slot [[`field-split.asm`](field-split.asm)]. (`068`, `ALU1`) is `wrsr` over the 1,590 sites
whose `type` field is 2 and `divstep` over the 392 whose `type` is 0, with three more carrying a 4
there, a form never run on a part: the
`name` key carries the first and an `alt` entry beside it carries the second, with the field,
the value that selects it and the name. The `alt` entry selects on type 0 alone, so those three
sites print the pair's own name and a count of printed `wrsr` lines runs three above the type-2
figure. Those three figures are the 4.4.0#3 image's: the same pair has 1,983 sites in a 4.5.2
image, 1,588 of them at type 2, with 392 at type 0 and three at type 4 in both builds. Where a
name's evidence does not reach a site the
disassembler prints the nine opcode bits instead, and `--legend` says which encodings those
are.

### The evidence for each name

What each mnemonic rests on — a hardware sweep, a field inverted against its family, a duplicate in
one bundle that is pointless unless two operations differ — is published by the disassembler:

```sh
python3 tools/cms-dis --legend
```

That prints the evidence in words for each of the 139 mnemonics a listing can show, and for the
two spellings it prints in that column that name no operation.

## `isa-bundles.json`

What a bundle is, as data: ten layouts with each slot's byte offset and the commit bit, the six
slot sets an opcode can occupy, the 1,038 candidate sets that take a mnemonic to an operation word,
730 branch field sets, and the filler words a renderer leaves unprinted. The assembler reads this
in place of an image, which is how `cms-asm build` turns source into bytes with no firmware in
reach.

It is derived by driving the encoder and the renderer over the field space on a synthetic
four-word bundle, with no firmware image opened, against the 381 slot records of
[`isa-opcodes.json`](isa-opcodes.json).

[Back to the overview](../README.md)

## Annotated listings

- [`index-routine.asm`](index-routine.asm): Reads one byte from an IR node and indexes the name table's pointer array with it
- [`names.asm`](names.asm): Issues one opcode twice in a single group, as a load in one slot and an index computation in the other
- [`field-split.asm`](field-split.asm): Issues one opcode in one slot twice, as a divide step and as a special-register write

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
