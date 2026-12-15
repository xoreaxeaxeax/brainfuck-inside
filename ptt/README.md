# Persistent translation

Persistent Translation Technology (PTT) lets the Transmeta CPU's Code Morphing Software (CMS) carry translations across boots. It is a bulk transport between x86 and CMS behind two model-specific registers — `8086_8040` for commands, `8086_8042` for data — gated by `CPUID 8086_0001` EDX bits 7 and 8 (PTT 1.0 and 2.0). CMS reads the database **from guest memory**, through a word loop on selector 48 [[`transport-loops.asm`](transport-loops.asm)], so the transport needs no file and no driver; the Windows driver reads `C:\$$$$TMTA.DAT` and hands its words over through these registers. A crafted database loads from ring 0 on CMS 4.3.4.

The listings are from a CMS 4.5.2 image; [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`. [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; the integer registers `%rNN`, among them `%zero` and `%sink`; and the special registers written `srNN`.

## The load path and its six gates

`ptt_db_load` (`0x0ff790`) [[`load-entry.asm`](load-entry.asm)] takes a guest buffer address in
EAX and a length in EDX and runs six checks, each an attacker-satisfiable gate that branches to
the common error path at `0x0ff990` [[`deadline-store.asm`](deadline-store.asm)][[`drain-call.asm`](drain-call.asm)]:

| gate | checks |
|---|---|
| 1 | `EAX & 3 == 0` (buffer word-aligned) |
| 2 | `EDX & 3 == 0` (length word-aligned) |
| 3 | `(EDX >> 2) <= 0x20000` (word count under the ceiling) |
| 4 | the two guest arguments are not equal |
| 5 | the buffer pages are present (a locked userspace mapping passes; no kernel page needed) |
| 6 | `(EDX >> 2) != 0` (non-empty) |

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0ff850-0x0ff8e8
```

```asm
0ff850  ALU1  andi      %r43,%r17,3            ; gate 1: EAX & 3, the address copied into %r17
0ff860  ALU1  andi      %r39,%r41,3            ; gate 2: EDX & 3, the length arriving in %r41
0ff860  ALU0  sub_2.c   %sink,%r43,%zero       ; the address's masked bits
0ff880  ALU0  oril      %r36,%zero,0x00020000  ; 0x20000 bytes, the clamp bound at 0x0ff8d0
0ff8a0  ALU0  sub_2.c   %sink,%r39,%zero       ; the length's masked bits
0ff8a0  BRU   br.7.ne   0x0ff990               ; gate 1: nonzero -> error
0ff8b0  BRU   br.7.ne   0x0ff990               ; gate 2: nonzero -> error
0ff8b8  ALU0  subil_2.c %sink,%r41,0x00080000  ; gate 3's ceiling, 0x80000 bytes
0ff8c0  ALU0  sub_2.c   %sink,%r41,%r36        ; the length against the clamp bound
0ff8c0  BRU   br.7.nbe  0x0ff990               ; gate 3: over the ceiling -> error
0ff8d0  ALU1  sel_2.c3  %r16,%r41,%r36         ; picks the length or the clamp bound
0ff8e0  ALU1  shri      %r13,%r16,2            ; and turns it into a word count
```

A branch reads the condition a previous group wrote and not one its own group writes, so each
branch above answers the compare one group back: `0x0ff8a0` answers the address test written at
`0x0ff860` and `0x0ff8b0` answers the length test written at `0x0ff8a0`
[[`deadline-store.asm`](deadline-store.asm)]. Gate 3's branch therefore answers `0x0ff8b8`, where
the length is compared against `0x80000` bytes — the `0x20000` words the table states. The
`0x20000` in `%r36` is a second bound four times smaller, which `oril %r36,%zero,0x00020000` at
`0x0ff880` puts there, with nothing writing the register between that and the select and no
branch landing in between: `sel_2.c3 %r16,%r41,%r36` at `0x0ff8d0` picks between the length and
it, and `shri %r13,%r16,2` turns what that picks into the word count the copy loop takes.

No signature check sits on this path. The per-record copy that follows is bounded only by a separate per-boot word budget — the immediate `0x1005` (4101 words), compared against a running accumulator [[`word-budget.asm`](word-budget.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0xffca0-0xffcc0
```

```asm
0ffca0  ALU0  oril      %r18,%zero,0x00001005  ; the 4101-word budget
0ffcb0  ALU1  sub_2.c   %sink,%r42,%r18        ; accumulator == budget?
0ffcb0  BRU   br.eq     0x0ffba0               ; the exit, on a compare one group back
```

On 4.3.4 a database of 4101 words loads and 4102 aborts, which pins the budget.

## A forgeable integrity check

The database carries no signature, only a SHA-1 chain:

```
digest #1 = SHA1( header[0..0x40)  ++  payload[0..0x4004) )
digest #2 = SHA1( [0x1d9628] 44 bytes  ++  the previous digest #2, 20 bytes  ++  digest #1 )
```

Both inputs to `digest #2` are reconstructible by the attacker. The 20-byte block is the previous call's own `digest #2`, so the integrity value is a running chain the attacker can follow. The 44-byte block is a platform-identity record whose device-register fields the firmware update path also returns to a ring-0 caller through its pre-authentication status oracle, which [`poc/status-oracle`](../poc/status-oracle/README.md) queries. So the chain is keyed on values the attacker can read [[`digest-chain.asm`](digest-chain.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0xff430-0xff468
```

```asm
0ff430  ALU0  addil %r41,%zero,0x001d9628   ; the 44-byte identity block
0ff440  ALU0  ori   %r42,%zero,11           ; 11 words = 44 bytes
0ff440  BRU   call  0x0fe5f0                ; the SHA-1 block function
0ff448  ALU0  or    %r40,%r11,%zero         ; the digest state, same for all three
0ff450  ALU0  ori   %r42,%zero,5            ; 5 words = 20 bytes
0ff450  BRU   call  0x0fe5f0
0ff458  ALU0  or    %r40,%r11,%zero         ; and again, with digest #1 as the data
0ff460  BRU   call  0x0fe5f0
```

The check is forgeable by construction, from values a ring-0 caller can read.

## The database

A populated `$$$$TMTA.DAT` carries no native code. Scoring its 10.75 MB populated region on how many 32-bit words hold one of the 250 opcodes the image emits reaches 53.5%, against 48.8% for a uniform 9-bit field and 87.5 to 97.7% for confirmed native code. The entry bodies alone, with the headers and record table stripped out, score 51.7%, and no 64 KB window of them clears 70%. So a forged load reaches translation metadata.

## From the command to a record

The words a command carries do not land where the parser reads them. On CMS 4.5.2 the path has four
stages, and each one is a different object:

| stage | where | what it is |
|---|---|---|
| staging buffer | `0x001d96d0`, `0x1006` words | where `ptt_copy_from_x86` puts the guest's words, `buffer + 4*cursor` per chunk, the address formed at the call site [[`transport-loops.asm`](transport-loops.asm)][[`word-budget.asm`](word-budget.asm)] |
| the drain | `0x0ff510` | one call whose TARGET a cell supplies: the loop at `0x0ff5e0` loads a word from `0x001d961c` into `sr58`, the link register, and issues `call.lr`, re-reading it each iteration [[`drain-call.asm`](drain-call.asm)] |
| the heap page | a `(page, size)` pair, `0x400` **words** = 4,096 bytes | one page from CMS's 4 KiB allocator, its address differing every boot |
| the resident table | `0x001af6e4` | where the parser's records live, an image-fixed constant |

So a database reaches the parser only after the drain moves it. Both of the resident table's
constants read zero in the image itself.

A record is five fields, and the walk reads them in place [[`record-walk.asm`](record-walk.asm)]:

| offset | field |
|---|---|
| `+0` | receives the old bucket head, a CMS heap address |
| `+4` | must equal `0xCAFEFACE`, and is zeroed once it matches |
| `+8` | ANDed with `0xff8fffff`, clearing bits 20-22 |
| `+12` | the modification field, untouched |
| `+16` | `key[0]`, whose low ten bits pick one of 1,024 buckets |

The walk advances 36 bytes — the stride 2,493 of the vendor container's 2,516 records use — and stops
at the first record whose `+4` is not the magic. The
`+0` and `+16` fields are the bucket insert the walk calls once a record has passed: the key's low ten
bits pick the bucket, and the head that bucket had goes into the record's own `+0` [[`bucket-insert.asm`](bucket-insert.asm)].
`0xCAFEFACE` sits at a record's `+4`; `0x00ACEACE` is a second magic, masked to 24 bits and read at
offset 0 of whatever address a different routine is handed [[`masked-magic.asm`](masked-magic.asm)].

The page link is a tagged pointer at `node + 4`, with bit 10 carrying the tag and the walk's base at
`[node + 4] - 12`.

## The timestamp deadline

Besides the per-boot word budget, `ptt_db_load`
adds a 64-bit interval to the processor's timestamp counter and saves the sum to `0x0021f4a0`
and the word above it; a second pair of the same counter reads goes to `0x00261724` and the
word above that, with no interval in them [[`deadline-store.asm`](deadline-store.asm)]. The routine re-reads the counter at four further points.
The only other reference to that cell is a 32-byte clear reached from
`0x0fe540` [[`deadline-clear.asm`](deadline-clear.asm)]. The interval is fixed in the image at
`0x00100000`, which is 1.31 ms at 800 MHz and 3.50 ms at 300 MHz.

## The same objects on two builds

Addresses move between builds and no fixed offset carries one to another. The correspondence for a
reader holding either image:

| object | 4.4.0#3 | 4.5.2 | what fixes it |
|---|---|---|---|
| the validator | `0x0fb540` [[`entry-frames-4403.asm`](entry-frames-4403.asm)] | `0x0fe980` [[`entry-frames.asm`](entry-frames.asm)] | a routine entry in each, opening `addi %r2,%sp,-12` in both; the 4.5.2 one is the `call` the doors paste makes at `0x100bc0` |
| the command dispatcher | `0x0fd710` [[`entry-frames-4403.asm`](entry-frames-4403.asm)] | `0x100b20` | a routine entry in each, reached from one site in the model-specific-register handlers |
| the command check | — | `0x1009d0` [[`entry-frames.asm`](entry-frames.asm)] | a routine entry reached from `0x100b80`, the window [`command-doors-a.asm`](command-doors-a.asm) carries |
| the mode word | `0x001a8468` | `0x001af77c` | the word the latched-mode load reads, at 16 sites in 4.4.0#3 and 14 in 4.5.2 |

Four rows this table used to carry are gone rather than repointed. Its validator and command check
read `0x0fcb70` and `0x0fec00` on 4.5.2, which decode mid-routine with no entry label; its
dispatcher read `0x0fed40` on 4.5.2, which begins a routine of eight bundles that six calls reach,
three of them from inside the routine `0x100b20` opens [[`entry-frames.asm`](entry-frames.asm)];
and its container magics read `0x0f4be0` and `0x0f4cc0` on 4.4.0#3, which decode as an ordinary
store and an `ori`.
An identity-block row collided two objects: the 44-byte record the digest hashes, at `0x1d9628`,
and the one-word stamp the validator compares, which is not located here. That record's address is
past the end of the 4.5.2 image file, so no `--words` command reads it and what names it is the
`addil` at `0x0ff430` [[`digest-chain.asm`](digest-chain.asm)]. The `RDMSR` read path
needs the same treatment and has not had it.

## The command doors

The command dispatcher `ptt_8042_commands` (`0x100b20`) takes the nibble from `EDX & 0xf0000000` and reaches the per-nibble handlers through three ORed doors, the first a mode word compared against its stock `0xf0000000` [[`command-doors-a.asm`](command-doors-a.asm)][[`command-doors-b.asm`](command-doors-b.asm)][[`mode-word-store.asm`](mode-word-store.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x100b90-0x100c10
```

```asm
100b90  ALU0  addil     %r14,%zero,0x001af77c  ; the mode word's address
100ba8  LSU   ld        %r0,[%r14]  sel=20     ; the latched mode
100bb0  ALU0  subil_2.c %sink,%r0,0xf0000000   ; compare to the stock value
100bb8  BRU   br.7.ne   0x100c58               ; door 1 -> dispatch
100bc0  BRU   call      0x0fe980               ; door 2: identity-block check
100c00  ALU0  subil_2.c %sink,%r11,0xe0000000  ; door 3: nibble == 0xE
```

Nibble `0xE` also reaches the [unsigned flash path](../vulnerabilities/README.md).

[Back to the overview](../README.md)

## Annotated listings

- [`transport-loops.asm`](transport-loops.asm): Copies one word per pass between guest memory and CMS's own memory, one routine each direction
- [`load-entry.asm`](load-entry.asm): Opens the database loader's frame and reads the counter and interval the deadline store adds
- [`deadline-store.asm`](deadline-store.asm): Adds a 64-bit interval to the timestamp counter and stores the sum to a pair of cells
- [`deadline-clear.asm`](deadline-clear.asm): Clears 32 bytes at the cell the deadline's second counter pair is stored to
- [`word-budget.asm`](word-budget.asm): Compares a count held in CMS memory against a 4101-word limit and seeds the copy's guest-side cursor
- [`digest-chain.asm`](digest-chain.asm): Hands each block of both digests to one SHA-1 block function with its word count in a register
- [`command-doors-a.asm`](command-doors-a.asm): Lets a command reach the dispatch through any one of three tests
- [`command-doors-b.asm`](command-doors-b.asm): Compares the command nibble against its constants and branches away on each
- [`mode-word-store.asm`](mode-word-store.asm): Writes 0x50000000 into the cell the command dispatcher reads as its mode word
- [`record-walk.asm`](record-walk.asm): Tests one record's magic word, zeroes it, clears three bits of the field above it, then steps 36 bytes
- [`bucket-insert.asm`](bucket-insert.asm): Links one record into a bucket, the index the low ten bits of the record's key
- [`masked-magic.asm`](masked-magic.asm): Masks the word at the address it is handed down to 24 bits and compares it against a second magic
- [`drain-call.asm`](drain-call.asm): Reads a call target from a data cell and calls through it, in the drain's loop and at the load path's error exit
- [`entry-frames.asm`](entry-frames.asm): The 4.5.2 validator's and command check's entries, each opening a stack frame, against two addresses in the same build that begin no routine and one that begins a routine of its own
- [`entry-frames-4403.asm`](entry-frames-4403.asm): The two 4.4.0#3 routine entries the object table names, each opening a frame the 4.5.2 pair opens the same way, against two addresses that begin no routine

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
