# Native instruction set

Under its x86 interface a Transmeta CPU is a VLIW (very long instruction word) machine, and its native instruction set was never published. The Code Morphing Software (CMS), the firmware that translates x86 on the CPU, is itself native code in that instruction set. The project decoded that encoding to the bit: two independent encoders rebuild every one of the 237,991 operation words in a CMS 4.5.2 image exactly — 211,532 arithmetic, load/store and immediate words, and 26,459 branch words. What each operation *means* is less settled — of the 381 (opcode, slot) pairs that occur in the 4.4.0#3 reference image, 32 were run on hardware, 153 have a meaning taken from the image alone, and 196 have no meaning assigned.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

The opcode table is [`isa-opcodes.json`](../data/isa-opcodes.json), one record per 9-bit opcode and one per slot it occurs in; [`native-isa.json`](../data/native-isa.json) holds the 249 operation names CMS carries for its intermediate representation. [The instruction set as data](../data/README.md) states what each record holds.

## Molecules and atoms

CMS's own diagnostics call a bundle a "molecule" and an operation an "atom." A bundle is two or four little-endian 32-bit words — 64 or 128 bits — and its second word carries the header: bits 29–30 select the bundle type, bit 31 is the commit bit. All of a bundle's slots issue together, and an operand read takes the value the register held before the bundle [[`bundles.asm`](bundles.asm)].

| type | size | slots |
|---|---|---|
| 0 | 128-bit | load/store, both arithmetic units, and a branch — or a 32-bit immediate in the branch word where the commit bit is clear |
| 1 | 64-bit | load/store and the second arithmetic unit |
| 2 | 64-bit | both arithmetic units — or the first one and a 32-bit immediate |
| 3 | 64-bit | the first arithmetic unit and a branch |

Every slot is filled; about a third across the image are `nop`.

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

Two operations sharing one address are two slots of one bundle, issuing in the same cycle
[[`bundle-packing.asm`](bundle-packing.asm)].

## The operation word

Each atom is one 32-bit word:

```text
 31  29 28       20 19   14 13    8 7     2 1 0
+------+-----------+-------+-------+-------+---+
| type |  opcode   |  rd   |  ra   |  rb   | w |
+------+-----------+-------+-------+-------+---+
   3        9          6       6       6     2
```

The two low opcode bits select the operand form, and the width field `w` sets the access or result width; the immediate form replaces `rb` and `w` with an 8-bit immediate. In an arithmetic slot, the opcode mask `0x183` — bits 7 and 8 set over the immediate operand form — marks a long-immediate variant that consumes the bundle's spare word as a full 32-bit immediate. That long immediate always belongs to the first arithmetic unit. The slot that sits in a bundle's second word reads its top three bits as the bundle header.

Opcode meaning is per slot: `0x050` is a load in the load/store unit and a scaled-index address computation in an arithmetic unit.

## Registers

There are 64 integer registers. `%r63` reads as zero (`%zero`); `%r62` is a discard register (`%sink`), and writing a comparison to it makes that atom a condition producer; `%r47` is the stack pointer. The guest's eight x86 general registers live in `%r0` through `%r7`.

Special registers, written `srNN`, sit in four banks of 64, reached by eight move opcodes where one opcode bit selects read versus write and two select the bank. On a read the destination field takes the loaded value and the first source field carries the register number; on a write the register number stays in that field and the second source field carries the value, leaving the destination field unused. All four write forms occur in the second arithmetic slot and nowhere else, which is a property of writing a special register rather than of the family — the read forms appear in three slots [[`registers.asm`](registers.asm)].

Which register holds what, in both register files, is the [register-file](../hardware/README.md#the-register-file) table.

## Branches

Only branch-unit types 4 through 7 are branches; types 0, 1 and 3 carry a zero target at almost every site and are returns rather than empty slots — type 0 unconditional, types 1 and 3 conditional, and a type-0 word that also sets the link bit is a call through the link register — while type 2 does not occur in a branch slot. In a type-4 branch one condition bit chooses call versus jump — the reference image has 5,464 direct calls reaching 1,197 distinct targets. Types 6 and 7 are undocumented; type 7 alone carries 4,518 of the 12,285 branches in the three condition-testing types, 37% of them, and reuses type 5's condition encoding. The conditions that occur are equal and not-equal, unsigned and signed magnitude compares, sign, overflow, and parity [[`branches.asm`](branches.asm)].

## Memory selectors

A load or store carries a 6-bit selector that names the address space it touches [[`selectors.asm`](selectors.asm)]. CMS's 3.0.9 printer decodes the field, and these names are its:

| bits | field | values |
|---|---|---|
| 0–2 | space | six named, two reserved |
| 3 | direction | load, or store when set — so a store selector is its load selector plus eight |
| 4 | `#b` / `#nb` | the gated store buffer: a trap discards a `#b` store issued since the last commit, where a `#nb` store reaches memory |
| 5 | `#m` / `#nm` | through the x86 TLB, or not; spaces 0 and 1 only |

| space | name | reaches |
|---|---|---|
| 0 | `#x86` | guest memory: linear under `#m`, physical under `#nm` |
| 1 | `#86a` | guest memory: ROM and flash reads, and the interpreter's opcode fetch |
| 2 | `#io` | x86 I/O ports |
| 3 | — | reserved |
| 4 | `#p95` | CMS's private memory |
| 5 | `#ld` | on-die local data memory |
| 6 | `#psr` | device cells: the fault address, the top-of-memory value |
| 7 | — | reserved |

The addresses in this passage are a CMS 4.4.0#3 image's, where this chapter's listings are 4.5.2's: each was read in both builds, 4.5.2 holds unrelated operations at every one, and the 4.5.2 sites are unlocated.

### The gated store buffer

Bit 4 was measured on a TM5900 by planting a store in a bundle that does not commit, then a bundle whose operation traps. With bit 4 set the word never reached the cell and the same store without the trap did; with it clear the trapped store's word was there. That is the gated store buffer of Transmeta's [US6011908A](https://patents.google.com/patent/US6011908A), and bit 4 is what marks a store as entering it.

### Which guest space an access takes

Which of the two guest spaces an access takes is decided at run time: at `0x11a2a0` on 4.4.0#3 CMS reads one cell, tests its bit 0, and emits the same guest halfword store twice, once through space 1 and once through space 0 [[`guest-space.asm`](guest-space.asm)]. The cell is device cell 48, which thirteen sites read by index and none writes by index. Of the 104 device-space stores that compute their index, 96 resolve to other cells and the two forms address disjoint ranges — immediate indices 1 to 249 against resolved register-form indices 996 to 2228 — which leaves eight sites unresolved, so calling their value hardware-sourced is an inference rather than a measurement. The cell's low three bits are a code of up to eight values, one of which a second site tests for, and bit 0 is what picks the space.

### The page-class field

Transmeta's [US5832205A](https://patents.google.com/patent/US5832205A) describes a mechanism of this kind: an access presumes its page normal or abnormal, the hardware compares that presumption against a bit the software TLB fill put in the entry, and a mismatch raises an exception that re-translates one instruction at a time without reordering. Whether this field is that bit is unknown, and the patents argue against it twice over: they describe one bit where this field is three, and they set it to mean a memory page, where CMS clears it. The same paragraph allows another explanation, that such a bit distinguishes types of memory.

A page's class comes from one of two places, with the top of RAM between them. Below it the TLB installer loads a word from a table in CMS's memory, indexed by the address shifted right 14; at or above it that load is skipped and a constant the installer set before the branch stands, `0x20202020`, whose three-bit field holds 4 in each of its four bytes (`0x11c9b0`-`0x11c9f0`, from the CMS 4.4.0#3 image). One such word covers four 4 KiB pages at a byte each, which is why the index is the address shifted right 14 while a page is 4 KiB: four rounds take three bits of a byte, fold them into the attribute word with an `xor`, write the entry, then shift the word right 8 and step the address by 0x1000 [[`page-class.asm`](page-class.asm)]. So memory above the top of RAM takes its class with no lookup at all, and below it the table decides page by page.

The field's high bit is the one CMS itself writes. Three sites in CMS 4.4.0#3 — `0x090700`, `0x0ce890` and `0x0f4218` — index the same table by the address shifted right 12, load the byte with `ld.b`, test that bit [[`page-class-bit-test.asm`](page-class-bit-test.asm)], clear it with `andil 0xdf` — which takes a field of 4 through 7 down to 0 through 3 — write the byte back, and call a routine whose only callers they are, which walks 128 eight-byte entries from `0xc00` to `0xff8` and XORs each against a tag built from `sr55` shifted left 19 [[`page-class-write.asm`](page-class-write.asm)]. The byte index there and the installer's `scaled_index` on the address shifted right 14 agree on a byte per 4 KiB page.

### The map and the region table

The table itself has been read on a TM5900, fifty-five words of it. Its base is computed rather than stored: on 4.4.0#3, `0x00265dcc` at `0x121f70` reaches `0x11bd18` [[`page-class-cursor.asm`](page-class-cursor.asm)], and `(cursor + 63) & ~63` at `0x11c668` is what `0x11c688` writes to the cell the installer reads [[`page-class-base.asm`](page-class-base.asm)]. Across the 220 page bytes those words carry, the field takes all eight of its values — 0 on 98 bytes, 7 on 103, and the other six on nine bytes or fewer — and twenty distinct whole bytes occur, so a byte holds more than this field. Physical memory up to 132 MiB reads field 0 and 134 MiB through 992 MiB reads field 7.

What a value means is open, and CMS writes the field in both directions. An initializer at `0x123db0` fills the whole table from `0x38383838` [[`page-class-init.asm`](page-class-init.asm)], a second loop at `0x123ed0` fills the pages at `0x80`-`0xff` from `0x20202020` [[`page-class-refill.asm`](page-class-refill.asm)], and a per-page setter at `0x123d58` writes a byte its caller hands it [[`page-class-range.asm`](page-class-range.asm)], from a routine that indexes a sixteen-entry table of first-megabyte `(start, end)` pairs at `0x18255c` on 4.4.0#3, and at `0x189d54` on 4.5.2 with the same sixteen entries — the twelve 16 KiB legacy regions from `0xc0000`, the BIOS segment, two holes, and a 128 KiB window at `0x80000`, bounded by the string that follows them.

Both addresses are past their builds' `data_start`, so no instruction decodes there and the table reads as words. The tool rounds a range out to whole sixteen-byte rows, which is why the first row opens eight bytes before the base:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image --words 0x18255c-0x1825dc
```

```text
182550: 7a484d20 49435020 0000000a 000c0000
182560: 000c4000 000c4000 000c8000 000c8000
182570: 000cc000 000cc000 000d0000 000d0000
182580: 000d4000 000d4000 000d8000 000d8000
182590: 000dc000 000dc000 000e0000 000e0000
1825a0: 000e4000 000e4000 000e8000 000e8000
1825b0: 000ec000 000ec000 000f0000 000f0000
1825c0: 00100000 ffffffff ffffffff ffffffff
1825d0: ffffffff 00080000 000a0000 6e676962
```

Read as pairs from `0x18255c` on 4.4.0#3, those are twelve adjacent 16 KiB ranges covering `0xc0000` to `0xf0000`, then `0xf0000`-`0x100000`, two pairs of `0xffffffff`, and `0x80000`-`0xa0000`; the next word begins `bignum_one`. Sixteen pairs fill the 128 bytes exactly. `cms-dis cms-4.5.2.image --words 0x189d54-0x189dd4` prints the same sixteen pairs in the same order, bounded by the same string.

One operation in each build builds that base and no other does: `addil %r39,%zero,0x0018255c` at `0x0a7c80` on 4.4.0#3, and `addil %r39,%zero,0x00189d54` at `0x0aaf40` on 4.5.2. Around it the entry is addressed twice over, once by `scaled_index8` and once by a shift of three with four added, and the two agree on eight bytes to an entry and two words to each [[`region-table-index.asm`](region-table-index.asm)]. The 4.5.2 window at `0x0aaf30` matches the 4.4.0#3 one at `0x0a7c70` operand for operand [[`region-table-index-452.asm`](region-table-index-452.asm)]: sixteen of the twenty words are identical, the base constant is one of the four that differ, and a second is the branch at the window's end, whose target is `+0x78` from the window's start on both. So sixteen is what each build's own operations give rather than a count carried across from one of them.

### What a class value means

That table's lowest and highest addresses are the `0x123ed0` loop's range, and 96 of the 128 pages in it are named by an entry. The three `andil 0xdf` sites are the ones that clear the high bit alone [[`page-class-clear-sites.asm`](page-class-clear-sites.asm)]: a fourth on 4.4.0#3, at `0x0b2838`, masks the same bit out and `ori %r60,%r26,32` puts it straight back before the store, so that one leaves the byte with bit 5 set whatever it held [[`page-class-bit-set.asm`](page-class-bit-set.asm)]. So two explanations fit the field-7 run above 134 MiB: the initializer's fill, never revised, and a class CMS assigned. Touching 100 and then 250 MiB of guest memory moved no word between 134 and 320 MiB, which rules out a field the guest clears by touching the page. What the 132 MiB boundary is, and which value means abnormal, are both unknown. Guest linear memory has its segment base added in software; guest physical memory is identity-mapped below the top of memory the operating system is shown. Keeping a guest program out of CMS's own memory is a software convention: the translator hands guest operands only a fixed handful of selectors, and nothing in hardware enforces it.

## Coverage

The encoding is complete for every class of operation word the image holds. One encoder reproduces all 211,532 arithmetic, load/store and immediate words of the 4.5.2 image; a second, written against the branch word's own fields, reproduces all 26,459 branch words — 25,451 direct and 1,008 indirect [[`indirect-branch.asm`](indirect-branch.asm)].

Meaning lags encoding — 202,242 of the image's 211,532 non-branch operation instances carry a name, 95.6%, but only 32 of the 379 occurring (opcode, slot) pairs have been run on hardware. Those 379 are the pairs that occur in the 4.5.2 image, against 381 in 4.4.0#3.

The names come from CMS 4.4.0#3 rather than the 4.5.2 image, and one pair shows where the two diverge: `(0x11a, ALU0)` occurs once in the CMS 4.5.2 rebuild, at `0x15f530` [[`opcode-11a-alu0.asm`](opcode-11a-alu0.asm)], where [the table](../data/isa-opcodes.json) holds an ALU1 record alone — and the disassembler prints that record's name for it, because it falls back to a name per opcode when a slot has none. This encoding covers the TM5400, TM5800 and TM5900 generations.

## A few oddities

An x86 instruction's whole meaning is one 32-bit word in a table, which is what the [x86 decoder](../decoder/README.md) and the [new instruction](../bf/README.md) turn on. A misaligned load returns a zero-filled right shift of its aligned word. And one arithmetic opcode reads a different operand field in each slot: the ALU0 form zero-extends the byte in `rb` across its 528 sites, while the ALU1 form's `rb` is `%r0` at all 133 of its own and what it computes has not been run [[`operand-field.asm`](operand-field.asm)]. A word emitted from the wrong slot is a different operation rather than the same one misplaced.

[Back to the overview](../README.md)

## Annotated listings

- [`bundle-packing.asm`](bundle-packing.asm): Adds one to a word in CMS's own memory, in bundles of all four header types
- [`bundles.asm`](bundles.asm): Carries one bundle of each header type, including the two that spend a word on an immediate
- [`registers.asm`](registers.asm): Reads and writes a special register in each of the four banks
- [`branches.asm`](branches.asm): Carries a branch word of every type the branch unit uses, and a call beside a jump
- [`indirect-branch.asm`](indirect-branch.asm): Calls through a register and branches through a module table, beside a call to a fixed address
- [`operand-field.asm`](operand-field.asm): Issues one opcode in both arithmetic slots of a single group, each slot reading its operand from a different source field
- [`opcode-11a-alu0.asm`](opcode-11a-alu0.asm): Carries the image's one ALU0 operation of an opcode the table records in ALU1 alone, beside the store that reads its result
- [`selectors.asm`](selectors.asm): Loads and stores one address space per piece, each pair eight apart in its selector
- [`page-class-bit-test.asm`](page-class-bit-test.asm): Loads a page's class byte and tests bit 5 at the two sites that go on to clear it
- [`page-class-write.asm`](page-class-write.asm): Clears one bit of a page's class byte and walks 128 table entries against a tag from sr55
- [`page-class-clear-sites.asm`](page-class-clear-sites.asm): Clears bit 5 of a page's class byte at the two sites `page-class-write.asm` names as omitted
- [`page-class-bit-set.asm`](page-class-bit-set.asm): Forces a page's class byte to bit 5 set, where the three sites beside it clear that bit alone
- [`page-class.asm`](page-class.asm): Folds four pages' three-bit class into one attribute word and writes each entry
- [`guest-space.asm`](guest-space.asm): Reads one device cell, tests its low bit, and stores the same guest halfword through space 1 or space 0
- [`page-class-base.asm`](page-class-base.asm): Rounds the allocator's cursor up to a 64-byte boundary beside the store that sets the page-class map's base
- [`page-class-init.asm`](page-class-init.asm): Fills the page-class map from one constant that holds class 7 in each of its four bytes
- [`page-class-cursor.asm`](page-class-cursor.asm): Loads one constant and copies it into the register the page-class map's base is rounded from
- [`page-class-range.asm`](page-class-range.asm): Writes one class byte to every page of a range its caller supplies
- [`page-class-refill.asm`](page-class-refill.asm): Fills the page classes for pages 0x80 to 0xff from one constant that holds class 4 in each of its four bytes
- [`region-table-index.asm`](region-table-index.asm): Reads one (start, end) pair out of the sixteen-entry first-megabyte region table
- [`region-table-index-452.asm`](region-table-index-452.asm): Reads the same (start, end) pair out of 4.5.2's region table, from the operations 4.4.0#3 runs

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
