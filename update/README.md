# Firmware update

A firmware update arrives as a signed container that a ring-0 caller hands to the Code Morphing Software (CMS), the firmware that implements x86 on the Transmeta CPU. CMS checks a magic word and two platform gates, then verifies a DSA-1024 signature over SHA-1 before it programs flash. The signature covers the payload between an 8-byte head and the trailing signature bytes; the head, the signature, and several decisions around the check sit outside it. The strongest defect is reached before the signature runs at all: the arena allocator the signature parser uses checks one quantity and advances another, so a chosen header overflows its arena with roughly 166 KB of attacker content before the key is ever touched.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`. [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; and the integer registers `%rNN`, among them `%zero`, `%sink` and `%sp`.

## The container

The parser reads the container's first word and requires the magic `0x795b6151`; anything else sets a status code and returns [[`header-checks.asm`](header-checks.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0b0170-0x0b0198
```

```asm
0b0170  LSU   ld        %r34,[%sp]  sel=20    ; the container's first word
0b0180  ALU0  subil_2.c %sink,%r34,0x795b6151 ; compare it to the magic
0b0188  BRU   br.7.eq   0x0b0198              ; match -> continue
0b0190  ALU0  ori       %r40,%zero,3          ; else status 3
0b0190  BRU   br        0x0ae380              ; error return
```

(`subil_2.c` subtracts a 32-bit immediate and sets a condition; its result goes to `%sink`, the discard register, so the condition is the only output.) Four more header tests run beside the magic in the same routine [[`header-checks.asm`](header-checks.asm)] — a masked field that must equal its mask, a field above 127, a field at most 1 past a constant, and a byte length that must agree with the count the caller passed. Past them the header carries five mask-and-expected pairs compared against CMS's own state: two on selector 20, whose mismatch returns status 4 [[`platform-gate.asm`](platform-gate.asm)], and three on selector 6, whose mismatch returns status 11 [[`state-gate.asm`](state-gate.asm)].

The signature itself is DSA-1024 over SHA-1: the two components `r` and `s`, each a bignum of five 32-bit limbs (words), as a 40-byte trailer. The one public key that verifies it, `p`, `q`, `g`, and `y`, is a constant block in the image at `0x189e4c`. [`poc/one-key`](../poc/one-key/README.md) finds that block in an image you supply and compares it across images.

The block begins where the string before it ends, so the address and the published value can be checked against each other without running anything:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x189e4c-0x189e9c
```

```text
189e40: 6e676962 6f5f6d75 0000656e b3d10305
189e50: 1f56e6de d274dbb2 3be17578 1c0babcc
189e60: c847b837 d1878a88 efa7c532 8837deaa
189e70: 9ca89ca9 3759d120 5a0efeb2 4e632c69
189e80: 52710f4c 17ac212d 6cf82624 6b985f7c
189e90: a7dd4dea ad59da5e 944704f6 3e26f9bd
```

The first three words of the opening row are `bignum_one`, the string the region table above it is bounded by, and the parameters start at `0x189e4c` with `b3d10305`. Read in reverse, the closing row's words spell `3e26f9bd944704f6ad59da5ea7dd4dea`, which is a run inside the `p` that `poc/one-key` prints -- the words are little-endian and the tool prints the number, so the order is the difference. That tool reports `p` at whatever address each image holds it, which is the comparison it exists to make.

## The arena overflow

The signature parser allocates each bignum from a fixed arena, a single pre-sized block of memory, through one allocator. Its bounds check and its cursor advance disagree [[`allocator.asm`](allocator.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0ae650-0x0ae6c0
```

```asm
0ae658  ALU1  scaled_indexi %r12,%r40,16        ; 4*n + 16 bytes, for n limbs
0ae658  LSU   ld            %r36,[%r13]  sel=20 ; the arena cursor
0ae660  ALU1  add           %r34,%r40,%r36      ; cursor + n  (in limbs)
0ae668  ALU1  sub_2.c       %sink,%r34,%r35     ; compare that to the limit
0ae670  BRU   br.7.be       0x0ae680            ; within the arena -> proceed
0ae688  LSU   ld            %r3,[%r13]  sel=20  ; reload the cursor
0ae690  ALU1  add           %r6,%r12,%r3        ; advance it by 4*n + 16 bytes
0ae6a0  ALU1  addi          %r4,%r3,16          ; the body, 16 bytes into the block
0ae6a0  LSU   st            [%r13],%r6  sel=28  ; write the advanced cursor
0ae6b0  LSU   st            [%r3],%r11  sel=28  ; the limb count, at the block's start
0ae6b8  LSU   st            [%r5],%r4   sel=28  ; and the body address, at its +12
```

The bound tested at `0x0ae668` is `cursor + n` counted in limbs; the cursor written back at `0x0ae6a0` has advanced by `4n + 16` bytes. Because the check and the advance differ by the four-byte limb and a 16-byte object header, an allocation the check admits moves the cursor about four times as far, and a chosen limb count walks the cursor roughly 166 KB past the 64 KB arena [[`arena-bounds.asm`](arena-bounds.asm)][[`arena-setup.asm`](arena-setup.asm)] — all before the signature is verified. On CMS 4.5.2 a 166,496-byte overflow left a later `seq 1 5` printing `-nan`; on a CMS 4.4.1 platform an unprivileged program then faulted at a fixed address.

Header fields, by offset:

| offset | field | used for |
|---|---|---|
| `+0x00` | magic `0x795b6151` | the head's only check |
| `+0x04` | second header word | nothing; no read of it appears in the image |
| `+0x08` | header length | first hashed word |
| `+0x18` | packed version | nothing; no version compare |
| `+0x38` | `r` limb count `n` | sizes one arena allocation |
| `+0x3c` | `s` limb count | sizes one arena allocation |

The chosen bytes become the *values* of writes to a fixed layout, which collapses translation integrity, over the nine tenths of the image's stores whose destination a static walk could place. The primitive denies service; no control-flow hijack was shown.

## What the cursor reaches

The copy starts at the arena base plus 32 bytes plus four per declared limb
[[`limb-copy.asm`](limb-copy.asm)], so a structure's position past the arena limit is not the
number of container bytes needed to reach it: the array below sits 90,048 bytes past the limit and
155,552 bytes into the copy. Each structure below sits at the same offset past its own build's
limit, `0x1e9a40` on CMS 4.4.0#3 against `0x1f1880` on 4.5.2.

| in the window | 4.4.0#3 | 4.5.2 | past the limit |
|---|---|---|---|
| the scheduler sentinel 513 bucket heads point at | `0x1e9a40` | `0x1f1880` | 0 |
| the array `sch_new_label` indexes by its counter | `0x1e9a8c` | `0x1f18cc` | 76 |
| the 513-entry pointer table, to `0x1eab90` / `0x1f29d0` | `0x1ea38c` | `0x1f21cc` | 2,380 |
| the entry array CMS writes *through* | `0x1ffa00` | `0x207840` | 90,048 |
| the debug channel's poll timeout | — | `0x20efa0` | 120,608 |

The sentinel is offset 0 of a node 513 bucket heads address, which is the shape behind the measured
symptom — a `seq 1 5` printing `-nan` minutes after a 166,496-byte overflow. The entry array is the one
structure here CMS dereferences and then stores through, at five offsets from a loaded entry
[[`entry-array.asm`](entry-array.asm)], and it carries no bulk initializer, so an entry CMS has not written holds whatever is there. The debug
channel's cell is an input to a poll's timing comparison rather than a gate
(the [in-circuit emulator](../ice/README.md) chapter).

Containers up to 95,180 bytes past the limit left the parts they ran on serving, which puts
the sentinel, the pointer table and the entry array inside that span on both builds, and the debug
channel's cell beyond it.

## The unhashed window and the re-read

The hash runs from offset 8 to the signature, so the 8-byte head and the trailing signature bytes are copied into staging without being hashed. The payload is hashed once, then re-read by the copy-and-program path, a check-time/use-time gap; the hash's read is two copy loops at selector 48 ([`vulnerabilities/hash-read.asm`](../vulnerabilities/hash-read.asm)). With no IOMMU, a bus master can rewrite the buffer between the two reads. On a CMS 4.4.1 part an IDE transfer landed about 45 KB into the buffer during a single program call (the [software-DMA](../dma/README.md) chapter). A second region is copied by a worker called with its verify flag cleared, though that path was switched off on every part measured.

## Weaknesses in the scheme

The header compares no version, so a genuine, older, signed image downgrades a part and re-opens every bug a later build fixed, the arena overflow among them.

One DSA-1024 key over SHA-1 covers seven builds across the TM5400 through TM5900 generations and the years 2000 to 2004, never rotated; the TM3200's 3.0.9 image carries a different key of the same shape. [`poc/one-key`](../poc/one-key/README.md) reads the key out of an image.

Each platform gate takes both its mask and its expected value from the attacker's header, so the pair authenticates nothing, and its distinct status codes, returned with no rate limit, leak a part's identity to an unsigned caller [[`platform-gate.asm`](platform-gate.asm)]. [`poc/status-oracle`](../poc/status-oracle/README.md) emits such a header and decodes what comes back, and [`poc/arena-overflow`](../poc/arena-overflow/README.md) builds a container that drives the cursor past the arena.


## Annotated listings

- [`header-checks.asm`](header-checks.asm): Rejects an update file whose header fails any of five tests
- [`platform-gate.asm`](platform-gate.asm): Validates that an update file matches the platform it is applied to
- [`state-gate.asm`](state-gate.asm): Compares three words of platform state against masks and values the file supplies, and returns status 11
- [`arena-bounds.asm`](arena-bounds.asm): Returns the two addresses that bound the allocator's arena
- [`arena-setup.asm`](arena-setup.asm): Writes the arena's base, cursor and limit before the first allocation
- [`allocator.asm`](allocator.asm): Hands out a block of the arena and advances the cursor past it
- [`limb-copy.asm`](limb-copy.asm): Copies the declared number of guest words into the block the allocator returned
- [`entry-array.asm`](entry-array.asm): Loads a pointer out of an array entry and stores to five offsets of what it points at
- [`label-slot-store.asm`](label-slot-store.asm): Stores the low byte of its argument into the slot a counter picks, and writes the counter back one higher

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
