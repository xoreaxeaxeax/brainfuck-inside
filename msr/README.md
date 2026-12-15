# Model-specific registers

`RDMSR` and `WRMSR` on a Transmeta CPU are Code Morphing Software (CMS), the firmware that implements x86. There is no model-specific-register hardware behind them. A read handler and a write handler each decode ECX as the register number and dispatch; a third handler serves the extended `CPUID` leaves. The Transmeta-specific `8086_8xxx` band has 26 implemented register numbers, of which the public MSR manual describes 12 individually and leaves the rest undocumented; it describes five `CPUID`-space registers besides, and four further LongRun readouts that are dispatched nowhere in this image. Six of those 12 sit in the LongRun thermal band with no handler in the 4.4.0#3 image, and their values were read at CMS 4.2.6. Five implemented registers are documented nowhere and are touched by no vendor tool.

Listings here are from a CMS 4.4.0#3 image, where the other chapters use 4.5.2 — the unclamped table has no counterpart yet located in 4.5.2, whose code holds no value in the `0x7f79xxxx` range that table's index arithmetic uses. One dispatch node is read from 4.5.2 instead. [Build either image](../references/README.md#firmware-images) and supply it in place of the image a listing's commands name. `ALU0`, `ALU1` and `LSU` in a listing name the unit that issues the operation; the [instruction set](../isa/README.md) chapter defines them, the integer registers `%rNN` and `%zero`, and the special registers written `srNN`.

## The dispatch

The write handler begins at `0x0a6c68` and the read handler at `0x0a7590`; each takes the register number from ECX and walks a comparison tree to the handler for that number [[`dispatch-read.asm`](dispatch-read.asm)][[`dispatch-write.asm`](dispatch-write.asm)][[`dispatch-node.asm`](dispatch-node.asm)]. A separate dispatcher at `0x0a6798` serves the extended `CPUID` leaves, selected by EAX [[`dispatch-leaves.asm`](dispatch-leaves.asm)]. The write handler is entered from `0x0a7570` [[`write-entry-flag.asm`](write-entry-flag.asm)], the read handler from `0x1612b0` and `0x0a7c00`, and the extended-`CPUID` dispatcher from `0x100158` and `0x160f70` [[`handler-entries.asm`](handler-entries.asm)]. Thirty-five distinct `8086_xxxx` numbers are reached on a concrete decided path across the two register handlers.

## The register map

| register | name | bit fields | read | write |
|---|---|---|---|---|
| `8086_0000` | CPUID_TFMS | 0–3 stepping, 4–7 model, 8–11 family, 12–15 type | — | `0x0a72d0` [[`vendor-cell-writes.asm`](vendor-cell-writes.asm)] |
| `8086_0001` | CPUID_VND1 | 0–31 → `CPUID` EBX (vendor bytes) | — | `0x0a6e30` [[`vendor-cell-writes.asm`](vendor-cell-writes.asm)] |
| `8086_0002` | CPUID_VND2 | 0–31 → `CPUID` EDX | — | `0x0a7280` |
| `8086_0003` | CPUID_VND3 | 0–31 → `CPUID` ECX | — | `0x0a7298` |
| `8086_0004` | CPUID_MASK | 0–31 feature-flag mask over `CPUID.1` EDX | — | `0x0a7138` [[`feature-mask-write.asm`](feature-mask-write.asm)] |
| `8086_0007` | CPUID block* | unknown | — | — |
| `8086_8000` | update interface* | unknown | `0x0a7a70` | `0x0a69f0` [[`update-cell-select.asm`](update-cell-select.asm)] |
| `8086_8001` | update interface* | unknown | `0x0a79d8` [[`update-cell-select.asm`](update-cell-select.asm)] | `0x0a6920` |
| `8086_8002` | update interface* | unknown | — | `0x0a6920` |
| `8086_8003` | update interface* | unknown | `0x0a7b50` | `0x0a6920` |
| `8086_8004` | update interface* | unknown | — | `0x0a6920` |
| `8086_8005` | update interface* | unknown | `0x0a7698` [[`update-cell-select.asm`](update-cell-select.asm)] | `0x0a6920` |
| `8086_8010` | LONGRUN | 0–6 lower bound %, 32–38 upper bound % | `0x0a79a0` [[`longrun-read-gate.asm`](longrun-read-gate.asm)] | `0x12aaa0` [[`longrun-level-counts.asm`](longrun-level-counts.asm)] |
| `8086_8011` | LONGRUN_FLAGS | 0 mode (economy / performance) | `0x0a7950` | `0x12a928` [[`mode-bit-write.asm`](mode-bit-write.asm)] |
| `8086_8012` | LongRun block* | unknown | `0x0a7b10` | `0x12aa60` [[`mode-cell-port.asm`](mode-cell-port.asm)] |
| `8086_8018` | LRTI_READOUT | 0–31 selected level (a write selects), 32–63 maximum level | `0x0a78e0` [[`thermal-level.asm`](thermal-level.asm)] | `0x0a7400` |
| `8086_801D` | LRTI_GATE | 0–31 gate delay, fs (read-only) | `0x12afc0` [[`record-arithmetic.asm`](record-arithmetic.asm)] | — |
| `8086_8020` | — | unknown | — | `0x0a6fd0` |
| `8086_8021` | — | unknown | — | `0x0a7348` [[`block-cell-gate.asm`](block-cell-gate.asm)] |
| `8086_8022` | — | unknown | — | `0x0a7368` |
| `8086_8023` | — | unknown | — | `0x0a72e8` |
| `8086_8024` | — | unknown | — | `0x0a7530` |
| `8086_8030` | LRTI_SDR_MISC | 0–31 SDR timing word (read-only) | `0x12afc0` | — |
| `8086_8031` | LRTI_SDR_TIF | 32–63 SDR_TIF1, 0–31 SDR_TIF0 (read-only) | — | — |
| `8086_8032` | LRTI_SDR_MRS | 0–31 SDR MRS word (read-only) | — | — |
| `8086_8033` | LRTI_SDR_LBT | 0–31 SDR LBT word (read-only) | — | — |
| `8086_8034` | LRTI_DDR_MISC_TIF | 0–31 DDR timing word (read-only) | — | — |
| `8086_8035` | LRTI_DDR_MRS0 | 0–31 DDR MRS0 word (read-only) | — | — |
| `8086_8036` | LRTI_DDR_MRS1_MRS2 | 0–31 DDR MRS1/MRS2 words (read-only) | — | — |
| `8086_8037` | LRTI_PFTIMING | 0–31 prefetch timing word (read-only) | `0x12afc0` | — |
| `8086_8040` | PTT command* | EDX 28–31 command, EDX 0–27 payload | `0x0fda20` [[`ptt-read-leaves.asm`](ptt-read-leaves.asm)] | `0x0a6bf0` [[`ptt-command-write.asm`](ptt-command-write.asm)] |
| `8086_8042` | PTT data* | EDX carries a sub-command field* | `0x0a7be8` | `0x0a7548` [[`write-entry-flag.asm`](write-entry-flag.asm)] |

A name or field without a mark is from Transmeta's MSR or `CPUID` manual; `*` marks one recovered from CMS code or deduced from how CMS uses it; `unknown` means no field was recovered; `—` in a handler column means the register is served on the common path with no dedicated leaf.
Reads of `8086_8040` are served at the one handler address in this table that no listing opens:
`ptt-read-leaves.asm` prints the call that reaches it, so the table names that address rather than
showing the operations at it.

The `8086_8000`–`8086_8005` block and the two persistent-translation ports are identified from the vendor's drivers; several of the write handlers (`0x0a6920` among them) are shared across registers — that one is entered from five sites, forwards the number the dispatch left in the general register `%r2` into the signature check `dsa_verify_region` as a third argument, and stores one word through the caller's pointer carrying that number above the check's answer in bit 0 [[`shared-write.asm`](shared-write.asm)].

The container a caller hands to that block is what [`poc/arena-overflow`](../poc/arena-overflow/README.md) and [`poc/status-oracle`](../poc/status-oracle/README.md) build, each printing the `WRMSR` and `RDMSR` a reader with ring 0 would issue and issuing neither. The `fs` unit on `8086_801D` is femtoseconds.

## The vendor-string cells

`8086_0001`, `8086_0002` and `8086_0003` do not merely feed `CPUID` leaf 0 — they are its cells. On
an unarmed TM5700 at CMS 4.5.2, with no plant and nothing written:

```text
80860001 = 00000000756e6547      `Genu`  = leaf 0 EBX
80860002 = 0000000054656e69      `ineT`  = leaf 0 EDX
80860003 = 000000003638784d      `Mx86`  = leaf 0 ECX

cpuid 0:  eax=00000001 ebx=756e6547 ecx=3638784d edx=54656e69
```

Cell for cell, and in the order the vendor string is assembled rather than in register order. The
same holds one leaf up: `CPUID 8086_0001`'s four words are four consecutive CMS cells read in
register order, and one of them is the word four `WRMSR`/`RDMSR` paths consult before dispatching.
A vendor `CPUID` leaf and the MSR dispatch read the same memory.

The LongRun band is specified at its edge as well as in its middle: the manual states that reading a
reserved index in `8086_8030`–`8086_803F` raises `#GP(0)`. A read-only sweep at CMS 4.2.6
(TM5800) returned `0x0000000021090084` at `8030`, `0x2204111922051119` at `8031`,
`0x0000003200000032` at `8032`, `0x0000003300000033` at `8033`, zero at `8034` through `8037`, and
`#GP` at `8038`.

`8086_8010`'s two bounds are tested before its write handler is reached, and they are tested by
comparison and not by mask. The write dispatch materializes 100, puts it against each of the guest's
two words and the two words against each other, writes destination field 13 — x86's `#GP` vector —
on all three, and branches to `0x12aaa0` [[`longrun-window-bounds.asm`](longrun-window-bounds.asm)].
The third comparison is what tells the two halves apart: the word the guest wrote as EDX may not fall
below the one it wrote as EAX, so the low half carries the lower bound and the high half the upper.
The field extents `0`–`6` and `32`–`38` are the manual's own, and nothing on the write path forms
them: neither this gate, nor the handler it branches to, nor the routine that handler calls holds a
seven-bit mask or an extract. What the code holds the guest to is a value of at most 100 in each
half, and the handler then steps one array of 224-byte records twice, once against each word, and
stores a count for each walk rather than either word
[[`longrun-level-counts.asm`](longrun-level-counts.asm)].

## What `8086_8020` takes

`8086_8020`'s `EDX` is a **guest linear address**: the handler
moves it with no segment base added and loads through it on selector 48, one of the four x86-linear
spaces. What it reads there is a descriptor, and five of its words decide the call [[`descriptor-walk.asm`](descriptor-walk.asm)]:

| offset | what the handler does with it |
|---|---|
| `+0` | must be zero, or an early return |
| `+4` | must equal 1, likewise |
| `+28` | lands verbatim in the record the call appends |
| `+44` | zero takes the branch past the first block |
| `+48` | lands in the record as itself plus the descriptor's address plus 8 |

The record is 76 bytes at `base + 8 + 76k`, and 64 of them fill the array's `0x1308` extent exactly [[`record-fill.asm`](record-fill.asm)].
Its neighbor shows the difference a bound makes: the routine `8086_8021` calls scales its guest
operand, compares it against 63, branches away above that and spills to the stack
[[`bounded-index.asm`](bounded-index.asm)], where `8086_8020`'s callee dereferences the operand it
was handed.

## Documented and Undocumented MSRs

The 12 individually documented registers of that band fall in named blocks: the LongRun block that controls the clock and voltage, and two blocks for the LongRun thermal interface (the `LRTI_` registers); the `CPUID` block that holds the feature and vendor words an operating system reads sits outside the vendor range. Transmeta's manual reserves the whole `8086_8000`–`8086_FFFF` range as vendor-specific and describes only the LongRun blocks inside it.

The implemented registers the manual does not describe individually all sit in the vendor range with no documented block. The block `8086_8000`–`8086_8005` is the signed-[update](../update/README.md) interface, the one the vendor's flashing driver drives, undocumented by design. `8086_8040` and `8086_8042` are the command and data ports of [persistent translation](../ptt/README.md) (PTT), and `8086_8012` sits inside the documented LongRun block with no document describing it. That leaves `8086_8020` through `8086_8024`: five registers read and written by the handlers, documented in no manual, and driven by no vendor tool. Their purpose is unresolved.

## An unclamped register table

One branch of the read path indexes a table by the register number with no bound and then takes a return address from it [[`record-arithmetic.asm`](record-arithmetic.asm)]:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x12aff8-0x12b028
```

```asm
12aff8  ALU0  addil        %r37,%r41,0x7f797fe7   ; the register number, rebased
12b000  ALU0  addil        %r34,%zero,0x00187650  ; the table base
12b008  ALU1  scaled_index %r34,%r37,%r34         ; base + 4 * rebased number
12b018  LSU   ld           %r45,[%r34]            ; the word stored there
12b020  ALU1  wrsr         sr58,%r45              ; into the link register
```

The register number in `%r41` is rebased and scaled into an index with nothing clamping it, so a number past the end of the table computes an address far outside it. The word read there is written to `sr58`, the link register a later return branches through. The reach is bounded by the image rather than measured: the 4.5.2 image has no such table, and four builds carry it — 4.4.0#3 and 4.4.1 as images, 4.3.4 on a part that runs, whose dispatcher stops at slot 30 and routes no out-of-range number to it, and 4.2.6 on another, which routes every number above `0x8086_8024` to it. Only the base moves with the build; the rebase, the scale and the absent clamp are the same.

The word read is the guest's too. The load reaches any 4-byte-aligned address in CMS's address space, and 366 of the 409 CMS cells a `WRMSR` path fills with guest-tainted data sit on that grid, each at one `ECX`; 17 of them take a guest register with nothing done to it, 12 from `EAX` and 5 from `EDX`. So the guest picks the address and the contents, and what the link register then does with that word is unknown.

[Back to the overview](../README.md)

## Annotated listings

- [`descriptor-walk.asm`](descriptor-walk.asm): Takes EDX as a guest address, requires two words of the structure there, and indexes from a third
- [`bounded-index.asm`](bounded-index.asm): Scales a guest operand by the record size and tests it against 63 before the first load
- [`dispatch-read.asm`](dispatch-read.asm): Walks a tree of register-number comparisons to the read handler for the number in ECX
- [`dispatch-write.asm`](dispatch-write.asm): Walks the same shape of tree to a write handler, over a set of numbers that differs
- [`dispatch-leaves.asm`](dispatch-leaves.asm): Indexes sixteen-byte records by the CPUID leaf in EAX, with the basic leaves four records below the extended base
- [`dispatch-node.asm`](dispatch-node.asm): Takes the number in ECX to its read handler, or to the test for the numbers above it
- [`record-arithmetic.asm`](record-arithmetic.asm): Multiplies an index by seven with a shift and a subtract, then takes a return address from an unbounded table
- [`shared-write.asm`](shared-write.asm): Hands a guest register and two arguments to the signature check and stores the result as one bit of a status word
- [`record-fill.asm`](record-fill.asm): Hands the record array's base, a zero and its 0x1308 extent to the routine that fills a block
- [`write-entry-flag.asm`](write-entry-flag.asm): Sets a flag at each entry to the write dispatch, and raises at the leaf that finds it set
- [`vendor-cell-writes.asm`](vendor-cell-writes.asm): Picks one cell of the CPUID leaf 0 record per register number and stores the guest word there
- [`feature-mask-write.asm`](feature-mask-write.asm): Ands the guest's mask into a feature word of three conditional bits and stores it as CPUID leaf 1's EDX
- [`block-cell-gate.asm`](block-cell-gate.asm): Tests bit 2 of one cell on each of four register numbers, and calls a different routine for three
- [`longrun-read-gate.asm`](longrun-read-gate.asm): Tests bit 0 of a byte 0x578 past a static slot before each LongRun read reaches the routine for its number
- [`longrun-window-bounds.asm`](longrun-window-bounds.asm): Tests the guest's two words against 100 and against each other before the LongRun write handler runs
- [`thermal-level.asm`](thermal-level.asm): Stores the guest's level in one cell, and reads it back in EAX beside the other cell less one in EDX
- [`mode-cell-port.asm`](mode-cell-port.asm): Stores the guest word into one special-register slot and reads the same slot back
- [`mode-bit-write.asm`](mode-bit-write.asm): Stores the guest's two words, then branches on bit 0 of the one it reads back
- [`update-cell-select.asm`](update-cell-select.asm): Takes a register number out of a guest word and picks that number's cell and index
- [`ptt-command-write.asm`](ptt-command-write.asm): Splits the guest's EDX into a command and a payload and hands both to the port's routine with EAX
- [`ptt-read-leaves.asm`](ptt-read-leaves.asm): Reaches one persistent-translation read by a tail branch and the other by a call
- [`handler-entries.asm`](handler-entries.asm): Calls or branches to the read dispatch and the extended-CPUID dispatcher from the four sites that reach them
- [`longrun-level-counts.asm`](longrun-level-counts.asm): Walks one array of 224-byte records against each of the guest's two words and stores a count for each walk

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
