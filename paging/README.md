# Paging

Code Morphing Software (CMS) emulates x86 paging over a four-way, 256-entry hardware translation lookaside buffer (TLB) that software fills. The native exception vector 9 is the refill vector; a miss traps into CMS, which walks the guest page tables itself and installs the entry. No guest-steered read or write of CMS-private memory comes out of this path, and the two places a guest value does reach one are bounded.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`; a memory access carries a selector naming its address space (`sel=16`, `sel5:157`). [The instruction set](../isa/README.md) defines the rest of the spellings they print: the integer registers `%rNN`, among them `%zero` and `%sink`, and the special registers written `srNN`.

## The refill vector

`0x126d60` on 4.5.2 patches vector 9 with one of four handlers, chosen by whether paging is on (CR0.PG) and whether the legacy-window remap is active — the same routine is `0x123890` in a CMS 4.4.0#3 image, with the same 49 bundles and the same 8 callers [[`vector-select-entry.asm`](vector-select-entry.asm)][[`vector-select-a.asm`](vector-select-a.asm)][[`vector-select-b.asm`](vector-select-b.asm)][[`vector-select-4403.asm`](vector-select-4403.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x126e88-0x126ed8
```

```asm
126e88  addil  %r38,%zero,0x04001e10  ; PG on  -> module-0 handler
126e90  addil  %r39,%zero,0x00120178  ; PG on, remap -> 0x120178
126ea0  sel.c2 %r40,%r38,%r39
126eb0  addil  %r38,%zero,0x0011fe10  ; PG off -> 0x11fe10
126ec0  addil  %r39,%zero,0x0011ff50  ; PG off, remap -> 0x11ff50
```

The dispatch arguments at its call sites are CR3 (`%r42`), CR4.PSE (`%r43 = CR4 & 0x10`) and a remap flag (`%r44`).

`0x04001e10` is a module-space address, and the handler it names is `0x1881b0` [[`accessed-dirty-stores.asm`](accessed-dirty-stores.asm)]. The patch shifts the chosen word right three before storing it [[`vector-select-b.asm`](vector-select-b.asm)], which leaves `0x8003c2` — bit 23 set, so module 0 slot 962 in the form a module-relative branch takes, and module 0 is `0x1863a0`. The `0xfc1863a0` the same routine adds to the module-space slot address `0x04000098` to reach `0x186438` carries `0x04001e10` to `0x1881b0` by itself, and `0x1881b0` sits `0x80` below `0x188230`, the first of that handler's write-backs.

## The walk

The handler for paging on with the remap active (`0x120178`) reads CR3, indexes the page directory with the linear address, loads the directory entry **guest-physical** (selector 16), and ANDs the permission bits against a mask cell before testing the page size [[`refill-walk.asm`](refill-walk.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x120178-0x120238
```

```asm
120178  ldi          %r53,[sel5:155]     ; CR3
120188  shri         %r51,%r50,22        ; linear address >> 22 -> directory index
1201a0  scaled_index %r52,%r51,%r53      ; directory-entry address
120208  ld           %r57,[%r52] sel=16  ; load the entry, guest-physical
120210  ldi          %r55,[sel5:151]     ; the page-size mask cell (0x81 with PSE, else 1)
120220  and          %r54,%r57,%r55           ; permission AND
120230  andil_2.c    %sink,%r54,0x00000080    ; the page-size test
```

`andil_2.c` is an and with a 32-bit immediate whose result is discarded to `%sink`, leaving only the condition a following branch reads. Both halves are measured on hardware: the value comes back as the operand and-ed with the immediate, and the condition comes back as that result's zero. So the test here asks whether bit 7 of the entry is clear.

## Installing an entry

Both the 4 KiB and 4 MiB paths reach one store, which writes the TLB entry through selector 14; the physical page is first checked against the top of RAM [[`install-entry.asm`](install-entry.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1203e8-0x120458
```

```asm
1203e8  ldi   %r50,[sel21:96]       ; the byte-per-page map base
120408  ldi   %r57,[sel21:97]       ; top of RAM
120410  sub   %sink,%r49,%r57       ; is the frame below the top of RAM?
120410  shri  %r51,%r49,12          ; the byte index, one byte per 4 KiB page
120418  or_f1 %r57,%zero,{lo8=0x20} ; the byte that stands if it is not
120418  br.nb 0x120438              ; no -> skip the map read
120430  ld.b  %r57,[%r57]  sel=4    ; the map byte
120450  sti   [sel14:24],%r49       ; install the TLB entry
```

Above the top of RAM the map is not read and the byte `0x20` stands in its place, bit 5 set --
the same default the [instruction set](../isa/README.md) chapter reads at the site that sets a
page's class, where one 32-bit word of the same table covers four pages.

## Large pages and INVLPG

The 4 MiB path masks the directory entry with `0xffc00fff`, which occurs nowhere else in the image, at `0x120270`. `INVLPG` arrives through the `0f 01` group handlers at `0x1084b0` and `0x108528`, one per decode row pair, whose branches at `0x1084d0` and `0x108548` are the image's only two references to a current-privilege-level check that masks `sr33` with `0xc0000000` [[`invlpg-cpl-check.asm`](invlpg-cpl-check.asm)][[`invlpg-flush-choice.asm`](invlpg-flush-choice.asm)][[`invlpg-group-rows.asm`](invlpg-group-rows.asm)]. The operation beside the branch raises rather than computing: base 0o04 traps when its two sources differ and its destination field is the x86 exception vector, measured on a part in this slot, so a non-zero level takes `#GP` -- which is what x86 specifies for `INVLPG` outside ring 0:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x103840-0x103858
```

```asm
103840  add    %r40,%r33,%r25        ; the linear address to invalidate
103840  rdsr   %r39,sr33             ; the context word
103848  andil  %r38,%r39,0xc0000000  ; sr33 & 0xc0000000 -> CPL
103850  000100000 %r13,%r38,%zero    ; traps unless CPL == 0; 13 is x86's #GP vector
103850  br     0x08efe0              ; taken whatever the operation beside it found
```

## Where a guest value steers an access

Two places in the refill path take a guest value into a CMS access, and both are bounded: the
byte-per-page map read is skipped unless the frame is below the top of RAM, and the page-present
bitmap write is guarded by an unsigned compare. The accessed/dirty bits are written back by a
read-modify-write at six sites, three in each of the two paging-on refill handlers.

That bitmap is eight words at `0x002376f4`, a bit to each 4 KiB page of the 1 MiB above a word CMS
keeps at `0x002375c0`: the walk subtracts that word from the directory-entry address, shifts the
difference right 17 for the word and forms the bit from the same difference shifted right 12
[[`refill-walk.asm`](refill-walk.asm)]. The sweep at `0x0a16f0` on 4.5.2 reads those eight words back and
takes each one's bits from bit 0 upward, a page to a bit and `0x20000` to a word, so bit n of word w
stands for the page at index 32w + n [[`present-bitmap-sweep.asm`](present-bitmap-sweep.asm)].
Nineteen sites in the image set a bit that way, and the sweep is `0x0a1630` on 4.4.0#3, where the
pair of cells is `0x0022f204` and `0x0022f338`, the same `0x134` apart
[[`present-bitmap-sweep-4403.asm`](present-bitmap-sweep-4403.asm)].

On 4.5.2 the compare is the `sub %sink,%r49,%r57` at `0x120410`,
the frame-against-top-of-RAM test the install path runs
[[`install-entry.asm`](install-entry.asm)], and the six stores are at `0x120260` [[`refill-walk.asm`](refill-walk.asm)],
`0x120310`, `0x1205b8`, `0x188230`, `0x188268` and `0x1882f0`
[[`accessed-dirty-stores.asm`](accessed-dirty-stores.asm)].

The same seven sites on 4.4.0#3 are `0x11cf70`, `0x11cdc0`, `0x11ce70`, `0x11d118`, `0x17fd30`, `0x17fd68` and `0x17fdf0`
[[`refill-sites-4403.asm`](refill-sites-4403.asm)][[`module-0-refill-4403.asm`](module-0-refill-4403.asm)], each at the same byte offset from
its handler's entry as its 4.5.2 counterpart, and the store words are byte-identical across the two
builds: `244635d3` twice and `044635d3`, `244631cb`, `044636cf` and `044637cf` once each in both.
Fifteen operations in each build's whole code segment name selector 24, and these six are the ones
whose stored word is what a selector-16 load at the same address register brought back. The bundle after the first store builds its base with an `addil`, `0x0018ac5c` on
4.4.0#3 against `0x00191f84` on 4.5.2, moving with the data region rather than with the code.

Selectors 16 and 24 are one load/store pair of space 0, the guest's memory. Bit 3 is the
direction, so 24 is 16 plus eight; bit 5 is clear in both, which takes the access around the x86
TLB to a physical address; and bit 4 is set in both, the ungated `#nb` form, where a trap discards
a `#b` store issued since the last commit [[the instruction set](../isa/README.md)]. The
present-bitmap read and write in the same handler are selectors 20 and 28, the same pairing one
space up. So an entry's accessed and dirty bits reach guest DRAM at the physical address the walk
read the entry from, and a trap taken after the store does not take them back.

A separate bulk flush writes 128 entries into the 256-entry array at a `0x4000` stride [[`bulk-flush.asm`](bulk-flush.asm)].

[Back to the overview](../README.md)

## Annotated listings

- [`vector-select-entry.asm`](vector-select-entry.asm): Rewrites two state cells, stores the remap flag, and branches to the paging-off block on a clear CR0.PG
- [`vector-select-a.asm`](vector-select-a.asm): Chooses between two refill handlers on the remap flag, once for paging on and once for paging off
- [`vector-select-b.asm`](vector-select-b.asm): Shifts the chosen handler right three, keeps the stored word's top byte and writes it back
- [`vector-select-4403.asm`](vector-select-4403.asm): Patches module 0's vector-9 slot with one of four refill handlers on CMS 4.4.0#3
- [`module-0-slots-4403.asm`](module-0-slots-4403.asm): Branches to a different handler from each of ten consecutive slots on CMS 4.4.0#3
- [`refill-walk.asm`](refill-walk.asm): Walks the guest page directory, writes a present bitmap only past a bound, and tests the page size
- [`install-entry.asm`](install-entry.asm): Reads a byte-per-page map only below the top of RAM, then stores the TLB entry
- [`refill-sites-4403.asm`](refill-sites-4403.asm): Walks the guest page directory, bounds the map read and stores accessed and dirty bits back on CMS 4.4.0#3
- [`invlpg-cpl-check.asm`](invlpg-cpl-check.asm): Builds the linear address INVLPG invalidates and tests the current privilege level for zero
- [`invlpg-flush-choice.asm`](invlpg-flush-choice.asm): Tests one bit of a control cell and either invalidates one entry or calls the array-wide flush
- [`invlpg-group-rows.asm`](invlpg-group-rows.asm): Tests three bits of the ModRM reg field and branches to the privilege check only where all three are set
- [`present-bitmap-sweep.asm`](present-bitmap-sweep.asm): Reads the page-present bitmap's eight words and tests each word's bits from bit 0 upward, a page to a bit
- [`present-bitmap-sweep-4403.asm`](present-bitmap-sweep-4403.asm): Reads the page-present bitmap's words back and tests each one's bits from bit 0 upward on CMS 4.4.0#3
- [`accessed-dirty-stores.asm`](accessed-dirty-stores.asm): Stores a walked page-table entry back through selector 24, the store side of the space its load read
- [`module-0-refill-4403.asm`](module-0-refill-4403.asm): Stores a walked page-table entry back through selector 24 in the handler at module 0 slot 960 on CMS 4.4.0#3
- [`bulk-flush.asm`](bulk-flush.asm): Writes a counter, a tag stepping by 0x4000 and a zero into three device cells

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
