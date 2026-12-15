# Flash

The firmware lives in a 2 MB parallel NOR flash, four 512 KiB banks selected by the north-bridge `ROMCTL` register. Code Morphing Software (CMS) occupies the lower three quarters and the x86 BIOS the top quarter; the loader checksums six flash ranges at power-on but never re-checks a stage once it is copied into DRAM.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

`ROMCTL` is north-bridge `00:00.0 +0xA1`: bits 2:1 select the bank, bit 0 selects parallel or serial flash, and it resets to `0x06`, which is bank 3. Walking it on a Blue Coat SG210 dumped all four, and banks 0–2 are byte-identical to the vendor CMS image.

| bank | `ROMCTL` | contents |
|---|---|---|
| 0 | `0x00` | native loader, top 64 KiB; CMS copy A; the region descriptor table |
| 1 | `0x02` | CMS copy B |
| 2 | `0x04` | rest of CMS copy B |
| 3 | `0x06` | AMI BIOS dated 11/12/04 on this appliance, with Silicon Image and Intel option ROMs; bank 3's BIOS is per-platform — an HP t5700's holds a Phoenix/Award image from `0x18001e` |

The x86 ROM window is one bank wide, 512 KiB based at `0xFFF80000`, so the processor drives `ROMCTL` to swap which of the four banks appears there during decompression, then parks it at bank 3 for the BIOS. A 512 KB bus-master read from that base returns content across the whole window rather than the uniform `0xFF` an undecoded range gives. The loader's 64 KiB maps at x86 `0xFFFF0000`, which is native `0x3ff0000` after the 26-bit truncation of the branch space.

[The instruction set](../isa/README.md) defines the spellings a listing prints: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; the integer registers `%rNN`, among them `%zero` and `%sink`; and the special registers written `srNN`.

## The flash map

A region record is `(length, x86_base, bank)`, and its byte offset in the part is:

```
flash_offset = bank * banksz + (x86_base - (2^32 - banksz))     banksz = part_size / 4
```

CMS copies A and B are region types 0 and 1; their `WRMSR` descriptors are at `0x237080` and `0x237084`, and the type each site selects is the immediate in `%r41` beside it [[`region-call-sites.asm`](region-call-sites.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0a9090-0x0a9100
```

```asm
0a9090  ALU0  addil %r40,%zero,0x00237084  ; CMS copy B (type 1)
0a9098  ALU0  ori   %r41,%zero,1           ; the region type, in %r41
0a90b0  ALU0  addil %r40,%zero,0x00237080  ; CMS copy A (type 0)
0a90b8  ALU0  or    %r41,%zero,%zero       ; type 0
0a90d0  ALU0  addil %r40,%zero,0x00237088  ; a third descriptor, which the map does not name
0a90d8  ALU0  ori   %r41,%zero,2           ; type 2
0a90f0  ALU0  addil %r40,%zero,0x0023708c  ; a fourth
0a90f8  ALU0  ori   %r41,%zero,3           ; type 3
```

The 2 MB geometry holds on the HP and Compaq parts; the Hitachi webpad is a 1 MB part with a 256 KiB bank. A type-6 record (which aims the unsigned sector erase in the [vulnerabilities catalog](../vulnerabilities/README.md)) exists only on the 2 MB parts and is absent on the 1 MB webpad and the Fujitsu notebook.

## The self-check

Stage 1 of the loader sums six flash ranges at a four-byte stride, each against a stored checksum at the range's end, before any payload runs [[`selfcheck-sum.asm`](selfcheck-sum.asm)][[`selfcheck-verdict.asm`](selfcheck-verdict.asm)][[`selfcheck-chain.asm`](selfcheck-chain.asm)].

| flash range | words | contents |
|---|---|---|
| `+0x0000`–`0x2c84` | 2,849 | loader code |
| `+0x2c88`–`0x2ce8` | 24 | literal pool |
| `+0x2cfc`–`0x2d9c` | 40 | hand-off routine |
| `+0x5414`–`0xa510` | 5,183 | stage-4 source |
| `+0xe000`–`0xe060` | 24 | second pool |
| `+0xec00`–`0xfaa0` | 936 | a 3.7 KB block |

Every sum is taken over flash, on the way past; none covers a stage after it is copied into DRAM [[`stage-install.asm`](stage-install.asm)], and the in-flash CMS copies carry no signature. The one key in the image signs an update container, and [`poc/one-key`](../poc/one-key/README.md) reads it out. A patch into a copied stage is therefore invisible to all six; [the boot chain](../boot/README.md) uses this opening.

## The parts

The boot ROM is a different silicon part per board, each a 2 MB parallel NOR read by its live JEDEC autoselect: a Fujitsu MBM29F160TE on the HP t5700, a Macronix part on the HP t5710, and an AMD AM29LV160DT expected by the SG210's BIOS (not read back). The IBT IB104P appliance is a separate board design, booting from an Atmel AT45DB081A serial DataFlash. A small serial configuration ROM (a Microchip `93LC56B` per the data book) holds the reset-mode bits that decide whether the first instruction comes from flash or the PCI bus.

## Annotated listings

- [`region-call-sites.asm`](region-call-sites.asm): Calls one region routine from four sites, each naming its region type in the operand beside it
- [`selfcheck-sum.asm`](selfcheck-sum.asm): Sums a range of flash at a four-byte stride and compares it against the sum stored at its end
- [`selfcheck-verdict.asm`](selfcheck-verdict.asm): Compares the accumulated sum against the stored one and takes one of two exits
- [`selfcheck-chain.asm`](selfcheck-chain.asm): Sums one flash range and branches from its verdict into the next range's loop
- [`stage-install.asm`](stage-install.asm): Streams a flash region into the module loader's register pair eight bytes at a time, summing as it goes

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
