# Tools

Shared tools used across the research, most of them for the Code Morphing Software (CMS), the
firmware that implements x86 on a Transmeta CPU. Tools unique to one area live in that area's
`tools/`, and most of the scripts under [`poc/`](../poc/README.md) demonstrate a defect in the
[vulnerabilities catalog](../vulnerabilities/README.md); `promotion-cost` measures the translation
threshold's cost for the [performance](../performance/README.md) chapter instead, and no entry
carries `smm-exec`.

| tool | takes | gives | part |
|---|---|---|---|
| [`cms-dis`](#cms-dis) | a CMS image, an address range | the native operations there | no |
| [`cms-asm`](#cms-asm) | one operation as text, or as fields | its 32-bit word | no |
| [`bootchain`](#bootchain) | a 64 KiB boot-ROM window | each loader stage at its run address | no |
| [`rom-banks`](#rom-banks) | nothing | the ROM's banks, and the window `bootchain` takes | yes |
| [`cms-plant`](#cms-plant) | an image, a boot-ROM window | the plant that arms the `CPUID` primitive | no |
| [`band-write`](#band-write) | a plant manifest | those words stored into the exposed reservation | yes |
| [`unpack452`](#unpack452) | a vendor firmware-update file | the CMS image it carries | no |
| [`cms-map`](#cms-map) | a CMS image | the structures a primitive patches, and the words to install | no |
| [`cms-mem.c`](#cms-memc) | a CMS address, or a plant manifest | that memory, read a line or a range at a time, one word written, or a whole payload planted | yes |
| [`cms-mem.sh`](#cms-memsh) | an address, a word | the same memory over a connection, one word at a time | yes |
| [`cms-rw`](#cms-rw) | an operation, or a file of them | that operation driven on the part, with a verdict and an exit status | yes |
| [`install-insn`](#install-insn) | a planted payload's manifest | one x86 opcode redefined, live | yes |
| [`build-payload`](#build-payload) | payload bytes | the manifest `install-insn` plants, and back | no |
| [`promotion-bound`](#promotion-bound) | nothing, or a new value | the interpret-before-translate count | yes |
| [`cms-emu`](#cms-emu) | an image or a payload, an address | what the native operations there do | no |
| [`cms-patch`](#cms-patch) | a CMS image | the one-word store behind each demo, read out of that image | no |

## Getting a CMS image

Every offline tool here but three takes a CMS image, written `cms.image` in the commands below — [build your
own](../references/README.md#firmware-images). `bootchain` takes a boot-ROM window instead,
`unpack452` an update file and `build-payload` a flat binary or a manifest. CMS does not ship as a
loose file, and CMS 4.5.2 arrives packed inside a vendor firmware-update file and is unpacked twice
on the way to the form it runs from. [`unpack452`](#unpack452) does both unpackings for that
container and writes the image the other tools read; `cms-dis --build` names which build an image
is. A container that inflates straight to its image, as CMS 4.4.0#3's does, is one zlib inflate and
a zero pad — the recipe is in [references](../references/README.md#firmware-images), and
`unpack452` refuses such a container by name rather than emulating a stub that is not there.

Most commands here read an image, an update file or a window you supply, and each example that
pastes its output names the build that output came from. `cms-dis --legend`, `cms-emu coverage` and
`build-payload` read none of them, nor do `cms-dis --schema` and `cms-asm`'s `asm`, `fields`,
`build` and `names`.

## cms-dis

Disassembles a CMS image's native VLIW (very long instruction word) operations.

`cms-dis [IMAGE] [LO-HI] [--words LO-HI] [--build] [--legend] [--func ADDR] [--xrefs ADDR] [--find TOKEN]`

```sh
python3 tools/cms-dis cms.image 0x0f6500-0x0f6520
python3 tools/cms-dis cms.image --words 0x0f6500-0x0f6520   # the raw 32-bit words instead
python3 tools/cms-dis cms.image --build                     # which build is this?
python3 tools/cms-dis cms.image --func 0x0a6c70             # one entry's routine, by an address it owns
python3 tools/cms-dis cms.image --xrefs 0x0a6e48            # who branches or calls there
python3 tools/cms-dis cms.image --find rdsr1                # every site of a mnemonic, or of 0xNNN
python3 tools/cms-dis --legend                              # what each mnemonic rests on
```

| Flag | What it does |
|---|---|
| `--words LO-HI` | dump a range's raw 32-bit words in place of disassembling it |
| `--no-words` | leave the raw 32-bit word column out of a listing |
| `--build` | identify the image's build and exit |
| `--legend` | print what each mnemonic rests on, and exit |
| `--func ADDR` | the span of the body the partitioner gives `ADDR`'s owning entries, with the bundle count beside it; a bundle several entries share belongs to no single routine and is refused with its owners named |
| `--xrefs ADDR` | every bundle that branches or calls to `ADDR` |
| `--find TOKEN` | every site whose mnemonic is `TOKEN`, or whose opcode is `0xNNN` |
| `--limit N` | rows `--find` and `--xrefs` print before summarizing; the default is 40 |
| `--json` | one JSON object per operation in place of text |
| `--schema` | print the `--json` field list, and exit |
| `--code-start ADDR`, `--data-start ADDR` | override an image's segment bounds, which the two do together and neither does with `--base` |
| `--base ADDR` | a bare PAYLOAD rather than an image: the whole file is code from this address, so its length is the bound and no build is identified |

Operations printed at one address are slots of one bundle, 64 or 128 bits wide, and issue and
retire together.

**Read `--legend` first**, because the mnemonics differ in standing. Transmeta
published no native instruction set, so some names are settled against a measurement on a live part,
some are read off the x86 interpreter's decode table, and some are this project's label for a
slot whose meaning is bounded. The legend states which, in words, for every mnemonic the tool
prints.

A spelling like `110101000.w0` is the nine bits of the opcode, printed where the renderer has no
name to print at that site: the fields are read and the operation's identity is not settled.

## cms-asm

Assembles one CMS native VLIW operation — from text, or from its fields when text cannot express it.

`cms-asm [--image IMAGE] {asm,fields,gate,emit,build,names,compare,degenerate,templates}`

```sh
echo 'ALU1 ori %r34,%zero,5' | python3 tools/cms-asm
python3 tools/cms-asm fields --slot ALU1 --op 0x13b --rd 34 --ra 63 --imm 5
python3 tools/cms-asm --image cms.image gate          # round-trip every operation in the image
python3 tools/cms-asm --image cms.image degenerate    # every degenerate input must refuse
python3 tools/cms-asm --image cms.image templates     # the discovered template per slot
```

| Subcommand | What it does |
|---|---|
| `asm` | text in, words out; this is the bare invocation |
| `fields` | fields in, one word out, for what text cannot express |
| `build` | source in, bytes out, reading no image |
| `names` | what the shipped tables accept, reading no image |
| `emit` | a payload or an image range back out as source |
| `gate` | round-trip every operation in the image |
| `compare` | assemble every live rendering both ways and diff |
| `degenerate` | every degenerate input must refuse rather than trace |
| `templates` | the discovered template for each slot |

| Flag | Where | What it does |
|---|---|---|
| `--image IMAGE` | top level | the image whose bundles are the templates; `asm`, `fields` and `build` do not need it, and the image-wide subcommands refuse without it |
| `--slot {ALU0,ALU1,LSU,BRU}` | `asm`, `fields` | the slot, where the text does not settle it |
| `--template ADDR` | `asm`, `fields` | the bundle whose bytes the word is built into; the default is discovered |
| `--op-word` | `asm`, `fields` | print the operation word alone |
| `--bundle` | `asm` | also decode the composed bundle back and say what it is |
| `--type HDR` | `fields` | bits 29-31 explicitly; without it they come from the template |
| `--op`, `--rd`, `--ra`, `--rb`, `--imm`, `--imm32`, `--width`, `--cond`, `--target`, `--ind`, `--b0`, `--b24`, `--b7_22` | `fields` | one operand field each, as a value and not a packed word |
| `--base ADDR` | `emit` | the load address of a bare payload file |
| `--out PATH` | `emit`, `build` | write here instead of stdout |
| `--dialect {fields,listing}` | `emit` | `fields` writes every operand field explicitly; `listing` writes what [`cms-dis`](#cms-dis) prints plus a brace group for each field that text does not determine, which is what `build` reads back |
| `--expect FILE` | `build` | a file the bytes must equal, which exits non-zero if they do not |
| `--grep RX` | `names` | only tokens matching this expression |
| `--limit N` | `compare` | rows of disagreement to print |
| `--force {perturb,refuse,empty}` | `gate` | run a single failure case by itself, which is how each clause is shown to fire |
| `--force` | `degenerate` | remove the slot-prefix guard and confirm this clause names it |
| `--expect-slots N`, `--expect-bundles N` | `gate` | override the figures `GATE_EXPECT` holds for this build |

**Given an image, it learns the encoding from that image.** The templates are that
image's own bundles and the candidate set for each field is discovered by rendering them, so an
operation it emits that way is one the image demonstrates. The `asm` path refuses a form with no
live site, naming the shape it could not key; the `fields` path encodes what its field values say,
including an opcode with no site in that image, which is what makes it the form for what text
cannot express.

The first two commands above name no image: `asm` and `fields` read the same layouts,
candidate sets and filler words from [`isa-bundles.json`](../data/isa-bundles.json), derived over
the field space of [`isa-opcodes.json`](../data/isa-opcodes.json)'s 381 slot records. `gate`,
`templates`, `degenerate` and `compare` report on an image and refuse to run without one.

### The two checks on a new image

`gate` is the check worth running on a new image: it assembles every operation the disassembler
reads and compares the result to the original word. `degenerate` is the other direction — an input
that under-specifies an operation is refused rather than completed. An out-of-range field is refused
rather than truncated, which is why the `fields` form takes field values and not a packed word.

## bootchain

Disassembles the Transmeta boot loader's stages at the addresses they actually run at.

`bootchain IMAGE [--list] [--stage NAME] [--range LO-HI]`

```sh
python3 tools/bootchain loader.bin --list
python3 tools/bootchain loader.bin --stage trampoline
python3 tools/bootchain loader.bin --stage 4 --range 0x052910-0x052958
```

| Flag | What it does |
|---|---|
| `--list` | the stage table: where each stage decodes, where it is entered, and where it comes from in the window |
| `--stage NAME` | which stage to disassemble — `loader`, `trampoline`, `2`, `3` or `4`; the default is `loader` |
| `--range LO-HI` | a half-open range in the addresses the chosen stage runs at; the default is the whole stage |

`loader.bin` is the 64 KiB window the loader runs in place from: bytes `0x70000`-`0x80000` of a
512 KiB boot-ROM bank 0, which [`rom-banks --loader`](#rom-banks) carves.

**Each stage decodes at its own run address.** The loader copies four stages out of that one
window into low memory and the four copies do not share an offset — the trampoline moves by
`0x4d304`, stage 2 by `0x4d204`, stages 3 and 4 by `0x4cdb0`. The first two of those are not
multiples of 8, so a flat decode of the flash bytes at one code-start shifts bundle alignment for
the trampoline and stage 2, and prints every stage's operations at addresses nothing runs at.

**The carve is yours, so the tool checks it** against the copy table the window itself holds,
before anything is decoded. A window that does not hold it is refused by name:

```
bootchain: bent.bin holds 0x000518c4 at +0x39b4, where stage 3's copy destination is
0x000518d4; 16 of 17 anchor words match.
```

A stage's entry is the target of the single branch in the preceding stage that lands inside the
next stage's extent, and the trampoline's is the word the loader stages for its hand-off.

## unpack452

Rebuilds a CMS image from a vendor firmware-update file: it finds the compressed container inside,
inflates it, and reconstructs the image CMS runs from.

`unpack452 UPDATE OUT [--cell814 {0,1}] [--write-stub PATH]`

```sh
python3 tools/unpack452 update.bin cms.image
python3 tools/unpack452 update.bin cms.image --cell814 1   # the other silicon variant
python3 tools/unpack452 update.bin cms.image --write-stub cms-stub.image   # the unpacker itself
```

| Flag | What it does |
|---|---|
| `--cell814 {0,1}` | which silicon variant the in-image unpacker selects on cell `0x814`; the default is 0, the variant this release's image was rebuilt and checked against |
| `--write-stub PATH` | also write the inflated payload padded to its base `0x280000`, the file that holds the unpacker itself as native code |

The output is the image the other offline tools take: disassemble it with `cms-dis`, round-trip it
with `cms-asm`, and locate the primitive's cells with `cms-map`.

**Two unpackings.** The container holds a gzip-compressed payload, and that payload is still not
the runnable image: the image unpacks itself a second time, by its own code, into the layout it
executes from. The tool inflates the payload and then emulates that in-image unpacker, so what it
writes is the image as CMS would have it in memory.

### Reading the in-image unpacker

**The second unpacker is native code, and `--write-stub` writes it out.** It is in neither file you
hold: the update carries it compressed and `cms.image` is its output. The flag writes the inflated
payload padded to its base `0x280000`, so file offset equals native address and `cms-dis` and
`cms-asm` read it like any image — `cms-dis` identifies it as build `4.5.2-stub` and the code starts
at `0x280000`. The [emulator chapter](../emulator/README.md#example-rebuilding-an-image) annotates
the per-slot choice between a stream word and a nop and the four stores that write one bundle.

### Which blob is the image

An update file can carry more than one blob with the right magic, the right header and a valid
version string, and the first is not always the image, so the tool requires the gzip magic at the
computed offset and keeps the largest candidate that inflates.

`--cell814` selects which silicon variant the in-image unpacker builds for; the default is the one
this release's image was rebuilt and checked against.

## cms-map

Finds the structures in a CMS image that the `CPUID` read and write primitives patch, and derives
the words a patch would install out of code the image already holds.

`cms-map IMAGE [--patches] [--residue N] [--header]`

```sh
python3 tools/cms-map cms.image            # the located map, one field per line
python3 tools/cms-map cms.image --patches  # the cell, the word there, and the word a patch installs
python3 tools/cms-map cms.image --header   # the same cells as C #defines
```

| Flag | What it does |
|---|---|
| `--patches` | derive the word each patch would install, out of code the image already holds |
| `--residue N` | with `--patches`, which 4-byte offset of the line the store patch reaches; the default is 0 |
| `--header` | the located cells as C `#define`s in place of a table |
| `--code-start ADDR`, `--data-start ADDR` | override an image's segment bounds, which the two do together |

### How each field is found

The cells sit in the CPUID handler and they move between builds: the bracket is at `0x0a8448` on
4.5.2 [[`cpuid/patches.asm`](../cpuid/patches.asm)] and `0x0a6860` on 4.4.0#3
[[`msr/dispatch-leaves.asm`](../msr/dispatch-leaves.asm)]. Each field is found by structure, and the
last column states which structure found it:

```sh
$ python3 tools/cms-map 'cms-4.4.0#3.image'
```

```text
build 4.4.03
  bracket        0x0a6860                                     the imm32 0x80860007, paired with the range base 0x80860000 16 bytes away
  dead_lsu       0x0a688c 0x0a689c 0x0a68fc 0x0a691c 0x0a692c 5 nop.lsu words in 0x0a6860-0x0a6960
  other_bases    0x0a68f0 0x0a6920                            two molecules sharing the immediate 0x14b00000
  quarter_r0     0x0a68cc                                     load 1 of 4 at sel=4, into %r0
  quarter_r1     0x0a68ec                                     load 4 of 4 at sel=4, into %r1
  quarter_r2     0x0a68dc                                     load 3 of 4 at sel=4, into %r2
  quarter_r3     0x0a68d4                                     load 2 of 4 at sel=4, into %r3
  scratch_alu    0x0a68b8                                     both ALU slots nop, immediately before the address arithmetic
  vendor_base    0x0a6878                                     addil of 0x0018abc0, the nearest before the quarters
  vendor_leaf0   0x0a6870                                     the range base 0x80860000 of that pair
```

A field it cannot locate is an error naming the structure: an image cut short before the handler
answers `no molecule compares a register against a vendor-range leaf constant` and exits non-zero.

### The four planted words

**`--patches` derives the planted words, it does not carry them.** There are four. `cmsread` is the
range top's reject branch aimed at the range base's bundle, so the handler's leaf check falls
through and its four quarters load from wherever the index points, with nothing stored; the store
patch is the handler's own store operation moved onto a quarter load's cell; the read patch is a
quarter load with its selector field changed; the bracket is the range top widened, which is the one
value here not taken from the image.

The address register decides which 4-byte offset of the line
the write reaches, and the four registers are read off the handler's own displacement words rather
than named in the tool:

```sh
$ python3 tools/cms-map cms-4.5.2.image --patches
```

```text
build 4.5.2
  cmsread  cell 0x0a8450  0xae0150ac -> 0x8001508b  the range top's reject branch aimed at the range base's own molecule (0x0a8458, which both rejects share as 0x0a8560), an unconditional direct branch, its encoding taken from the 5544 word(s) this image renders as a plain jump
  write    cell 0x0a84a4  0x2500c4a3 -> 0x2447038b  the handler's own store operation, value %r3, address %r34 reaching A = 0 mod 16, selector 28
  read     cell 0x0a849c  0x2500048b -> 0x2500108b  the same load with its selector field moved to 16
  bracket  cell 0x0a8448  0x80860007 -> 0x9085ffff  the measured widened top; the only value here not derived from the image
  store patch by residue, each address register read off the image's own displacement words:
    A =  0 mod 16   0x2447038b   address register %r34
    A =  4 mod 16   0x244703a3   address register %r40
    A =  8 mod 16   0x2447039b   address register %r38
    A = 12 mod 16   0x2447039f   address register %r39
```

### When a build has no store to copy

The output names the words a build does not offer. The store patch needs a store operation to copy
out of the handler and 4.4.0#3 has none in the window before its bracket, so that build prints three
of the four
and `write NOT DERIVED: no store in the handler to take the store operation from`, then exits
non-zero. The cells and the words are static; arming takes a reboot and a part.

## rom-banks

Dumps the boot ROM's banks from a running part and carves out the 64 KiB window
[`bootchain`](#bootchain) decodes. The ROM is 2 MB as four 512 KiB banks with one decoded at a
time, and the north bridge's `ROMCTL` picks which, so walking the bank select reads all four
through the one window at `0xFFF80000`.

`rom-banks [--probe] [--loader FILE] [--out STEM]` — at least one is required; `--loader` and
`--out` combine, and `--probe` does not: it prints the ROMCTL line and returns before the bank
loop, so `--probe --out STEM` exits 0 having written no file

```sh
$ cc -O1 -o rom-banks rom-banks.c    # on the part
$ sudo ./rom-banks --probe           # which bank is selected
$ sudo ./rom-banks --loader loader.bin
$ sudo ./rom-banks --out rom         # rom.bank0.bin through rom.bank3.bin
```

```text
ROMCTL 0x06: bank select 3, serial bit 0, TOW 0
reading the window at 0xfff80000 as the part boots it -- bank 3, the control

BANK 3
  ROMCTL <- 0x06
  reading 0xfff80000..0xffffffff
  524288 bytes
  matches the pre-ROMCTL read of the same bank, so the path is good

BANK 0
  ROMCTL <- 0x00
  ...

ROMCTL <- 0x06, the reset default
ROMCTL 0x06
wrote loader.bin, 65536 bytes
  bytes 0x70000..0x7ffff of bank 0, which `bootchain` decodes at native base 0x3ff0000
```

| Flag | What it does |
|---|---|
| `--probe` | print `ROMCTL` and the selected bank, then stop |
| `--loader FILE` | write bank 0's 64 KiB loader window, which [`bootchain`](#bootchain) takes |
| `--out STEM` | write `STEM.bank0.bin` through `STEM.bank3.bin` |

It needs a part, root, `/dev/mem` and the north bridge's configuration path.

The window is read once before `ROMCTL` is touched, and that bank's dump through the bank select has
to reproduce it byte for byte before anything is written.

**One bank is mapped at a time, and the reset default goes back after the last of them.** Bank 3
holds the x86 BIOS and is what a part runs with; while another bank is mapped, a firmware callback
or a system-management interrupt fetching from that window reads whatever is there now. The bank
loop reads the booting bank first, as its control, and writes each later select in turn without
restoring between them — so the window is off bank 3 from the first select after the control until
the restore. Every step prints before it happens, so a part that stops names the bank that
stopped it, and the reset default goes back whatever else happens, with the readback printed. Bit 3
of `ROMCTL` is the top-of-window override, and a run that would touch the bank select refuses while
it is set; `--probe` reports and exits before that check.

### The secure bit in the OEM table

A secure bit in the OEM table gates the bank-select write. Where that bit is set the write is
refused and the readback still shows the old bank, which this reports before dumping nothing, rather
than writing a file full of the wrong bank.

## cms-plant

Composes the boot-time plant that arms the `CPUID` read/write primitive, for an image and a boot-ROM
window. Both commands print a manifest and write nothing.

`cms-plant {plan,blocks} --image FILE --loader FILE --hook ADDR [options]`

| Subcommand | What it does |
|---|---|
| `plan` | the words the plant must leave in stage 4's copy when its hand-off executes |
| `blocks` | the payload blocks that put them there, and the ladder that delivers control to them |

```sh
$ python3 tools/cms-plant plan   --image cms-4.5.2.image --loader loader.bin --hook 0x052950
$ python3 tools/cms-plant blocks --image cms-4.5.2.image --loader loader.bin --hook 0x052950
```

```text
# the cmsread patch for cms-4.5.2.image, hook 0x052950
...
# cell 0x0a8450 holds 0xae0150ac and takes 0x8001508b
# ADDRESS  WORD      what it is
0x052950  8000ae4d  stage 4's hand-off becomes a jump into block A
0x057268  002815d8  block A: the stub's own exit cell, as an immediate
0x05726c  d8393f00    %r36 = that cell
0x057270  00057240    block B's base, as an immediate
0x057274  d83eff00    %r59 = block B
0x057284  a4473b93    [%r36] = %r59: the stub will exit into block B
0x057240  000a8450  block B: the patch's cell, as an immediate
0x057244  d8393f00    %r36 = the cell
0x057248  8001508b    the patch's word, as an immediate
0x05724c  d83eff00    %r59 = the word
0x05725c  a4473b93    [%r36] = %r59: the patch is installed
0x057260  80024a66    and the boot resumes at CMS's cold entry
...
# 12 words. The span 0x057240-0x05726f is between stage 4's last `ret` and the loader's
# return trampolines at 0x057270 and up.
# 3 of these words sit AT OR ABOVE the trampolines, 0x057270-0x057284, which this plant
# overwrites and which are writable only at the hook. The ladder's block 1 is
# written there too and has run by then -- `blocks` names the overlap.
# The hook 0x052950 is in stage 4's own body and is stored last.
```

`--image`, `--loader` and `--hook` are required; every other value has a default that has booted a
part.

| Flag | What it does |
|---|---|
| `--image FILE` | a CMS image |
| `--loader FILE` | the 64 KiB boot-ROM window, which [`rom-banks --loader`](#rom-banks) writes |
| `--hook ADDR` | stage 4's final `ret`, the cell the plant redirects |
| `--patch {cmsread,write,read}` | which patch to install; the default is `cmsread`, the non-storing reader |
| `--stub-exit ADDR` | the exit cell in the unpacker stub, which block A redirects |
| `--resume ADDR` | CMS's cold entry, where block B hands back |
| `--cold-entry ADDR` | the trampoline's cold path, where ladder block 1 hands the boot back |
| `--band ADDR` | block 1's base, which the resume descriptor points at |
| `--spacing N` | how far apart the payload blocks sit; the default is `0x200` |
| `--store WORD` | the store operation to plant, checked against the renderings the image holds |
| `--patch-store WORD` | the store a ladder PATCH block uses, `st [%r40],%r55`, checked the same way |
| `--bracket-store WORD` | the store block C uses for a second patch, `st [%r27],%r36`; only a plant installing two patches reaches it |
| `--patch-sites A,B,C` | the three boot-chain sites blocks 1-3 patch, one per stage boundary, each checked against the loader window |

Two blocks and a redirected hand-off: stage 4's final `ret` becomes a jump into block A, which
points the unpacker stub's exit cell at block B; the stub runs, exits into block B, which stores
the patch word over the handler cell and branches to CMS's cold entry. Block B and the first two
words of block A sit in the span between stage 4's last `ret` and the loader's return trampolines,
`0x057240-0x05726f`; the other three words of block A land on `0x057270`, `0x057274` and `0x057284`,
inside the trampolines themselves, which the run says and which are writable only at the hook.

### How the manifest is composed

**Where each word comes from.** Each cell, its stock word and the word to install come from
[`cms-map --patches`](#cms-map) on your image. The four address-building operations are
[`cms-asm`](#cms-asm)'s, composed from templates that image already carries. The two branches are
composed by field. `plan`'s addresses are the hook you pass and fixed offsets from `0x057240`;
`blocks` is what derives its addresses from the window, through stage 4's copy extent.

**Two values are arguments and both are checked.** The hook is stage 4's final `ret`: this takes
the address and confirms the window holds a zero-word branch slot there; a refusal names every
candidate it could have taken instead, and a run that accepts the hook prints none of them.

The store word is the same shape — three words in a CMS 4.5.2 image render as
`st [%r36],%r59`, and two of them, `84473b93` and `a4473b93`, differ from each other only in bits
29-31, which are the bundle's commit field and type, so the right three bits are the ones that
position needs. The third, `24433b93`, is the commonest of the three and a different store: its
selector is 12 where those two carry 28, so a trap discards what they write since the last commit
and the word it writes reaches memory. A word that renders as something else is refused with the
alternatives named, each with its selector.

### The ladder: `cms-plant blocks`

`plan` says what has to be in stage 4's copy when its hand-off executes, and `blocks` gives the
code that puts those words there — a different set, because stage 3 copies stage 4 out of flash on every
boot, so a word written into that copy from the guest is erased before the hook could fire.

```text
# THE LADDER. Each block stores and hands control on; the resume descriptor at
# phys 0x3e900400 points at 0x057270, which `poc/resume-plant --plant 0x57270` writes.
# stage 4's copy is [0x0521c8,0x0572c0), so only the first block may sit inside it.
# 0x057270 0x057274 0x057284 fall inside block 1's own span, which a later block overwrites. Block 1 has
# run and been copied over by then, so the two uses of that span do not meet.
# BLOCK     BASE      what it does
block 1   0x057270  patches the trampoline at 0x050090 to enter the block at 0x057400, then hands the trampoline its own cold path 0x050040
block 2   0x057400  patches stage 2 at 0x050c08 to enter the block at 0x057600, then hands stage 2 its own entry 0x0506f0
block 3   0x057600  patches stage 3 at 0x0521b0 to enter the block at 0x057800, then hands stage 3 its own entry 0x051900
store 1   0x057800  stores 0x057268, 0x05726c
store 2   0x057a00  stores 0x057270, 0x057274
store 3   0x057c00  stores 0x057284, 0x057240
store 4   0x057e00  stores 0x057244, 0x057248
store 5   0x058000  stores 0x05724c, 0x05725c
store 6   0x058200  stores 0x057260, 0x052950; then stage 4 runs from 0x052240
#
# WHAT EACH BLOCK PATCHES. A block stores one 32-bit word at a bundle's own address,
# which is its BRU slot, so the bundle's other operations stay and only its transfer
# is spent. These are the transfers:
# block 1  0x050090 in stage trampoline  BRU 8000a0de   (kept: ALU1 70000003)
# block 2  0x050c08 in stage 2           BRU 8000a320
# block 3  0x0521b0 in stage 3           BRU 8000a448   (kept: ALU1 138a40ff  LSU 843a0601)
```

### Why each block re-enters the stage it patched

A warm reset with the descriptor pointing at `0x057270`
[[`poc/resume-plant/return-pad.asm`](../poc/resume-plant/return-pad.asm)] runs the first block, and
each of the three patch blocks rewrites the transfer at the END of one boot stage and then branches
back into that same stage — the boundaries the [boot chain](../boot/README.md) describes. Blocks 2
and 3 branch to the entry of the stage they patched; block 1 branches to `0x050040`, the cold path inside the
trampoline rather than the trampoline's entry, because the resume descriptor has already taken the
fork that entry leads to.

The stage runs its
own code from the top and reaches the rewritten transfer itself, which is what enters the next
block; branching straight to the next block instead skips the stage, and skipping the one that
copies stage 4 out of flash is a denied boot.

The last patch block's stage passes to the store
blocks, which write every word of `plan` — the hook among them, stored last — and then start
stage 4, so nothing has to survive the flash copy. A patch block stores one word, the transfer at one of
the `--patch-sites`.

Below the table it prints every block as `ADDRESS W0 W1`, to write at
`phys = 0x3e900000 + ADDRESS` under [`tom-shrink --expose 0x0080 --hold`](../poc/tom-shrink/README.md).

### What a block is made of

**Two block templates, both from payload sets that booted.** Seventeen bundles each: `addil` pairs
to build an address and a value, a store some bundles later, a sacrificial `addil %r39` at `+0x20`,
and a branch at `+0x80`. The offsets are not free — an `addil` and a store in adjacent bundles do
not see the written register.

A STORE block uses `%r36`/`%r59` with its stores at `+0x18` and
`+0x58`. A PATCH block uses `%r40`/`%r55` with its store at `+0x40`, which is the pair and the
offset that have booted a part in that position; a register clobbered here that the stage about to
run reads is a hang on the next boot.

**Block 1 sits inside stage 4's body**, since the copy has not been made when it runs, so every
bundle it covers must be pad — fillers or a zero-word `ret` — and a base over live operations is
refused with them named. The later blocks START at the first `--spacing` boundary above the copy,
read from `bootchain`'s copy table, and step by `--spacing` from there. The pad check reads stage
4's decode and nothing else, and on a Blue Coat SG210's bank-0 window that decode stops at
`0x057290` — so of block 1's seventeen bundles it examines ONE, the zero-word `ret` there. Nine of
the sixteen it passes over are inside stage 4's copy and four of those are branch targets stage 4
reaches.

### Where the block bases come from

Block 1's base is `--band`, the address the resume descriptor points at, and the copy bounds are
checked against it rather than deriving it; the later bases come out of those bounds and `--spacing`.
All of them land on the same ones that have booted a part. Blocks 2 and 3 take their hand-backs from
[`bootchain --list`](#bootchain) and block 1 takes `--cold-entry`, which that listing does not
carry. Each `--patch-sites` site is checked against your window — it
decodes, it carries a branch slot, and what it overwrites is printed. **A ladder written from this
tool's manifest has armed a part**: `--patch write` for CMS 4.5.2, delivered by
[`band-write`](#band-write) and [`resume-plant`](../poc/resume-plant/README.md), came up on the
first reset with the primitive live.

**It still does not write.** The warm reset is yours to issue, the whole plant is gone on the reboot
after it, and a block that lands wrong stops the part.

## band-write

Stores a plant manifest's words into CMS's reservation, once
[`tom-shrink --expose FIELD --hold`](../poc/tom-shrink/README.md) has turned that range into
ordinary guest DRAM. [`cms-plant blocks`](#cms-plant) composes the words and writes nothing; this is
the step between the two, and it runs on the part.

`band-write {plan,commit,read} MANIFEST|ADDR [--base ADDR] [--count N] [--mem DEV]`

```sh
$ sudo python tools/band-write plan   blocks.manifest     # parse and place it, write nothing
$ sudo python tools/band-write commit blocks.manifest      # store it, reading every word back
$ sudo python tools/band-write read   0x052950 --count 4
```

```text
blocks.manifest: 476 word(s) over 238 line(s), native 057270..058c84 -> physical 3e957270..3e958c84
  14 line(s) carry no address-and-word row and were passed over
```

| Subcommand | What it does |
|---|---|
| `plan` | parse the manifest and print where every word would land, writing nothing |
| `commit` | store it, reading every word back |
| `read ADDR` | dump words from a native address |

| Flag | What it does |
|---|---|
| `--base ADDR` | the loader's region base; the default `0x3e900000` is one appliance's shipped geometry |
| `--count N` | words for `read`; the default is 4 |
| `--mem DEV` | the physical-memory device |

**The manifest's addresses are native and memory is physical.** The loader's region begins at the
reservation boundary plus 1 MiB — `0x3e900000` at a Blue Coat SG210's shipped geometry — so the
physical address is that base plus the native one, which is the same arithmetic that puts the resume
descriptor's `0x400` at `0x3e900400`. A part with different installed DRAM has a different base:
read the boundary off `0x4a` with `tom-shrink` and pass `--base`.

**It says how many lines it passed over**, because `blocks`'s output carries a block summary table
as well as its words, and a pattern that silently matches less is how a plant goes in short. A data
row is an `0x`-prefixed address followed by bare 8-digit words and nothing else is read as one.

**Every write prints what it replaced and reads itself back**, and `plan` writes nothing at all, so
the destructive command is the one you have to type. The band reads all-ones while the reservation
is hidden, which is what a run with no `--hold` in front of it looks like, and that is refused
rather than written over.

It writes nothing outside the addresses the manifest names. The reset that runs the plant is yours
to issue, and the whole plant is gone on the reboot after it.

## cms-mem.c

Reads or writes one place in CMS-private memory, one `CPUID` per call. Every tool here that
reaches CMS-private memory THROUGH CPUID bottoms out on this instruction; [`rom-banks`](#rom-banks)
reaches the north bridge instead, and [`band-write`](#band-write) reaches the reservation CMS owns, as
physical memory, once [`tom-shrink`](../poc/tom-shrink/README.md) has exposed it — which is how it
stores the words arming this one.

`cms-mem <A> [--base B] [--floor F] [--stride N] [--count N] [--write WORD] [--via-ext]`

```sh
$ cc -O1 -o cms-mem cms-mem.c              # on the part; it runs as x86
$ ./cms-mem 0x08e000                       # four words of CMS memory
$ ./cms-mem 0x08e000 --count 64            # 64 lines from there, under the read patch
$ ./cms-mem 0x18e5d0 --write 0x001b2f00    # store one word, under the store patch
```

```text
A = 08e000 via leaf 9084fc19 (floor 00191e70, stride 16)
  [08e000] 00000000   [08e004] 14800003   [08e008] 13b97f0d   [08e00c] 83b00600
```

`cms-mem --plant FILE [--verify] [--tries N] [--nowalk] [--double]` is the second form, which writes
a whole list through the extended dispatcher.

| Flag | What it does |
|---|---|
| `--base B` | the handler's data-region base; the default is CMS 4.5.2's |
| `--floor F` | the map's floor; the default is `--base` less 112 |
| `--stride N` | the map's stride; the default is 16, and 4 once the map is widened |
| `--count N` | N consecutive 4-word lines from `A`; READ PATCH ONLY, and refused with `--write` above one line |
| `--write WORD` | store `WORD` at `A`; needs the store patch |
| `--via-ext` | reach `A` through the extended dispatcher rather than the vendor one, which names any 4-aligned address whatever the stride; needs `--write` |
| `--plant FILE` | write every record of a plant list through the extended dispatcher; `-` reads stdin |
| `--verify` | with `--plant`, rewrite each cell the word the manifest gives it and report what did not match |
| `--tries N` | how many times to re-aim before giving up on a record |
| `--nowalk` | skip the memory walk between a base move and its dependent call, which is the control for whether the walk is what makes it land |
| `--double` | write the extended base twice per record; measured not to be sufficient on its own, and kept as the control |

It needs an armed part, and exits 2 on a refusal.

### The leaf that carries the address

The address travels in the leaf. CMS's handler computes `floor + stride * (EAX - 0x80860000)`, so a
CMS address `A` becomes the leaf `0x80860000 + (A - floor) / stride`; on a stock handler the floor
is the handler's data-region base less 112 and the stride is 16, and `cms-map` prints that base as
`vendor_base` for any image.

Two further planted words set the floor to 0 and the stride to 4, after
which the leaf is `0x80860000 + (A >> 2)` and every 4-aligned address is reachable — the form the
[overview](../README.md#backdooring-a-readwrite-primitive)'s worked example uses, and
`--floor 0 --stride 4` here.

An address no leaf names is refused rather than rounded, because a
rounded address is a different cell and with the store patch in place a different cell is a word of CMS's
memory overwritten.

### What each patch makes a call do

Which patch is in place decides what a call does. Patched for reading, one word removes the
handler's range check, a call returns the four words of that line, and nothing is stored. Under the
store patch one quarter's load has become a store, so `EBX` goes to the address on the same `CPUID`
that reads it — every call writes, and `--write` is what says you mean it. Read a cell whose
contents you know before one you do not: `A = 0x08e000` is the first word of a CMS 4.5.2 image and
the four words above are what it holds.

### Planting a whole list

**`--plant FILE` writes a whole list, through a second dispatcher, because the vendor map cannot
name most of a payload.** The vendor path computes `floor + stride*index`, so at the shipped stride
of 16 it names addresses sixteen bytes apart and three quarters of a payload laid down four bytes
apart has no leaf at all.

The EXTENDED path computes `imm32 + 16*index` from a word of CMS's
code at `A = 0x0a8510` [[`cpuid/extended-path.asm`](../cpuid/extended-path.asm)], and joins the
same tail that carries the store patch — so pointing that `imm32` at a target and calling its
index 0 stores to the target exactly, whatever its alignment.

That cell is 0 mod 16, which is why the vendor route can aim it with the map left alone, and
widening the map is not the alternative it looks like: the stride word is 8 mod 16 and so out of the
vendor route's reach, and setting the stride before the floor puts the floor word and `0x0a8510`
both below the floor, where the configuration can neither be finished nor undone for that boot.

```sh
$ ./cms-mem --plant engine.manifest                  # write it
$ ./cms-mem --plant engine.manifest --verify         # check it is there, by rewriting it
```

```text
plant engine.manifest: 274 record(s), extended base 0a8510 via leaf 9085166a, walk 4MiB+libc, base written once per record
base restored to 00191e00, read back 00191e00
re-aims needed: 2 over 274 record(s), worst 1 on one record (cap 32)
274 of 274 record(s) stored, each certified against the word it displaced
```

A record is `ADDRESS WORD CLAIM` and a leading label column is skipped, so
[`build-payload`](#build-payload)'s manifest feeds in unchanged. **The claim is the
certification**, and every gate runs over the whole list before a single store is issued: an
address that is not 4-aligned, either dispatcher's base as a target, a duplicate address, and a
claim equal to the word being written are all refused up front. That last one matters because `EAX`
comes back equal to the `EBX` passed whenever the quarter does not load, so `claim == word` is a
comparison that cannot fail.

**A base move that DRAM accepts need not be the immediate the next `CPUID` executes**, and the one
it does execute is the previous record's. So every record checks its aim, and the check is
free: the probe stored is the previous record's word, which a stale aim writes into a cell that
already holds it — changing nothing — while a correct aim returns the claim and the real store
follows. `--tries` caps the re-aims and the run reports how many it needed. `--double` writes the
base twice, which by itself does not settle the aim.

### What a verify pass leaves behind

**`--verify` is the same pass with the claim set to the payload**, so each cell is rewritten its own
value and a cell that holds the payload does not move. It is not a read: a record that does NOT
match has had the expected word stored into whatever cell the base named, which repairs the cell
where the aim was right and is still a write either way.

The aim guard is what makes a match mean
something: the `+8` and `+12` quarters are free reads from the same `CPUID` and
this tool did not pass them, so a record whose neighbors are in the list and agree was read at the
address the base named -- unless those neighbors are part of a run of equal words, which is the
one shape a stale aim can imitate, and which `--plant` refuses up front for that reason.

The run
reports how many records carried a guard, and three of a contiguous payload's records cannot: the
last two have no `+8`/`+12` in the list and the third-last has no `+12`.

**While the base is aimed at a target, every extended-leaf `CPUID` on the machine stores into it**,
from any process. The move, the stores and the restore are therefore one process, nothing is
printed until the base is back, and `SIGINT`, `SIGTERM`, `SIGHUP` and `SIGQUIT` put it back before
the default action runs.

### Walking consecutive lines

**`--count N` walks N lines, and above one line it is refused with `--write`.** Patched for
reading, N calls read N lines, which is how a region nobody has looked at gets dumped; with the
store patch the same N calls would store `EBX` into every one of them, so that pair is refused.
`--count 1 --write` is the single store the two already mean together and is accepted. Each line is checked against
the map the way the first address is — a run steps by 16 where the stride can be 4, so a line with
no leaf stops the run instead of printing whatever a wrapped leaf returned.

### Getting the words in before CMS runs

Three tools write these words into CMS's resident image before CMS runs:
[`cms-plant`](#cms-plant) composes the plant from your image and boot-ROM window,
[`band-write`](#band-write) stores it into the reservation that
[`tom-shrink --expose FIELD --hold`](../poc/tom-shrink/README.md) exposes, and
[`resume-plant`](../poc/resume-plant/README.md) aims the warm reset at it. It lands in a stage's
copy in DRAM across that reset and is build-specific in the way the
[boot chain](../boot/README.md) describes, which is why `cms-plant` takes your window rather than
shipping a manifest.

## install-insn

Gives a live Transmeta CPU a new x86 instruction, at runtime, from user space. CMS decodes x86 through a
table of handler addresses in its private memory; pointing one entry at code you planted makes an
undefined opcode run that code for every process on the machine until the next reboot.

**It drives a part over a connection**, through [`cms-mem.sh`](#cms-memsh) and the driver
[`cms-rw`](#cms-rw) beneath it, so it runs where you are rather than on the part.

### Claims from the manifest, or from the part

**There are two routes to a planted payload and they differ in one thing.**
[`cms-mem.c --plant`](#cms-memc) runs on the part and takes its claims from the manifest. This one
runs over a connection and takes them from the part: it reads the region first, iterating until no
further cell becomes readable, and plants only what differs — so a manifest whose claim column has
gone stale cannot produce a write against a guess here, because that column is never consulted.
Use it when the region's state is not known, and `--plant` when it is.

**Reading the region is itself a write, so `plant` is not a read-only prelude.** There is no
non-storing read to use instead: under the write patch the `CPUID` quarter
that would load EBX stores it, so every call hands the cell a word and returns what was there
before — the read *is* a write, on the part and over a connection alike, and the only choice a tool
has is what to leave behind.

This one probes each cell with that cell's own word from the manifest:
on an intact region every probe writes a cell its existing value and nothing moves, and on an
unplanted region the probe plants what it was about to plant anyway. What it cannot do is leave
behind a word that is not in the manifest, so the region only ever moves toward the payload. Budget
for it as a plant.

`install-insn status --opcode OPCODE [options]` · `install-insn remove --opcode OPCODE --stock
WORD` · `install-insn plant|verify --payload FILE [options]` · `install-insn arm|install --opcode
OPCODE --payload FILE [options]`

```sh
python3 tools/install-insn status  --opcode 0f37
python3 tools/install-insn install --opcode 0f37 --payload engine.manifest   # plant, verify, then arm
python3 tools/install-insn remove  --opcode 0f37 --stock 0x00101228
```

| Subcommand | What it does |
|---|---|
| `status` | what the entry holds, probed with `--entry-pair`, whose default is the stock `#UD` word; overriding it chooses what the call leaves in the entry |
| `plant` | read the region against the manifest and store what differs |
| `verify` | the same pass with the claim set to the payload |
| `arm` | verify the payload, then point the entry at it |
| `remove` | put `--stock` back in the entry |
| `install` | `plant`, `verify`, then `arm` |

| Flag | What it does |
|---|---|
| `--opcode OPCODE` | hex opcode bytes, such as `0f37` |
| `--payload FILE` | a payload manifest, `STEP ADDRESS WORD PRE` per line |
| `--engine ADDR` | the word to put in the entry, the payload's base; the default is the manifest's lowest address |
| `--entry ADDR` | the decode-table entry address, overriding the computation from the opcode |
| `--entry-pair WORD` | the words at entry+8 and entry+12, the aim guard; the default is correct for the `0f` undefined-opcode run, and it is also what `status` probes the entry with, so overriding it chooses what that call leaves in the dispatch |
| `--stock WORD` | for `remove`, the word the entry held before arming |
| `--part NAME` | which DUT |
| `--track NAME` | lock holder |
| `--workdir DIR` | where generated operation files are written |

A caller branches on the exit status: 0 the postcondition holds, 1 the query came back false — a
`status` on a stock entry returns 1 — 3 the aim guard fired and the cell is unread, anything else a
transport or usage failure.

### Where the entry address comes from

The entry address is computed from the opcode: `0x18e4f4 + 4 * XX` for a two-byte `0f XX`, which
gives `0x18e5d0` for `0f 37` and `0x18e6d0` for `0f 77` — both planted and run on hardware. A
one-byte opcode needs an explicit `--entry`, because the base for that table rests on a single
observation and the tool refuses to compute from it.

### Why the payload goes in before the entry moves

**The order is the safety property.** An entry pointed at a payload is live for every process, so
`arm` verifies the payload first and refuses on a single bad word, and there is no `--force`. An
entry pointed at four zero words stops the core.

### What a verify pass repairs

**`verify` repairs what it reports.** The probe it sends each cell
is that cell's own word from the manifest, so a cell that merely held the wrong word holds
the right one once `verify` has looked at it. Two consequences, and the second is the one that
bites: `verify` is not a repeatable diagnostic, and running it by hand before `arm` repairs the word
that would have stopped the `arm`, which is why `arm` refuses on a bad word it is the first to see.

The entry does not move until the region has been read against the manifest. A cell the
primitive cannot *write*, as against one that merely held the wrong word, is not repaired by being
probed, so its mismatch should still be there on the pass that follows.

### One store per subcommand

**`status`, `arm` and `remove` each touch the ENTRY with one store, and the store they issue is
the one they mean.** Two stores would leave a word nobody chose sitting in the entry in between, and
that entry is the opcode's dispatch. `arm` runs a verify pass first, one store per manifest word, so
the call as a whole is 275 stores for the 274-word payload above and one of them is the entry's. A single store returns the word it displaced, so one call does both jobs: the
claim it was given becomes a report rather than a gate, and the only thing that can fail is the aim
guard, which says the word went to a line the tool cannot name.

**Asking what the entry holds costs a disarm, and that is the safe direction to fail.** `status`
probes with the word a stock entry holds, which points at the undefined-opcode (`#UD`) raiser, so a
cell that held a payload base holds the stock word after you ask; it reports that
rather than hiding it, and `arm` puts it back after verifying the payload. The alternative is a
`status` that arms the opcode as a side effect of being asked whether the opcode is armed, which
against a region still full of zeros is a core stop.

The payload is a manifest; the opcode is an argument.

## build-payload

Converts payload bytes to the manifest `install-insn` plants, and back. The manifest is the
interface — `LABEL ADDRESS WORD PRE-VALUE`, one 32-bit word per line — so a payload from any
generator installs the same way.

`build-payload from-binary BIN --base ADDR [--pre WORD]` · `build-payload to-binary MANIFEST` ·
`build-payload show MANIFEST` · `build-payload check MANIFEST BIN [--base ADDR]`

```sh
python3 tools/build-payload from-binary handler.bin --base 0x1b2f00 > engine.manifest
python3 tools/build-payload show engine.manifest
python3 tools/build-payload check engine.manifest handler.bin        # are these the same payload?
```

| Subcommand | What it does |
|---|---|
| `from-binary BIN` | flat binary to manifest, on stdout |
| `to-binary MANIFEST` | manifest to flat binary, on stdout |
| `check MANIFEST BIN` | are a manifest and a binary the same payload? |
| `show MANIFEST` | what a manifest contains |

| Flag | What it does |
|---|---|
| `--base ADDR` | address of the first word |
| `--pre WORD` | pre-value for every row; the default is 0, correct for an untouched region |

`check` compares a manifest against the binary it came from, because the two are copies of one
payload and they drift.

## promotion-bound

Reads or sets how many times CMS interprets a code site before translating it — one byte at
`A = 0x00191f58` on 4.5.2, holding 15. It hands each call to [`cms-mem.sh`](#cms-memsh) beside it,
so it runs where you are and reaches the part through that tool's transport, which defaults to the
part being the machine you are on. The `CPUID` read and write underneath are the ones
[`cms-mem.c`](#cms-memc) issues, so the primitive has to be armed before `get` returns anything.

`promotion-bound {get,set,reset} [VALUE] [--at ADDR] [--expect WORD]`

```sh
tools/promotion-bound get
tools/promotion-bound get --expect 0x3f      # on a part already raised to 0x3f
tools/promotion-bound set 0x3f
tools/promotion-bound reset
```

| Subcommand | What it does |
|---|---|
| `get` | what the byte holds now |
| `set VALUE` | raise or lower it |
| `reset` | back to the stock `0x0f` |

| Flag | What it does |
|---|---|
| `--at ADDR` | the bound byte; the default is CMS 4.5.2's |
| `--expect WORD` | for `get`, the word you believe the byte holds |
| `--part NAME`, `--track NAME` | passed through to [`cms-mem.sh`](#cms-memsh) |

**Every subcommand stores, `get` included**, because the primitive underneath has no read: a call
hands the cell a word and returns what the cell held before that word landed. A `get` of a byte
whose value is not known is therefore two calls — the first displaces the probe's word and reports
what was there, the second stores that word back — and for the length of one call the byte holds the
probe.

`--expect` is the word you believe is there, so on a raised part `get --expect 0x3f` is one
call that stores the value the cell already holds and moves nothing. `set` and `reset` are one call
each and probe with the value asked for, which makes the store that reads the byte the store that
sets it.

### Why a new instruction stops working

This is the byte that makes a loop over a freshly installed opcode work for about fifteen
executions and then raise `#UD`: a translation made before the decode table was patched does not
contain the new instruction. Raising it moves that boundary, and a value above 64 removes promotion
altogether, since the count is masked to six bits and compared against count + 1, at a cost the
[performance](../performance/README.md) chapter measures.

## cms-emu

Runs the CPU's native VLIW operations, from a CMS image or from a payload about to be planted, on
this machine with no part involved.

`cms-emu run IMAGE ADDR [flags]` · `cms-emu payload BIN --base ADDR [flags]` ·
`cms-emu coverage`

```sh
python3 tools/cms-emu run cms.image 0x0b24e0              # bundles from an address, with events
python3 tools/cms-emu run cms.image 0x0b24e0 --reg 40=0x200000  # preload a register first
python3 tools/cms-emu payload handler.bin --base 0x1b2f00  # a payload at the address it is planted at
python3 tools/cms-emu coverage                             # the opcodes it models, and what it does not
```

| Subcommand | What it does |
|---|---|
| `run IMAGE ADDR` | bundles from an address in a CMS image |
| `payload BIN` | dry-run a payload at the address it is planted at |
| `coverage` | the opcodes this dispatches, and what it does not model |

| Flag | Where | What it does |
|---|---|---|
| `--reg N=VALUE` | `run`, `payload` | preload a register before the first bundle; repeatable |
| `--base ADDR` | `payload` | the address the payload is planted at, which its branches use |
| `--entry ADDR` | `payload` | where to start; the default is `--base` |
| `--max-bundles N` | `run`, `payload` | stop after N bundles; the default is 100,000 |
| `--inf` | `run`, `payload` | no bundle limit, so a run ends where the payload does; a program that never exits runs until Ctrl-C, which still reports the trace |
| `--allow-unmodeled` | `run` | report the trace even though operations were skipped |

The memory path knows a selector from an address: a store through the port selector reports as a
port write, a load through the mapped-memory selector reports the physical address it resolves to,
and an operand that is a static slot rather than an address is never read as one. `coverage` prints
the opcodes it executes.

**A run that meets an operation outside that set names it by slot and opcode and exits non-zero**,
and an operation whose branch computes nothing gets a line of its own, since neither the skip count
nor the registers would show it:

```sh
$ python3 tools/cms-emu run cms-4.5.2.image 0x0a64c8
```

```text
registers (hex):
  %r41 = 00100000  %r59 = 10000000  %r60 = 10100000
unmodeled operations skipped: ALU1 0x0e0 x1
recognized and computing nothing: ALU1 0x060 x1
asserts executed: 0
cms-emu: the trace is incomplete -- ... --allow-unmodeled reports it anyway.
```

Decode bounds come from the image's own build rather than from a default, and an image whose build
this cannot place is refused instead of decoded under another build's bounds, which would read
plausible operations at the wrong addresses.

## cms-patch

Derives the store behind each demo from a CMS image, so that an ordinary program sees something
false. `opcode-swap` rewrites one word of the firmware's dispatch with a word the image already
holds elsewhere. `intel` writes two words over CPUID leaf 0's vendor entry, and those are the ASCII
this tool carries. `bf` writes the base of a handler you plant, which is no word of the image at
all.

`cms-patch IMAGE [--patch NAME] [--json]`

```sh
python3 tools/cms-patch cms-4.5.2.image           # every demo this image supports
python3 tools/cms-patch cms-4.5.2.image --patch intel   # one of them
python3 tools/cms-patch cms-4.5.2.image --json    # the same, machine-readable
```

```
opcode-swap -- 1 * 1 = 0, 2 * 2 = 0, 100 * 100 = 0
    write 0x18e7b0 <- 0x00108d72           (stock 0x00103c72, row 3's SUB r32,r/m32)
    checked: the two entries differ and both carry tag 2
intel -- vendor_id: GenuineIntel
    write 0x191dc8 <- 0x6c65746e           (stock 0x3638784d, the ASCII 'ntel')
    write 0x191dcc <- 0x49656e69           (stock 0x54656e69, the ASCII 'ineI')
    checked: the entry spells 'GenuineTMx86' and leaf 0 reports max leaf 3
bf -- an undefined opcode runs a program of your choosing
    ...
```

| Flag | What it does |
|---|---|
| `--patch NAME` | just this one demo's record; a refusal from another demo still prints and the exit status still covers every patch |
| `--json` | the same, machine-readable |

**Every address carries a content check it has to pass**, and that is the gate rather than the
build string. These addresses are a 4.5.2 image's and nothing about them transfers: on a 4.4.1
image `0x191dc0` holds twelve bytes of mostly zero with no vendor string in it, and the dispatch
entry that serves `IMUL` holds no handler word.

So each demo states a property the image's structure
must have — a vendor entry spelling `GenuineTMx86`, a two-byte entry reading the undefined-opcode
raiser while `0f 77` reads something else, a replacement sharing its target's tag — and an image
that fails the property is refused by name instead of yielding a plausible store into unrelated
data. Pointed at an image of another build this prints one refusal per patch, three of them, and exits non-zero.

### The tag bits of a dispatch word

**The tag check is load-bearing.** Bits 1:0 of a dispatch word decide how the ModRM byte is
consumed and bit 2 is a LOCK-legality flag, set on the opcode bytes a `LOCK` prefix may precede, so
a replacement that does not share its target's tag reads a different number of operand bytes or
changes whether `lock` faults on the patched opcode. The compared field is all three bits the [handler
table](../decoder/README.md#the-handler-table) packs below the address, and both halves of every
published swap carry 2 in all three. Bit 2 is set in 172 of the 2,048 entries and clear in both
halves of each published swap, so it separates nothing among the swaps this tool derives and is
still part of what the check reads.

It writes nothing and touches no hardware. Installing a store needs the `CPUID` write primitive,
which [`cms-mem.c`](#cms-memc) is.

## cms-rw

The driver [`cms-mem.sh`](#cms-memsh) hands each operation to. It issues nothing itself: every
operation becomes one [`cms-mem`](#cms-memc) call on the part, and this turns that call's readback
into the verdict and the exit status the shell tool's callers key on.

`cms-rw <part> {run vget|run vput|batch1|batch|doctor} [arguments]`

```sh
$ tools/cms-rw PART run vget 0x18e5d0 0x00101228 0x00101228 0x00101228 0x00101228
$ tools/cms-rw PART run vput 0x18e5d0 0x001b2f00 0x00101228 0x00101228 0x00101228
$ tools/cms-rw PART batch1 ops.txt
$ tools/cms-rw PART doctor
```

```text
vget 0018e5d0 = 00101228  TRIPLE OK, guard 00101228/00101228
```

| Subcommand | What it does |
|---|---|
| `run vget A probe expect at+8 at+12` | one read, with its content claim and its aim guard |
| `run vput A word current at+8 at+12` | one write, the same |
| `batch1 FILE` | every operation in one connection |
| `batch FILE` | one connection per operation, in file order |
| `doctor` | what this driver can see of the part |
| `up`, `down` | refused; arming is a boot-time plant |

| Variable | What it does |
|---|---|
| `CMSRW_RUN` | a command that runs a shell command on the part; the default is none at all, meaning the part is this machine |
| `CMSRW_MEM` | where `cms-mem` lives on the part; the default is `./cms-mem` |
| `CMSRW_SUDO` | what prefixes it; the default is `sudo`, and an empty value suits a root shell |
| `CMSRW_VFLOOR`, `CMSRW_VSTEP` | the map geometry, defaulting to the widened pair 0 and 4 |

An operations file is one `vget` or `vput` line per row, with the arguments above, and `#`
comments are ignored. `get` and `put` reach the same two operations and are what a generator writes:
[`install-insn`](#install-insn)'s files carry the short pair.

### Reaching the part

**The transport is one variable and the default is no transport at all.** `CMSRW_RUN` is a command
that runs a shell command on the part — unset when the part is the machine you are on, which is the
case once you have compiled `cms-mem` there, and `ssh root@HOST` or anything else when it is not.
`CMSRW_MEM` is where `cms-mem` lives on the part and `CMSRW_SUDO` prefixes it.

**Stdin is closed to the transport, and a batch is why.** An `ssh` with stdin open reads it, so the
first operation of a file would swallow the rest and a two-line run would report one operation — a
batch that silently does part of its work, which for a plant is the worst shape of wrong.

### The aim guard and the map geometry

**The aim guard decides before the content does.** A caller passes what the cell holds and what its
`+8` and `+12` neighbors hold; if the neighbors disagree the leaf named a different line, so what
came back says nothing about the cell asked for and the verdict is `NOT CERTIFIED` rather than a
content mismatch.

That is also what catches a map geometry that does not match the part, which is
why the geometry needs no separate probe — pass the shipped pair, `CMSRW_VFLOOR=0x191e70` and
`CMSRW_VSTEP=16`, against a part the boot plant armed, since that route does not widen the map and
the shell tool's defaults assume one that has been.

**A write whose claim was wrong has already happened**, because the primitive stores before it
checks, so the refusal names what the cell held and says the new word is now in it — which is what
putting it back needs.

**`up` and `down` are refused.** Arming is a plant that runs before CMS does; no program talking to
a booted part can install it.

## cms-mem.sh

Reads and writes CMS-private memory, one word at a time and verified, from a machine that drives a
part over a connection.

`cms-mem.sh {read,write,batch,batch-each,check,up,down} [arguments] [--part NAME] [--track NAME]`

```sh
tools/cms-mem.sh check                                   # is the part ready?
tools/cms-mem.sh up                                      # refused: arming is a boot-time plant
tools/cms-mem.sh read  0x18e5d0 0x001b2f00 0x00101228 0x00101228
tools/cms-mem.sh write 0x18e5d0 0x001b2f00 0x00101228 0x00101228 0x00101228
```

| Subcommand | What it does |
|---|---|
| `read A expect at+8 at+12` | one word, with its content claim and its aim guard |
| `write A word current at+8 at+12` | one word, with the claim the primitive stores before checking |
| `batch FILE` | many operations in one process, with one summary line |
| `batch-each FILE` | one connection per operation, in file order; slower, and the route that names the operation a hang stopped on |
| `check` | is the part ready? forwards to [`cms-rw doctor`](#cms-rw) |
| `up`, `down` | refused; arming is a boot-time plant |

| Flag | What it does |
|---|---|
| `--part NAME` | which DUT |
| `--track NAME` | lock holder |

| Variable | What it does |
|---|---|
| `CMSMEM_PART` | the default part name, which `--part` overrides |
| `CMSMEM_TRACK` | the default lock holder, which `--track` overrides |
| `CMSMEM_DRIVER` | path to the driver; the default is a program named `cms-rw` beside this tool |

A caller branches on the exit status of a single operation: 0 the cell holds what you said, 1 it
holds something else with the address certified, 4 no verdict at all. `read` adds 3 for an aim
guard that fired with the cell unread; `write` has no such case, so a mis-aimed write exits 4 and a
caller cannot tell it from no verdict — on the verb where the word has already been stored. A batch
returns 0 or 1 for the whole file and prints `batch: N ops, M failed`, so a guard failure inside one
is a row of the output rather than a status of its own.

### What a read and a write each take

A read takes what you expect the cell to hold, because the primitive's read is a store of that
word. A cell that already holds the expected word is written its own value and nothing moves, so
verifying an intact payload is non-destructive. **A cell that disagrees keeps the probe** — one
store, one readback, and nothing on this route puts the old word back; probing 280 cells of a zero
region left the expected words in 278 of them. Reading an unknown region with a manifest as the
expectation is therefore a plant. Putting a word back is a second call of your own, carrying what
the first returned, and that call's readback is what says the first one landed —
[`promotion-bound`](#promotion-bound)'s `get` is two calls for exactly this reason, and one when
`--expect` already names the word the cell holds.

A write takes the
cell's current word, because the primitive stores *before* it checks that claim.

Reads and writes
also take the words at `+8` and `+12`, which are free reads from the same CPUID and serve as the
aim guard; a mismatch there means the cell was not read at all, which is a different situation
from the cell holding something unexpected, and the exit status distinguishes them.

### The driver beneath it

**The driver is [`cms-rw`](#cms-rw) beside this tool, and what you supply is the transport.** Every
subcommand here hands its operation to that driver, which turns it into one `cms-mem` call on the
part and the claims into an exit status; the one thing it cannot know is how to reach your part, so
`CMSRW_RUN` is a command that runs a shell command there and the default is that the part is the
machine you are on.

`up` and `down` are refused rather than stubbed: the words that arm the
primitive are planted before CMS runs — [`cms-plant`](#cms-plant) composes that plant — and the
vendor map those subcommands would apply is not needed on this route at all.

One hazard carries
across any driver behind them: do not read CMS memory on a path that returns a constant zero for
every `+4` word while the store patch is live, because that read writes a zero into the residue-0
cell of each line it touches.

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
