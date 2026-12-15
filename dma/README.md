# Software DMA

The CPU has no DMA engine: a Code Morphing Software (CMS) handler moves the bytes with ordinary native loads and stores, through a dedicated store-DMA operation the image uses at exactly one site. Transmeta's [software-DMA patent](https://patents.google.com/patent/US6668287B1) supplies the mechanism around that handler — a PCI master's request queued in a FIFO in the bus interface, raising a DMA interrupt, or an exception when the request cannot be deferred, and a store-DMA instruction that applies the PCI byte enables directly — and its register list is the closest match in the patent set to this code.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`; the handler's store-DMA opcode is unnamed in the disassembler and prints as a raw 9-bit value (`001100100`). [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; the integer registers `%rNN`, among them `%sink`; and the special registers written `srNN`, which sit in numbered banks.

## The handler

A 14-slot vector table at `0x1863a0` dispatches the bus-interface events, sixteen bytes to a slot [[`event-vectors.asm`](event-vectors.asm)]; slot 2 is the PCI/DMA vector:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1863c0-0x1863d0 --no-words
```

```asm
1863c0  BRU   br.m       module=0,slot=392  ; slot 2 -> the PCI/DMA handler, module 0 slot 392
```

Slot 392 is `0x186fe0`, module 0 starting at the table's first entry, and the
group there loads cell 207 of selector 5, increments it, and stores it back
through selector 13 past four conditional branches
[[`handler-call.asm`](handler-call.asm)]. Two paths below the handler move
words, and which of them runs is decided by comparing the low four bits of
bank-1 `sr9` against seven values [[`event-dispatch.asm`](event-dispatch.asm)].
The first reads guest-physical memory at selector 16 and puts each word into
bank-1 `sr15` [[`read-loop.asm`](read-loop.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1872a0-0x1872c0 --no-words
```

```asm
1872a0  LSU   ld_2       %r57,[%r48]  ; sel=16
1872a0  ALU1  addi       %r48,%r48,4
1872a0  ALU0  sub        %sink,%r56,%r48
1872a0  imm  0x00000000
1872b0  ALU1  wrsr1      sr15,%r57
1872b0  ALU0  addi       %r55,%r55,4
1872b0  BRU   br.ne.m    module=0,slot=480
```

The second takes its datum out of bank-1 `sr13` and stores it with the store-DMA operation [[`write-loop.asm`](write-loop.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x187390-0x1873c0 --no-words
```

```asm
187390  ALU1  011101011  %r0,%r13,0
187398  ALU1  addi       %r57,%r57,4
1873a0  ALU1  rdsr1      %r57,sr13
1873a8  ALU1  rdsr1      %r56,sr9
1873b0  LSU   001100100  [%r52],%r57  ; sel=8
1873b0  ALU1  andi_2.c   %sink,%r56,96
1873b8  ALU0  addi       %r52,%r52,4
1873b8  BRU   br.eq.m    module=0,slot=510
```

Each back-edge closes its own loop: slots 480 and 510 are `0x1872a0` [[`read-loop.asm`](read-loop.asm)] and `0x187390` [[`write-loop.asm`](write-loop.asm)] at eight bytes a slot from the table, and the branch at `0x187340` between the two paths is unconditional, so the loading path does not fall into the storing one [[`read-exit.asm`](read-exit.asm)]. The word the load fetches goes to `sr15` and the word the store writes comes from `sr13`, so neither path hands the other its data. Which path serves which direction of a transfer is not settled by the code: the patent's store-DMA instruction applies the PCI byte enables to a write into memory, which would make the storing path the inbound one.

The store-DMA opcode `0x064` occurs exactly once in the whole image as an LSU operation, at `0x1873b0`; the same nine bits also decode in ALU1, at `0x9c758`, where they are a different operation the renderer prints as bits [[`opcode-064-alu1.asm`](opcode-064-alu1.asm)].

## DMA as a route to CMS memory

The chipset has no IOMMU (the unit that would otherwise restrict which physical addresses a device may reach), so a bus master can address any physical location:

| target region | part and adapter | what landed |
|---|---|---|
| the update buffer, in guest DRAM | HP t5700 (4.4.1), on-board IDE | 45–46 KB per ~521 ms call |
| above the top of memory, CMS-private DRAM | Fujitsu LifeBook, Mach64 | reads all-`0xFF` |

An `O_DIRECT` disk read makes the IDE engine DMA straight into the buffer a `WRMSR` handed CMS, landing in the window between CMS hashing the payload and installing it.

CMS reserves its private DRAM above the top of memory, the highest address it reports to the operating system. A bus master reaches guest DRAM, and in CMS 4.2.6 the reserved range reads `0xFF` to the CPU and to a bus master alike at and above that boundary — measured with the Mach64 engine programmed system-memory-to-frame-buffer, which is a bus-master read of the range.

[Back to the overview](../README.md)

## Annotated listings

- [`event-vectors.asm`](event-vectors.asm): Branches to a different handler from each of fourteen consecutive slots
- [`handler-call.asm`](handler-call.asm): Bumps a guarded counter from the PCI/DMA vector's own target, and calls the handler proper from outside its module
- [`event-dispatch.asm`](event-dispatch.asm): Compares the low four bits of a special register against seven values and branches on each
- [`read-loop.asm`](read-loop.asm): Reads words of a transfer out of guest-physical memory and writes each into a special register
- [`read-exit.asm`](read-exit.asm): Tests the address the loading path advanced and exits to a group above both transfer loops
- [`write-loop.asm`](write-loop.asm): Takes each word from a special register and stores it with the store-DMA operation
- [`opcode-064-alu1.asm`](opcode-064-alu1.asm): The ALU1 operation sharing the store-DMA opcode's nine bits, which no name is carried to

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
