# In-circuit emulator

Every production Code Morphing Software (CMS) image carries a complete in-circuit-emulator command channel: a dispatcher over 33 `{id, handler}` pairs, in the same order across all five 4.x builds examined, offering `ReadPhysMem`, `WritePhysMem`, `MSR`, `ControlTranslator` and more. Eighteen of the 33 pairs carry a name. Enabled, it is an arbitrary read and write of guest physical memory — the access sits in private helpers one call below each handler, ten loads and ten stores -- a pair per width, selector 16 or 17 on the read side and 24 or 25 on the write side, chosen by the address against a limit in state cell 97 and by bit 4 of its page's byte in the table based at cell 96 [[`read-primitive.asm`](read-primitive.asm)][[`write-primitive.asm`](write-primitive.asm)]. It ships disabled, and two separate things keep it that way.

CMS 3.0.9 indexes its handlers by the command id directly rather than listing `{id, handler}` pairs, filling 22 of the 32 slots, and there `WritePhysMem`, `XCPBPT_Set` and `FillPhysMem` all carry handlers where the 4.x builds wire the last two to nothing. Its enable byte ships `0x00` as well.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image` — except the presence poll, which is read from CMS 4.4.0#3, the build the overflow window and the cell addresses below it are given for. [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1` and `LSU`; the `sel=` selector, which names the address space a load or store touches; and the integer registers `%rNN`, among them `%zero` and `%sink`.

## ICE commands

The dispatcher (`sub_160b00`) materializes the command table's base address and walks its
`{id, handler}` entries, two words each [[`dispatch-walk.asm`](dispatch-walk.asm)]; the names come from a
separate table indexed by the command id itself, 29 slots covering ids `0x00` to `0x1c` with six of
them placeholders, which is why the fifteen pairs whose ids run from `0x1e` up carry no name.
`cms-dis cms-4.5.2.image --words 0x1910f0-0x1911f8` reads the whole table, and five of its
entries decode as:

| entry | id | handler | command |
|---|---|---|---|
| `0x191140` | 14 | `0x165848` | `ReadPhysMem` |
| `0x191148` | 15 | `0x165c68` | `WritePhysMem` |
| `0x191150` | 18 | `0x166538` | `TLBLookup` |
| `0x191158` | 24 | `0x16e130` | `Port_IO` |
| `0x191168` | 26 | `0x16f2e8` | `ControlTranslator` |

Those five entries are rows of the same array, which sits past this build's `data_start` and decodes to no instruction, so it reads as words — each row an id and a handler address, eight bytes apart:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x191140-0x191170
```

```text
191140: 0000000e 00165848 0000000f 00165c68
191150: 00000012 00166538 00000018 0016e130
191160: 00000019 0016eeb0 0000001a 0016f2e8
```

The sixth row in that span, id 25 at `0x16eeb0`, is `PollRate` in the command set below; the five above are the ones whose entry addresses this section needs. Each of the six handler words points at the entry of a routine of its own [[`command-handlers.asm`](command-handlers.asm)].

The complete command set:

| id | command | id | command |
|---|---|---|---|
| 1 | `Howdy` (no handler) | 15 | `WritePhysMem` |
| 2 | `Version` | 18 | `TLBLookup` |
| 3 | `CPUregisterBlock` | 19 | `XCPBPT_Set` (no handler) |
| 4 | `CPU_OneRegister` | 20 | `FillPhysMem` (no handler) |
| 5 | `MSR` | 24 | `Port_IO` |
| 6 | `CPUstop` | 25 | `PollRate` |
| 7 | `CPUcontinue` | 26 | `ControlTranslator` |
| 8 | `CPUstep` (no handler) | 27 | `ICEInquire` |
| 9 | `CPUID` | 28 | `InitializeDebugChannel` |
| 10 | `Reset` | 30, 31, 33–45 | unknown (15 handlers) |
| 11 | `BPT_Set` | | |
| 12 | `BPT_Remove` | | |
| 13 | `BPT_trigger` (no handler) | | |
| 14 | `ReadPhysMem` | | |

Ids 0, 16, 17, 21, 22 and 23 are empty in the name table. Five of the names have no `{id, handler}` pair on any 4.x build — `Howdy`, `CPUstep`, `BPT_trigger`, `XCPBPT_Set` and `FillPhysMem` — so 18 of the 33 pairs carry a name and the fifteen ids `30, 31, 33–45` carry handlers with no name. `ReadPhysMem` and `WritePhysMem` (ids 14, 15) are the physical-memory primitives these builds dispatch; `MSR` and `Port_IO` reach the register and I/O spaces.

## The enable flag

One byte gates the channel, and it reads zero in every build. CMS writes it at init, choosing between the flag's address and a scratch address from bit 0 of an OEM-table field [[`enable-flag.asm`](enable-flag.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x161ee8-0x161f28 --no-words
```

```asm
161ee8  LSU   ldi        %r39,[sel20:157]  ; the OEM-table pointer
161ef0  ALU0  addil      %r38,%r39,0x00000574  ; + the select field
161ef8  ALU0  addil      %r36,%zero,0x001b2da4  ; the enable-flag address
161f00  LSU   ld         %r37,[%r38]  ; sel=4  ; read the field
161f08  ALU0  andi_2.c   %sink,%r37,1  ; test bit 0
161f08  ALU1  ori        %r35,%zero,120  ; the scratch address, 0x78
161f10  ALU1  sel.c2     %r25,%r35,%r36  ; bit 0 clear -> 0x78; bit 0 set -> the flag
161f20  LSU   st.b       [%r25],%r34  ; sel=12  ; store 1
```

| Build | enable byte | value |
|---|---|---|
| CMS 4.4.0#3 | `0x1aba88` | 0 |
| CMS 4.5.2 | `0x1b2da4` | 0 |
| CMS 4.1.7 | `0x1a422c` | 0 |
| CMS 4.4.1 | `0x1abec0` | 0 |
| CMS 62.0.1-4.4.0#1 | `0x1aba88`, as on CMS 4.4.0#3 | 0 |

The 4.5.2 row was also read on hardware; the rest are reads of the images.

The 4.4.0#3 flag sits past that build's `data_start` and decodes to no instruction, so it
reads as words. `--words` rounds a range out to whole sixteen-byte rows, so the first row opens
eight bytes before the flag:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image --words 0x1aba88-0x1aba98
```

```text
1aba80: 001aba74 00000000 00000000 00000000
1aba90: 00000000 00000378 00000000 000000ff
```

The flag is the third word of the first row and all four of its bytes read zero. Three of the
eight words in the two rows are non-zero -- a pointer back into the same control block, `0x378`
twelve bytes past the flag, which is the port the transport section below names, and `0xff` eight
bytes after that -- so the flag's zero is a cell in populated data and not a run of fill.

The 4.5.2 flag sits past its own build's `data_start` as well, and its row opens four bytes before
it:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x1b2da4-0x1b2db4
```

```text
1b2da0: 00000000 00000000 00000000 00000000
1b2db0: 00000378 00000000 000000ff 001914b6
```

## Why it stays off

Bit 0 set would write the flag, and the field reads clear on all five 4.x parts held. The flag has four writers, two of them reachable with no flag test [[`enable-flag.asm`](enable-flag.asm)]. The OEM-gated one stores only after the channel's howdy packet sends, which is a memory handshake rather than a port.

A second bound is firmer. The command area each handler reads is uninitialized CMS memory, and no store into it from the five x86-facing entry points takes its address from a caller's input. The general form does not hold: a dword `OUT` to `0xCF8` [[`hardware/config-address.asm`](../hardware/config-address.asm)] chooses the destination of thirteen such stores elsewhere in CMS, clamped to the 0x300-byte emulated config space by a compare every path to them passes.

## What the update overflow reaches

The one write a ring-0 caller aims into CMS memory without already holding a CMS-memory primitive is
the [update path's arena overflow](../update/README.md), which walks a cursor upward out of a fixed
64 KB arena and 166,496 bytes past it. On CMS 4.4.0#3 the arena is `[0x1d9a40, 0x1e9a40)`, so the
window ends near `0x2124a0`, and this channel's cells on that build fall on both sides of it.

The other two cells below the arena base sit past this build's `data_start` and decode to no
instruction, so they read as words:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image --words 0x1abb5c-0x1abb70
```

```text
1abb50: 00000000 00000000 004c4b40 004c4b40
1abb60: 00000000 00010000 00000000 00000000
```

`0x1abb5c` holds `0x004c4b40`, five million, and so does the word eight bytes under it. The mailbox
byte is the second byte of the `0x00010000` word at `0x1abb64`, so that byte ships zero and the one
above it ships one.

| cell | address | against the window |
|---|---|---|
| the enable flag | `0x1aba88` | below the arena base, which the cursor only walks up from |
| mailbox byte | `0x1abb65` | below the base |
| the five-million word the channel's write path loads | `0x1abb5c` | below the base |
| host-presence pair | `0x207160` | inside, at limit + 120,608 |
| host-presence sibling | `0x207164` | inside, at limit + 120,612 |
| handshake constant | `0x22edc8` | above the window by 117,032 |
| handshake constant | `0x22edcc` | above by 117,036 |
| ring table | `0x2591e4` | above by 290,116 |
| ring table | `0x259204` | above by 290,148 |

Two of the nine are inside, and both are inputs to the presence poll's timing comparison: the
routine loads `0x207160` once and compares it against a cycle counter, and its caller treats every
return but zero as a reason to continue [[`presence-poll.asm`](presence-poll.asm)]. Both sit past
the 95,180 bytes of overrun the part is known to survive. The window bounds the cursor and not the
aim: a count in the container's header selects where inside the window the cursor stops, so sitting
inside the window is necessary for a cell to be reached and not sufficient.

## Transports

The channel moves data three ways. The memory mailbox is ordinary loads and stores to a CMS data block (selectors 4 and 12), read from the image; what drives it from outside is unknown. A port transport uses `0x378`, the platform's LPT1, and all fifteen users of that word sit inside the ICE region with the flag at zero. [DMA](../dma/README.md) as a transport is barred above the top of memory on CMS 4.2.6, where the CPU and a bus master both read `0xFF`.

[Back to the overview](../README.md)

## Annotated listings

- [`dispatch-walk.asm`](dispatch-walk.asm): Walks the command table eight bytes at a time, comparing each entry's id against the requested one
- [`command-handlers.asm`](command-handlers.asm): The first bundles of six command handlers, at the six addresses the command table's handler words hold
- [`read-primitive.asm`](read-primitive.asm): Reads guest physical memory at one of five widths, each width choosing between two selectors
- [`write-primitive.asm`](write-primitive.asm): Writes guest physical memory at one of five widths, each width choosing between two selectors
- [`enable-flag.asm`](enable-flag.asm): Picks between a scratch address and the enable flag's, then stores to what it picked
- [`presence-poll.asm`](presence-poll.asm): Compares the cycles elapsed across two calls against the word one fixed cell holds

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
