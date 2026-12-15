# CPU hardware

Under the x86 interface a Transmeta CPU is a VLIW (very long instruction word) core with no x86 decoder in silicon. `CPUID`, the model-specific registers, the x86 page tables, System Management Mode, and even the bus-0 device-0 north bridge are all Code Morphing Software (CMS), the firmware that translates x86 into the core's native code. What the silicon itself provides is the VLIW core and its register file, the caches and a software-filled TLB, the x86 segment state held in special registers, and a slice of DRAM CMS reserves and hides from the operating system.

The word dump below is from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`. Each row's mechanism sits in the chapter it links, which is where the listing for it is.

## The register file

Transmeta's documentation describes 64 integer and 32 floating-point registers backed by 160 physical registers, with shadow copies of the low registers. A translated block runs against the working copies and either commits its results to the shadows at a bundle boundary — a bundle is one of the core's instruction words — or rolls back to them on a fault, so the translator can reorder and speculate freely and still present precise x86 state when something traps. The high registers have no shadow and survive a rollback; `%r63` reads as zero and `%r62` discards. The shadow-and-working-register design is Transmeta's [US6031992A](https://patents.google.com/patent/US6031992A).

`%r8` through `%r34` hold while a decoded instruction's handler runs; `%r47`, `%r62` and `%r63` are
architectural, and `%r10` through `%r15` carry the six segment bases across handlers — the SMM
save and restore pair writes each one from its own slot in the state-save map. A register absent
from the table has no role established here.

| register | description |
|---|---|
| `%r0` | [EAX](../decoder/README.md#guest-registers-and-memory) |
| `%r1` | [ECX](../decoder/README.md#guest-registers-and-memory) |
| `%r2` | [EDX](../decoder/README.md#guest-registers-and-memory) |
| `%r3` | [EBX](../decoder/README.md#guest-registers-and-memory) |
| `%r4` | [ESP](../decoder/README.md#guest-registers-and-memory) |
| `%r5` | [EBP](../decoder/README.md#guest-registers-and-memory) |
| `%r6` | [ESI](../decoder/README.md#guest-registers-and-memory) |
| `%r7` | [EDI](../decoder/README.md#guest-registers-and-memory) |
| `%r8` | [guest EIP](../decoder/README.md) |
| `%r10` | [ES base](../bf/README.md) |
| `%r11` | [CS base](../decoder/README.md) |
| `%r12` | SS base |
| `%r13` | DS base |
| `%r14` | FS base |
| `%r15` | GS base |
| `%r22` | string delta |
| `%r24` | [EIP cursor](../decoder/README.md) |
| `%r25` | [the active segment's base](../bf/README.md) |
| `%r26` | segment index |
| `%r29` | prefix mask |
| `%r30` | [handler-table row](../decoder/README.md) |
| `%r34` | [fetch address](../decoder/README.md) |
| `%r47` | [stack pointer](../tools/README.md#cms-dis) |
| `%r59` | `%acpc` in the firmware's own pool |
| `%r62` | [discard](../tools/README.md#cms-dis) |
| `%r63` | [zero](../tools/README.md#cms-dis) |

Special registers sit in four banks of 64, and bank 0 holds the x86 context. The firmware carries
its own names for 24 of them.

| register | description |
|---|---|
| `sr0` | EFLAGS, working copy |
| `sr1` | EFLAGS, architectural copy |
| `sr8` | [PCI status](#the-on-die-north-bridge) |
| `sr16` | [ES selector](../isa/README.md) |
| `sr17` | [CS selector](../isa/README.md) |
| `sr18` | [SS selector](../isa/README.md) |
| `sr19` | [DS selector](../isa/README.md) |
| `sr20` | [FS selector](../isa/README.md) |
| `sr21` | [GS selector](../isa/README.md) |
| `sr22` | the GDTR entry's selector slot, written zero |
| `sr23` | [LDTR selector](../isa/README.md) |
| `sr24` | [ES limit](../isa/README.md) |
| `sr25` | [CS limit](../isa/README.md) |
| `sr26` | [SS limit](../isa/README.md) |
| `sr27` | [DS limit](../isa/README.md) |
| `sr28` | [FS limit](../isa/README.md) |
| `sr29` | [GS limit](../isa/README.md) |
| `sr30` | [GDTR limit](../isa/README.md) |
| `sr31` | [LDTR limit](../isa/README.md) |
| `sr32` | `%fl_stack_eip` in the firmware's own pool |
| `sr33` | [context word, CPL in bits 30-31](../isa/README.md) |
| `sr35` | fault EIP |
| `sr58` | [link register](../decoder/README.md) |
| `sr59` | faulting-from address |
| `sr16` (bank 1) | ES descriptor attributes |
| `sr17` (bank 1) | CS descriptor attributes |
| `sr18` (bank 1) | SS descriptor attributes |
| `sr19` (bank 1) | DS descriptor attributes |
| `sr20` (bank 1) | FS descriptor attributes |
| `sr21` (bank 1) | GS descriptor attributes |
| `sr23` (bank 1) | LDTR descriptor attributes |
| `sr30` (bank 1) | GDTR base |
| `sr31` (bank 1) | LDTR base |
| `sr60` (bank 1) | the module loader streams 8-byte bundles into it — read off the loader's code, with no bank-1 write shown to take effect |
| `sr61` (bank 1) | as `sr60` |
| `sr0` (bank 3) | operation descriptor |


## Caches and the TLB

| structure | geometry | parts |
|---|---|---|
| L1 data | 64 KB, 16-way, 32 B lines | TM5700, TM5800, TM5900 |
| L1 data | 64 KB, 8-way, 32 B lines | TM8000 |
| L1 data | 32 KB, 8-way, 32 B lines | TM3200 |
| L1 instruction | 64 KB, 8-way, 64 B lines | every part held but the TM8000 |
| L1 instruction | 128 KB, 4-way, 64 B lines | TM8000 |
| L2 | 1 MB, 4-way, 128 B lines | TM8000 |
| L2 | 512 KB, 4-way, 128 B lines | TM5800, TM5900 |
| L2 | 256 KB, 4-way, 128 B lines | TM5700 |
| L2 | none reported | TM3200 |
| TLB | 256 entries, 4-way, 4 KiB pages only | every part held |

One TLB serves both streams and the `CPUID` leaf reports it twice, as an instruction and a data array of the same geometry, so adding the two halves of its `ebx` double-counts one structure. Those entry fields read `0xff` rather than 256 because they are eight bits wide; the count is the vendor's, from a block diagram printing `TLB (256 Entries)` and the [Microprocessor Report](../references/README.md) figures for the TM3120 and TM5400.

The level-1 and TLB words are constants in the CMS image's own `CPUID` table, so they are CMS's report of the cache; the level-2 word is supplied at run time, which is why it differs across parts that share an image. `CPUID 8000_0005` reads its four words straight out of the image:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x191e50-0x191e60
```

```text
191e50: 00000000 04ff04ff 40100120 40080140   ; CPUID 8000_0005: reserved, TLBs, L1 data, L1 instruction
```

Address translation runs over one unified 256-entry, 4-way, 4 KiB-only TLB that software fills; a miss traps into CMS, which walks the guest page tables and installs the entry (the [paging](../paging/README.md) chapter).

On hardware, the data cache is write-back and is not snooped across the boundary between guest memory and the window CMS uses to reach its own memory: a guest store is invisible through that window until the line is evicted, and waiting does not do it. Three hundred milliseconds of polling published nothing; a 1 MiB guest-side walk published every row within 15 to 28 microseconds. Evict, then read back. And CMS's instruction fetch is not coherent with a data write to the same address — the running core does not see a patched instruction until the writing thread has retired enough work.

## x86 segment state

The x86 segment registers live in the special-register file as eight descriptor-cache entries: the six segments — ES, CS, SS, DS, FS, GS — then the GDTR and the LDTR. Entry *k* holds its selector in bank-0 `sr16+k` [[`segment-selectors.asm`](segment-selectors.asm)], its descriptor attribute word in bank-1 `sr16+k` and its limit in bank-0 `sr24+k`; the six segment bases are general registers `%r10` through `%r15`, and the GDTR's and LDTR's bases are bank-1 `sr30` and `sr31` [[`gdtr-entry-save.asm`](gdtr-entry-save.asm)].

Each of x86's six segment-override prefixes is a single opcode byte and the interpreter's handler table is indexed by that byte, so x86 names the handler; the handler stores its segment index and copies that segment's base register into the one an access will add. And the SMM state-save map, a layout the vendor documents offset for offset, gives every entry a limit, a base and an access-rights slot, which CMS saves from and restores into those same registers [[`segment-attribute.asm`](segment-attribute.asm)].

The current privilege level is two bits of a flags special register, taken from the CS selector. For a guest linear memory access the segment base is added in software before the load or store.

## The reserved DRAM and the top of memory

CMS keeps a slice of DRAM — 16 MB on most parts, 24 MB on the TM5900 appliance and the Compaq TC1000 — at the top of installed DRAM for its resident image, and lowers the top of memory it reports so the operating system never maps it.

### Configuration reads

Configuration writes to that top-of-memory value are ignored, because it is computed rather than stored: the read handler shifts a CMS-internal word down sixteen into 64 KiB units and writes it into the shadow at both `+0x48` and `+0x4a` [[`boundary-readback.asm`](boundary-readback.asm)]. The reservation size at `+0x4c` is recomputed from a second internal word the same way, beside a ceiling at `+0x4e` that takes the smaller of `0x04100000` and a third word and, where the boundary plus the size equals that third word, a megabyte under the sum [[`reservation-readback.asm`](reservation-readback.asm)].

### Moving the reservation

It moves only through a separate read/write reservation register, reversibly, down to a floor set in the OEM table [[`reservation-floor.asm`](reservation-floor.asm)]. The write path raises a requested size under that floor, lowers one over the maximum in the upper half of the same configuration dword, and then clears the result's low twenty-two bits and supplies them from the dword the size is already stored in, so the field's low six bits survive the clamp [[`reservation-clamp.asm`](reservation-clamp.asm)]. The clamped value is stored only where it differs from the one the shadow already holds, so a write that changes nothing reaches neither the field nor the recompute [[`reservation-store.asm`](reservation-store.asm)].

### The reserved range on the bus

While the reservation stands, the reserved range answers bus cycles from neither the processor nor a PCI master: a read returns all-ones with a master-abort latched. Shrinking the reservation is the [warm-reset exposure](../reset/README.md); its reach from a bus master is in the [software-DMA](../dma/README.md) chapter. [`poc/tom-shrink`](../poc/tom-shrink/README.md) does the shrink and restores the field.

## The on-die north bridge

Bus 0, device 0 has no separate silicon — CMS answers its configuration space. An `OUT` to the configuration-address port is caught [[`config-address.asm`](config-address.asm)], and the host-bridge functions (the host bridge, the memory controller, a BIOS scratchpad, and on CMS 4.5.2 a fourth function) are served from a shadow table in CMS data, while configuration cycles for every other device go out as real PCI.

The ROM bank-select register is recomposed from a special register on each read, by one of two compositions that bit 7 of the byte already in the shadow selects [[`vulnerabilities/bank-select-read.asm`](../vulnerabilities/bank-select-read.asm)].

Bank-0 `sr8` is the status word the firmware's own name pool calls `%pci_status`, and both CMS and the boot loader spin on its bit 3 before an access leaves the core — in front of an x86 I/O port store [[`pci-status-spin.asm`](pci-status-spin.asm)], and in front of a device-cell write [[`serial/core-spin.asm`](../serial/core-spin.asm)] — the shape the [serial console](../serial/README.md) chapter paces its writes with. A handful of these configuration writes hard-stop the part, recoverable only by a power cycle.

[Back to the overview](../README.md)

## Annotated listings

- [`segment-selectors.asm`](segment-selectors.asm): Reads the segment and descriptor-table selector registers and stores each into the x86 save area
- [`segment-attribute.asm`](segment-attribute.asm): Saves one segment's base, limit and attribute word, each through a select that attribute decides
- [`gdtr-entry-save.asm`](gdtr-entry-save.asm): Reads the four registers of the GDTR's descriptor-cache entry and stores them as one record
- [`pci-status-spin.asm`](pci-status-spin.asm): Reads sr8, waits for bit 3, and stores one byte to an x86 I/O port when it is set
- [`config-address.asm`](config-address.asm): Stores the PCI configuration address a dword write to port 0xcf8 supplies, with the reserved bits cleared
- [`reservation-floor.asm`](reservation-floor.asm): Reads a floor out of the OEM table and selects between it and eight megabytes
- [`reservation-clamp.asm`](reservation-clamp.asm): Clamps the reservation size a guest writes up to a floor and down to a maximum, and takes the field's low six bits from the word already stored
- [`reservation-store.asm`](reservation-store.asm): Stores the clamped reservation size only where it differs from the one the shadow already holds
- [`boundary-readback.asm`](boundary-readback.asm): Recomputes both halves of the top-of-memory configuration dword from an internal word before returning it
- [`reservation-readback.asm`](reservation-readback.asm): Recomputes both halves of the reservation-size configuration dword from three internal words before returning it

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
