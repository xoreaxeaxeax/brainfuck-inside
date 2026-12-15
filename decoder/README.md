# The x86 decoder

Code Morphing Software (CMS) is the firmware that implements x86 on the Transmeta CPU. CMS consumes x86 by interpreting it. A dispatch loop reads one opcode byte, indexes a table of native handler addresses, and jumps to the handler; the handler does the work and returns to the loop. The meaning of an x86 instruction is one word in that table — which is why one `CPUID`-driven write can redefine an opcode.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`; `cms-dis` prints an
operation it has not named as its raw 9-bit value. A load or store carries a selector naming the
address space it touches (`sel=49`).

## The dispatch loop

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x114720-0x1147a8
```

```asm
114740  LSU   ld_2.b       %r31,[%r34] sel=49  ; fetch the opcode byte; %r34 advances
114750  ALU1  scaled_index %r44,%r31,%r30      ; row base (%r30) + opcode -> table slot
114760  LSU   ld_2         %r35,[%r44] sel=20  ; load the handler word
114770  ALU1  wrsr         sr58,%r35           ; sr58 is the link register
1147a0  BRU   ret                              ; jump to the handler
```

The loop entry `0x114700` is where a handler returns — it has 273 callers, and every `INC`, `MOVSB` and `STOSB` handler below ends with `br 0x114700` [[`dispatch.asm`](dispatch.asm)]. The x86 `NOP` (`0x90`) is the one opcode whose handler address *is* `0x114700`. A prefix or the `0x0f` escape reaches a second dispatch point at `0x112e58`: the `0x0f` handler at `0x113360` adds `0x1000` to the base register and jumps there — the two-byte-opcode term of the index [[`escape-0f.asm`](escape-0f.asm)][[`dispatch-2byte.asm`](dispatch-2byte.asm)].

The call at `0x114720` reaches `0x0907f0`, which tests a thirteen-bit field of record 14 of the sixteen-byte records at `0x00237fd8` and, when it is not zero, passes that index and the address it was given to a routine ten sites reach [[`record-index.asm`](record-index.asm)]. The routine it leaves for turns the index back into an address: it multiplies the cell by sixteen, adds the record table's base and reads a halfword two bytes into the record, which is what all ten sites that read the cell do [[`record-address.asm`](record-address.asm)].

### The retire path

A handler that retires an x86 instruction returns instead to `0x112bf0`, reached from 249 sites, which commits and then leaves the loop for `0x100fe0` where the low byte of index 170 of on-die local data is nonzero [[`pending-check.asm`](pending-check.asm)]. `0x100fe0` is one branch, to `0x0b9120`, which tests bit 1 of index 49 and calls `0x09f540`, whose return is bit 0 of a word it derives and not the bit the test read; where the bit is set and the return nonzero it clears bit 0 of index 170 and branches to `0x0912a0` carrying 1 and 0, and where either is zero it leaves for `0x0b9190` without reaching that delivery [[`pending-handoff.asm`](pending-handoff.asm)].

That routine writes cells of its own: it stores a walk over the guest's breakpoint registers into index 45, and where that word's low four bits are nonzero its store at `0x09f760` puts index 170 back with bit 0 set, so the bit cleared at `0x0b9178` can be one the call just set [[`pending-bit-restore.asm`](pending-bit-restore.asm)]. `0x0912a0` is where CMS delivers an x86 exception, the first constant the vector and the second its error code: six of its seven transfers supply 1, 13 or 14, which the routine copies into `%r27` [[`exception-entry.asm`](exception-entry.asm)], with zero beside 1 and 13 and a computed word beside 14 — x86 gives `#PF` an error code and `#DB` none.

### Step traps on a part

On a part a `POPF` that sets the trap flag delivers no `#DB` at its own retire: the first one is taken when the instruction after it retires and is reported at the one after that, and an undefined opcode placed immediately after the `POPF` raises its `#UD` with no `#DB` before it. One then arrives per instruction while the flag stands, and the stream stops where a handler clears it.

A pending word written once by the write that set the flag cannot carry that: `0x0b9178` clears index 170's bit 0 ahead of every delivery, `0x09f540` reads `sr0` on entry, and the bit 1 it stores into index 49 at one of its two returns is selected on bit 8 of that read [[`pending-bit-rebuild.asm`](pending-bit-rebuild.asm)] — so what this gate reads is recomputed from the current flags rather than latched by the write, and which store sets index 170's bit 0 again between one retire and the next is not settled.

## The handler table

The handler table is eight rows of 256 entries, four bytes each, based at `0x18c8f4`; an entry is a handler address packed with a 3-bit form tag, whose low two bits decide how the ModRM byte is consumed and whose bit 2 is set on exactly the opcode bytes a `lock` prefix may precede, the dispatcher raising `#UD` where a `lock`-prefixed opcode has it clear. A group handler tests that bit again on the operations its ModRM reg field picks that a `lock` prefix may not precede, and on the register-operand form a mod of 3 selects, so `lock cmp $imm`, `lock test`, `lock mul`, `lock bt $imm`, `lock push` and a register-operand `lock xor` all raise `#UD` although their opcode byte carries the flag [[`lock-form-gate.asm`](lock-form-gate.asm)].

### Which row dispatch uses

A `0x66` prefix moves dispatch to the row with the other operand size and a `0x67` to the row with the other address size, so a row that mixes the two sizes is reached only under a prefix: the prefix handlers add 0x800 and 0x400 to the base in `%r36`, two rows and one, signed by which row they sit in, and each records its own bit in `%r29` so a repeat moves nothing [[`prefix-row.asm`](prefix-row.asm)].

Which unprefixed row a thread starts from is bit 20 of the context special register `sr33`, which CMS sets from the CS descriptor's D bit — `rdsr1` of the CS attribute word, test bit 14, set bit 20 at `0x090858`-`0x0908a8`, with the SS descriptor's B bit reaching bit 23 the same way [[`row-bit.asm`](row-bit.asm)]. The dispatcher loads the table base, adds `0xc00` into a second register and selects between the two on that bit at `0x112c40`-`0x112c70`, taking the base when it is clear [[`row-select.asm`](row-select.asm)]. So a segment with D clear — real mode, virtual-8086 mode, or a 16-bit protected-mode code segment — dispatches through row 0, and through row 4 after the `0f` escape adds `0x1000`.

| row | offset | address size | operand size | opcode class | reaches |
|---|---|---|---|---|---|
| 0 | `+0x000` | 16 | 16 | one-byte | 16-bit code |
| 1 | `+0x400` | 32 | 16 | one-byte | size-prefixed |
| 2 | `+0x800` | 16 | 32 | one-byte | size-prefixed |
| 3 | `+0xc00` | 32 | 32 | one-byte | 32-bit user code |
| 4 | `+0x1000` | 16 | 16 | `0f`-escaped | 16-bit code |
| 5 | `+0x1400` | 32 | 16 | `0f`-escaped | size-prefixed |
| 6 | `+0x1800` | 16 | 32 | `0f`-escaped | size-prefixed |
| 7 | `+0x1c00` | 32 | 32 | `0f`-escaped | 32-bit user code |

### One row's entries

One opcode's entry is one word, at the row base plus four times the opcode, and
`cms-dis cms-4.5.2.image --words 0x18d4f4-0x18d8f4` reads row 3 whole. Eight of its entries, with
two from the two-byte rows:

| opcode | entry | handler | tag | what it is |
|---|---|---|---|---|
| `40` | `0x18d5f4` | `0x1060d8` | 0 | `INC EAX` → `%r0` [[`register-map.asm`](register-map.asm)] |
| `44` | `0x18d604` | `0x106158` | 0 | `INC ESP` → `%r4` [[`register-map.asm`](register-map.asm)] |
| `80` | `0x18d6f4` | `0x109680` | 6 | `0x80` and `0x82` share one handler: x86's Group-1 alias |
| `82` | `0x18d6fc` | `0x109680` | 6 | the same handler |
| `8f` | `0x18d730` | `0x1033e8` | 0 | x86's Group-1A [[`group-1a-handler.asm`](group-1a-handler.asm)] |
| `90` | `0x18d734` | `0x114700` | 0 | `NOP` → the loop-return address [[`dispatch.asm`](dispatch.asm)] |
| `0f 0b` | `0x18e520` | `0x101228` | 0 | `UD2`, one of the 101 undefined two-byte opcodes |
| `0f b9` | `0x18e7d8` | `0x101228` | 0 | `UD1`, another, replicated across rows 4-7 |

Row 3 holds 255 distinct handlers for 256 opcodes; the single shared pair is `0x80`/`0x82` [[`group-one.asm`](group-one.asm)]. The 101 undefined two-byte opcodes all point at `0x101228`, the `#UD` handler — the slot the new instruction took over [[`ud-handler.asm`](ud-handler.asm)]. Where a step trap is pending, the `#DB` is delivered first and the `#UD` only on resume, both reported at the undefined opcode's address.

An entry's address is past this build's `data_start`, so no instruction decodes
there and the cells read as words. `cms-dis --words` rounds a range out to whole sixteen-byte rows,
so a dump's first row opens at or before the address asked for, and each entry is the word at its
offset in that row.

Opcode `0x44`'s entry opens four bytes into its row:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18d604
```

```text
18d600: 00106138 00106158 00106178 00106198
```

With opcode `0x40`'s row, printed under [a worked decode](#a-worked-decode) below, the handlers for
`0x40` through `0x44` run `0x1060d8`, `0x1060f8`, `0x106118`, `0x106138` and `0x106158` — a uniform
32-byte stride, so `INC ESP`'s entry is the fifth step of a run rather than a separate address
[[`register-map.asm`](register-map.asm)].

The Group-1 alias and the two entries that bracket the loop entry sit in one range of row 3:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18d6f4-0x18d734
```

```text
18d6f0: 00105f28 00109686 001098ae 00109686
18d700: 00109ae6 0010863a 0010866a 00109356
18d710: 001095a6 00106e02 00106e52 00106dca
18d720: 00106df2 00106e82 001127e2 00104682
18d730: 001033e8 00114700 001061e0 00106200
```

`0x18d6f4` and `0x18d6fc` hold one word, `0x109686`, eight bytes apart with opcode `0x81`'s
entry between them, so `0x80` and `0x82` share the tag as well as the handler. That word is
what the table's handler and tag columns are read out of: `0x109686` is the handler `0x109680` with
the form tag 6 in its low three bits, and the twelve opcodes `0x83` through `0x8e` filling the rows
between carry a tag of 2 or 6 the same way. The last row's second word is `0x00114700` at opcode
`0x90`, the loop entry itself, so `NOP`'s handler address and the address every other handler
returns to are the same word.

Two of the undefined two-byte encodings, `0f 0b` in row 7:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18e520
```

```text
18e520: 00101228 00101228 00101228 00101228
```

and `0f b9`, eight bytes into its row:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18e7d8
```

```text
18e7d0: 00106d22 00101228 00101228 00106c7e
```

Both hold `0x101228` with a tag of 0. `0f 0b` opens a run of four, while `0f b8` and `0f b9` are a
pair between two entries that carry real handlers, with tags 2 and 6, so the free encodings are
scattered through the row rather than collected in one block of it.

## Guest registers and memory

The `INC`/`DEC` handlers for opcodes `0x40`–`0x4f` fix the register map: each handler increments or decrements one native register, `%r0` through `%r7` in order, so the guest's EAX, ECX, EDX, EBX, ESP, EBP, ESI, EDI are `%r0`–`%r7` [[`register-map.asm`](register-map.asm)].

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1060d8-0x106170
```

```asm
1060d8  inc32.c %r0,%r0,1  ; INC EAX
106158  inc32.c %r4,%r4,1  ; INC ESP
106168  dec32.c %r4,%r4,1  ; DEC ESP
```

A guest memory access is selector 48 for a load and 56 for a store, at an offset plus a segment base — `%r25` for the active data segment, which a segment override swaps, `%r10` for ES, `%r11` for CS [[`segment-override.asm`](segment-override.asm)]. The `MOVSB` handler shows both halves [[`string-move.asm`](string-move.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x10e0c8-0x10e138
```

```asm
10e0f8  ALU1  add    %r32,%r6,%r25       ; ESI + DS base
10e110  LSU   ld_2.b %r28,[%r32] sel=48  ; load the source byte
10e120  ALU1  add    %r33,%r7,%r10       ; EDI + ES base
10e130  LSU   st.b   [%r33],%r28 sel=56  ; store the destination byte
```

### The working EFLAGS copy

One write of the guest's EFLAGS — the working copy in [`sr0`](../hardware/README.md) — sits at `0x186570`, which clears bits 8 and 16 of the installed word at `0x186580` and only then exclusive-ors it against the new one, so the test at `0x186598` covers bits 8 and 16 of the new word beside bits 17 and 18 of the difference and returns where all four read zero [[`flags-change-test.asm`](flags-change-test.asm)]. A `POPF` that leaves an already-set bit 8 set therefore reaches `0x090a50` as well, which tests the new word against bits 8 and 16 and, where either is set, sets bit 0 of index 170 of on-die local data and bit 1 of index 49 [[`flags-pending-set.asm`](flags-pending-set.asm)].

Bit 8 of that working copy is x86's trap flag: the `POPF` handlers for both operand sizes take bits 12 and 13 of `sr0` at `0x103980` and `0x1039f0` and compare them against 3, and three further sites compare that same field against `sr33`'s CPL — the routine at `0x091090`, and the `CLI` and `STI` handler bodies at `0x08e2e8` and `0x08e388` [[`iopl-field.asm`](iopl-field.asm)] — so the copy carries IOPL at x86's own bit positions. The two handler bodies write bit 9 of that copy, x86's interrupt flag, in the group that makes the comparison rather than after it.

Where that comparison puts the field below the level, each body branches on to a second block, `0x08e328` for `CLI` and `0x08e3d0` for `STI`, which raises `#GP` unless the level reads 3 and one of the low two bits of the guest's CR4 reads set, and otherwise clears bit 19 of the working copy on `CLI` and sets it on `STI`, with `STI` raising `#GP` where bit 20 is already set [[`virtual-interrupt-flags.asm`](virtual-interrupt-flags.asm)]. Each of those two blocks builds its word from the copy as the body read it rather than from the body's output, so the bit-9 write does not stand on the path that takes the branch. Bits 19 and 20 sit at x86's VIF and VIP positions, and clearing VIF on `CLI`, setting it on `STI` and faulting on a set VIP are what x86 gives those bits under the virtual-interrupt extensions CR4's bits 0 and 1 enable, which are the pair this block selects between.

Bit 19 of that copy is read back. A software interrupt reaches `0x093380` where the bit for its vector in the guest's interrupt redirection bitmap reads zero — the bitmap sitting 32 bytes below the halfword at offset 102 of the guest's TSS, which is where x86 puts it — and that block reads `sr0`, masks three copies of it apart at bits 8, 9 and 16, and where bits 12 and 13 read below 3 selects on bit 19 between the copy with bit 9 clear and the copy with bit 9 set, forces bits 12 and 13 of the selected word to 1, and stores it as the highest of three halfwords at the guest's `SS:ESP`, above the CS selector and the IP the interrupt leaves [[`redirected-interrupt-flags.asm`](redirected-interrupt-flags.asm)].

The same group clears bit 19 of the flags word the handler runs under, and where IOPL reads 3 the branch above skips that group, so bit 9 is cleared in the handler's flags and bit 19 is left as it was. x86 gives a redirected software interrupt a pushed image carrying VIF at the IF position and 3 at IOPL, and clears VIF as the handler is entered, so the bit the `CLI` and `STI` blocks write is read as the guest's interrupt flag and their write reaches a reader rather than being discarded.

A second reader is at `0x0bc8a8`, which is reached where bit 17 of `sr0` and bit 0 of the guest's CR4 both read set, or else where CR4's bit 1 does: it reads `sr0` again and, where bit 20 and then bit 19 both read nonzero, reaches `0x0912a0` with 13 in `%r40` and 0 in `%r41` [[`vip-pending-fault.asm`](vip-pending-fault.asm)]. Three of the six other sites that reach that routine write a single constant into `%r40` — 1, 1 and 14, x86's `#DB` and `#PF` vectors beside this path's `#GP` — so the pair is a vector and an error code, and x86 raises `#GP(0)` where VIF would be set while VIP is already pending.

A sweep for an operation whose 32-bit immediate is bit 19 or its complement finds 35 sites in the 4.5.2 image, and a reaching-definition walk over the control-flow graph traces seven of them back to a `rdsr sr0` without passing through memory: the `CLI` and `STI` writes at `0x08e340` and `0x08e400`, the pair at `0x0933f8` and `0x093400`, the pair at `0x097ac0` and `0x097b10` [[`vif-flag-select.asm`](vif-flag-select.asm)], and `0x0bc8c0` [[`vip-pending-fault.asm`](vip-pending-fault.asm)]. A copy that reaches a site through a store and a load falls outside that walk, so seven is a floor and not the total.

A sweep for a `rdsr sr0` whose destination a `shri` by 12 reads, with an `andi` against 3 within eight operations, finds those five readers of the field in the 4.5.2 image and no sixth; a site taking the same two bits under another mask falls outside that predicate, so five is a floor and not the total. `0x090a50` fires at most once per flags change, so the traps after the first come from a site gated on bit 8's current value; which of the seven stores that set index 170's bit 0 a guest `POPF` runs is not settled.

### The guest's debug registers

The guest's eight debug registers live in on-die local data at four times the register number plus 164, and the handler table's entries for `0f 21` and `0f 23` reach the two routines that read and write them: each raises `#DB` where bit 13 of the guest's DR7 is set, x86's general-detect enable, and `#UD` for register numbers 4 and 5 where CR4's debug-extensions bit is set, the handler adding 2 to those numbers where it is clear [[`dr-read-gates.asm`](dr-read-gates.asm)].

## A worked decode

`INC EAX` is one byte, `0x40`, dispatched through row 3, and its entry at `0x18d5f4` is the second
word of the line `--words` prints:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18d5f4   # row 3, opcode 0x40
```

```text
18d5f0: 001038e8 001060d8 001060f8 00106118
```

Handler `0x1060d8` is one bundle, the increment and the return in its two slots
[[`register-map.asm`](register-map.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1060d8-0x1060e0 --no-words
```

```asm
1060d8  ALU0  inc32.c    %r0,%r0,1  ; increment EAX
1060d8  BRU   br         0x114700  ; return to the loop
```

`0f 37` is two bytes: the `0x0f` escape sets the two-byte row, and `0x37` indexes row 7, whose entry
sits at `0x18e5d0`, the first word of its line:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x18e5d0-0x18e5d4   # row 7, opcode 0x37
```

```text
18e5d0: 00101228 00101228 00101228 00101228
```

`0x101228` is the `#UD` raiser, which four consecutive undefined encodings share here
[[`ud-handler.asm`](ud-handler.asm)]. So `0f 37` is undefined in stock firmware, and writing that
word with a handler address of your choosing defines the opcode — the write
[the new instruction](../bf/README.md) makes.


### Which encodings are free, and which stay free

101 of the 256 words at `0x18e4f4 + 4 * XX` hold that same `#UD` handler, so an encoding to claim
is not scarce. MMX is implemented and SSE2 is not: `0f fc`, `0f fd` and `0f fe`
(PADDB, PADDW, PADDD) carry real handlers, while `0f fb` (PSUBQ, an SSE2 addition) and `0f ff` are
free. Read an entry on the part before writing it; three of those 101 have been read on hardware
and the rest come from the image.

`0f 37` itself is already assigned: Intel gave it to SMX in 2007, and a 2026 `objdump` names
it `getsec`. Decoding all 256 encodings under four prefix states
across every ModRM byte, under two disassemblers, leaves **fourteen** free in the firmware and
unnamed by both:

```text
0f 04  0f 0a  0f 0c  0f 25  0f 27  0f 36  0f 39  0f 3b  0f 3c  0f 3d  0f 3e  0f 3f  0f 7a  0f 7b
```

The two disassemblers disagree: one decodes nothing at
`0f 24` and `0f 26` where the other names them `mov %tr0,%eax`, the 386 and 486 test-register moves
the Pentium dropped.

The risk in those fourteen is future assignment, and their neighbors say where the vendor has been
working — from those two disassemblers and the x86 opcode map.
`0f 36`, `0f 39` and `0f 3b`–`0f 3f` sit in the block that already gave up SYSENTER, SYSEXIT,
GETSEC and the two escape maps; `0f 3a` is the second of those maps, which is the byte the run
skips. `0f 7a` and `0f 7b` share a row with VMREAD, VMWRITE, EXTRQ,
INSERTQ and HADDPS. `0f 04`, `0f 0a` and `0f 0c` are gaps in a block that moved recently, since
`0f 0d` went from an AMD prefetch to an Intel-recognized one.

**`0f 27` is the pick**, with `0f 25` as its twin: both sit in the test-register block the Pentium
deleted and nothing has reused since, and neither was ever assigned by any vendor.

**`0f ff` and `0f b9` are the UD0 and UD1 encodings**, reserved as permanently undefined, so they
cannot become instructions later — the only encodings with that property. The cost is that a
disassembler prints `ud0` or `ud1` rather than refusing the bytes, and that the same family is where
operating systems put their trap markers, so an encoding the running kernel executes is a
different kind of collateral than one no compiler emits.

## ModRM tables and the translator

The two ModRM addressing tables are 48 resident words at `0x0018e8fc`, eight bytes past the handler
table, and `--words 0x18e8fc-0x18e9bc` reads them. The base pointer alone comes from a
run-time cell, which the translator writes [[`modrm-byte.asm`](modrm-byte.asm)].

These tables are the interpreter's. CMS also translates hot blocks to native code, and that path
carries no per-x86-opcode table of its own: the 823 targets of all 92 dispatch tables in the image
are disjoint from the 116 operation emitters that generate code.
Its selectors overlap: `sel=21` and `sel=29` are where the two meet, 186 stores and 89 loads between
them, and `sel=49` is the one neither shares. The translation manager sits at
`0x0ba200`–`0x0ba540`.

The new instruction runs in the interpreter, and promotion is what ends it:
a loop over a freshly claimed opcode works for about fifteen executions and then raises `#UD`,
because the translation the manager promotes was built before the decode table was patched and does
not contain the instruction. One byte moves that bound, which the [tools](../tools/README.md)
chapter reaches with `promotion-bound`.

## A guest-influenced index into firmware memory

Every x86 branch the interpreter executes folds its target's linear address into the index of a 32 KB CMS byte array, and reads, increments and writes the byte there
[[`branch-counter.asm`](branch-counter.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x101040-0x1010f8
```

```asm
101040  add    %r38,%r11,%r8         ; CS base + x86 EIP: the branch target's linear address
101048  or     %r40,%r38,%zero       ; that sum, into argument 0
101048  call.m module=0,slot=323,b0  ; and the fold below reads the call's result
101060  shri   %r59,%r60,17          ; the fold, down to 15 bits
101068  addil  %r40,%r59,0x00263980  ; the 32 KB array, at that index
101078  ld.b   %r43,[%r40] sel=4     ; the byte
101088  addi   %r44,%r42,1           ; incremented
1010f0  st.b   [%r40],%r39 sel=12    ; and written back to the same cell
```

A guest sets `%r11 + %r8` by branching, so it influences which cell of that array is counted. What
the index is remains open, because a call sits between the sum and the fold and what is folded is
`%r40` after it returns. The 15-bit fold keeps the index inside the array.

[Back to the overview](../README.md)

## Annotated listings

- [`dispatch.asm`](dispatch.asm): Reads one x86 opcode byte and jumps to the handler word the table holds for it
- [`escape-0f.asm`](escape-0f.asm): Raises the row base by four rows and re-enters dispatch for the second opcode byte
- [`dispatch-2byte.asm`](dispatch-2byte.asm): Reads a second opcode byte and indexes it against the raised row base
- [`modrm-byte.asm`](modrm-byte.asm): Splits the ModRM byte into three fields and indexes one of two addressing tables with two of them
- [`group-one.asm`](group-one.asm): Picks one of a group's operations by testing the ModRM reg field one bit at a time
- [`group-1a-handler.asm`](group-1a-handler.asm): Fetches the ModRM byte and masks its reg field for the one opcode two table rows send to the same body
- [`row-bit.asm`](row-bit.asm): Sets the context register's dispatch bits from the CS and SS descriptor attribute words
- [`row-select.asm`](row-select.asm): Selects the handler table row the next opcode byte indexes
- [`register-map.asm`](register-map.asm): Increments or decrements one register per entry and returns to the dispatch loop
- [`string-move.asm`](string-move.asm): Copies one byte between two guest segments and advances both indices
- [`prefix-row.asm`](prefix-row.asm): Moves the handler-table base one or two rows for a size prefix, once per prefix
- [`segment-override.asm`](segment-override.asm): Moves one segment's base register into the register a guest access adds, once per override prefix
- [`branch-counter.asm`](branch-counter.asm): Adds the guest's CS base to its EIP and increments one byte of a 32 KB firmware array
- [`ud-handler.asm`](ud-handler.asm): Raises the invalid-opcode exception for the 101 two-byte opcodes the handler table leaves undefined
- [`lock-form-gate.asm`](lock-form-gate.asm): Refuses a LOCK prefix on the operand forms of an opcode whose per-byte decode tag admits it
- [`record-index.asm`](record-index.asm): Tests one record's thirteen-bit field and sends that record's index and the caller's address to a shared routine
- [`flags-change-test.asm`](flags-change-test.asm): Writes a new EFLAGS word and returns unless one of two bits is set in it or one of two others differs from the installed copy
- [`flags-pending-set.asm`](flags-pending-set.asm): Sets one bit in each of two cells of on-die local data where an EFLAGS word has bit 8 or bit 16 set
- [`pending-check.asm`](pending-check.asm): Commits an x86 instruction and leaves the dispatch loop where one cell of on-die local data is nonzero
- [`pending-handoff.asm`](pending-handoff.asm): Clears a pending bit and branches away with two constants where a cell's bit 1 and a call's return are both nonzero
- [`exception-entry.asm`](exception-entry.asm): Copies a caller's exception vector and error code out of the two registers they arrive in and branches on the vector
- [`record-address.asm`](record-address.asm): Reads a halfword field of the sixteen-byte record that one cell of on-die local data indexes
- [`iopl-field.asm`](iopl-field.asm): Takes the two bits at x86's IOPL position out of the working EFLAGS copy and compares them against 3 and against the guest's privilege level
- [`virtual-interrupt-flags.asm`](virtual-interrupt-flags.asm): Raises #GP unless the guest is at privilege level 3 with the CR4 bit its mode requires, and otherwise clears or sets the bit at x86's VIF position
- [`redirected-interrupt-flags.asm`](redirected-interrupt-flags.asm): Takes the bit at x86's VIF position to the IF position of the flags word a redirected software interrupt pushes
- [`dr-read-gates.asm`](dr-read-gates.asm): Checks a guest's read of a debug register against the enable bits and the privilege level before it returns the value
- [`pending-bit-restore.asm`](pending-bit-restore.asm): Sets a pending bit in one cell of on-die local data where the low four bits of the word it has just stored are nonzero
- [`pending-bit-rebuild.asm`](pending-bit-rebuild.asm): Rebuilds one cell of on-die local data with its bit 1 taken from the trap flag of the flags word read on entry
- [`pending-bit-service.asm`](pending-bit-service.asm): Calls one of two routines on which bit of the pending cell is set, and clears that bit when it returns
- [`sr55-field-tests.asm`](sr55-field-tests.asm): Reads sr55 twice at a join ten branches reach, masks bit 12 and bits 3 to 6, and branches away on the result
- [`vip-pending-fault.asm`](vip-pending-fault.asm): Branches to the exception routine with x86's #GP vector where the bits at VIP and VIF both read set
- [`vif-flag-select.asm`](vif-flag-select.asm): Writes the bit at x86's VIF position from the interrupt-flag bit of a merged flags word

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
