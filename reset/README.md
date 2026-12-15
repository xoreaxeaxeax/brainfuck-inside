# Warm reset

The Transmeta CPU runs its x86 operating system as a guest on a firmware layer, the Code Morphing Software (CMS), which translates x86 into the CPU's own native instructions. CMS reserves the top of guest RAM for its resident image and hides that range from the operating system. One reversible north-bridge configuration write shrinks the reservation, turning the part of it that holds CMS's warm-boot resume descriptor into ordinary guest DRAM. The native boot loader reads a resume address out of that descriptor and branches to it with no range check, so a guest that writes the descriptor chooses where the loader goes next.

Listings are from the boot ROM of a CMS 4.5.2 platform. [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; the integer registers `%rNN`, among them `%zero` and `%sink`; and the special registers written `srNN`.

## The hidden reservation

The north-bridge device at `00:00.0` holds CMS's reservation size in a 16-bit configuration field at
offset `0x4c`, counted in 64 KiB units. The shipped value is a platform's, not a build's: 24 MiB on
a Blue Coat SG210 appliance, where the [system-management mode](../smm/README.md) chapter's own
fence shows 16 MiB on an HP t5710 at the same CMS 4.5.2. On the appliance:

| field value | reservation | top of memory | what becomes guest DRAM |
|---|---|---|---|
| `0x0180` (shipped) | 24 MiB, `0x3e800000`–`0x40000000` | `0x3e800000` | — |
| `0x0080` | 8 MiB, `0x3f800000`–`0x40000000` | `0x3f800000` | `0x3e800000`–`0x3f800000`, 16 MiB |

The reserved range is absent from the memory map the operating system is handed.

## Exposing it

The range the shrink exposes is absent from `/proc/iomem`, which is what lets a Linux guest map it through `/dev/mem`.

The field returns to `0x0180` at every boot, so the shrink is a staging step taken before a warm reset and the payload the reset runs sees the shipped geometry. [`poc/tom-shrink`](../poc/tom-shrink/README.md) moves the field, samples the band and puts it back, and `--hold` leaves the range addressable for the step that follows.

## The resume descriptor

The loader looks for a resume request at guest address `0x400` of its own region (physical `0x3e900400` at shipped geometry), where it matches a 128-bit magic [[`resume-check.asm`](resume-check.asm)] before trusting anything else in the descriptor. The loader runs in place out of the top 64 KiB of boot-ROM bank 0 — bytes `0x70000`–`0x80000` of the 512 KiB bank — at native base `0x3ff0000`; carve that window from your bank-0 dump as `loader.bin`:

```sh
$ python3 tools/bootchain loader.bin --stage loader --range 0x3ff2060-0x3ff20f0
```

```asm
3ff2060  ALU0  oril  %r48,%zero,0x00000400  ; the resume descriptor, at 0x400
3ff2070  LSU   ld    %r44,[%r48] sel=20     ; descriptor word 0
3ff2078  ALU0  subil %sink,%r44,0xce4907ed  ; magic word 0 ?
3ff2080  BRU   br.ne 0x3ff21c0              ; mismatch -> cold-boot path
3ff2090  ALU0  subil %sink,%r46,0x4f3eca44  ; magic word 1 ?
3ff20a0  BRU   br.ne 0x3ff21c0
3ff20a8  ALU0  subil %sink,%r40,0x6d446f31  ; magic word 2 ?
3ff20b0  BRU   br.ne 0x3ff21c0
3ff20d0  ALU0  subil %sink,%r48,0x12eb5b6d  ; magic word 3 ?
3ff20d8  ALU1  sel.c2 %r42,%r44,%zero       ; word 3's answer, 1 on a match
3ff20e0  ALU0  sub   %sink,%r42,%zero       ; that answer tested, with only the condition kept
3ff20e8  BRU   br.ne 0x3ff21e0              ; all four matching -> the resume path
```

| offset | size | contents |
|---|---|---|
| `0x00` (`0x400`) | 4 bytes | magic word 0, `ce4907ed` |
| `0x04` (`0x404`) | 4 bytes | magic word 1, `4f3eca44` |
| `0x08` (`0x408`) | 4 bytes | magic word 2, `6d446f31` |
| `0x0c` (`0x40c`) | 4 bytes | magic word 3, `12eb5b6d` |
| `0x10` (`0x410`) | 4 bytes | flags; bits 0, 1 and 2 are read, and CMS's own suspend builder writes the constant `7` |
| `0x14` (`0x414`) | 4 bytes | resume address |

Each offset is relative to the descriptor, with the loader's region address beside it. Any mismatch takes the cold-boot path, and all four matching reaches the resume path through a block no mismatch enters: there the flags word is reloaded and, with bit 0 set, four stores of zero walk `0x400` through `0x40c` and erase the magic the loader has just accepted [[`magic-erase.asm`](magic-erase.asm)], so a descriptor carrying the `7` above is consumed and the reset after it is cold.

On a CMS 4.5.2 part a payload the loader resumed into read the magic's first word back as `00000000`; the run before it, on the previous boot, read a nonce planted at `+0x18` back intact, which is what says the region was not cleared wholesale.

A mismatch on words 0, 1 or 2 arrives two groups above that block's own entry with a register at zero and leaves before the flags word is read. [`poc/resume-plant`](../poc/resume-plant/README.md) reads those six fields, plants the magic with a chosen resume address, and carries the one-bit magic mismatch as its control.

## The unchecked branch

The resume address is loaded from the descriptor at offset `0x14` [[`resume-address.asm`](resume-address.asm)] and lands in a 160-byte hand-off routine the loader copies to `0x50000` and runs. The only test applied to it before the branch is whether it is zero [[`trampoline.asm`](trampoline.asm)]:

```sh
$ python3 tools/bootchain loader.bin --stage trampoline
```

```asm
050010  BRU   br    0x050020
050020  ALU1  sub   %sink,%r40,%zero  ; the only test on the resume address
050028  BRU   br.eq 0x050040          ; zero -> the cold-boot copy loop
050030  ALU1  wrsr  sr58,%r40         ; the guest-written word becomes the link register
050030  BRU   br    0x057270          ; -> the resume target
050090  BRU   br    0x0506f0          ; into the range the loop just copied
```

`sr58` is the link register, which holds the address a routine returns to. A nonzero resume address is written straight to it and the loader branches to `0x057270` [[`poc/resume-plant/return-pad.asm`](../poc/resume-plant/return-pad.asm)], the first stage of the chain that runs chosen native code; a guest that has written the descriptor's resume-address word has chosen the loader's next branch.

Guest-authored bytes at physical `0x3e957270`, the address the resume branch transfers to, are decoded as a native VLIW (very long instruction word) bundle and run. The branch word's indirect bit and 23-bit target are both honored, and the effect is specific to that 4 KiB page. This is the execution foothold the [boot chain](../boot/README.md) builds on.

## What survives the reset

At loader entry after a warm reset, `sr58` still holds a CMS return address and the arithmetic-flags register `sr1` holds `0x46` — architectural state the warm reset left in place. The link value differs from one reset to the next, consistent with CMS's last return address carried across the warm reset. Every reset measured here is a warm one, so the survival is scoped to that; what a cold power-on leaves in those two registers was not measured.

## Annotated listings

- [`resume-address.asm`](resume-address.asm): Loads the descriptor's resume address and three words beside it
- [`magic-erase.asm`](magic-erase.asm): Zeroes the descriptor's four magic words when one flag bit is set, on the path a full magic match takes
- [`trampoline.asm`](trampoline.asm): Tests the guest-written resume address for zero and branches to it without checking anything else
- [`resume-check.asm`](resume-check.asm): Reads the resume descriptor and matches the magic that gates it

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
