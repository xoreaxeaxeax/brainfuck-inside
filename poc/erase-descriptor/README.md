# The erase destination is in the firmware's own data

Code Morphing Software (CMS) programs and erases the boot flash through a path that verifies no
signature, and the 64 KB sector erase on that path takes its destination from a descriptor table
shipped in the part's firmware data rather than from a constant in the code. One record type in
that table arms the erase, and that record's entries say where it lands. Both halves are rated high:
[the signature-free flash path](../../vulnerabilities/README.md#flash-program-path-with-no-signature-check-high)
and [the unsigned sector-erase descriptor](../../vulnerabilities/README.md#unsigned-sector-erase-descriptor-high).

`erase-descriptor` reads that table out of artifacts you supply and reports whether the erase is
armed and at what address. By default it issues nothing: no MSR is touched, no device is opened and
every input is opened read-only.

`--command` adds the `WRMSR` that reaches the programmer, printed register by register. `--destroy`
**issues it**, after requiring the word `ERASE` to be typed. Read that flag's warning before using
it: the erase takes 64 KB of real flash at the address this platform's table names, no software
path restores it, and one byte taken from `0xFF` to `0xFE` on an HP t5700 stopped that machine
POSTing for good — the repair was the chip off the board.

## Running it

A captured firmware region, or a boot-ROM bank-0 dump, is enough:

```sh
$ python3 poc/erase-descriptor/erase-descriptor region-8004.bin
```

```text
region-8004.bin  (65536 bytes)
  table magic at file offset 0xfe00, first record at +0xc, bank size 512 KiB
  7 record(s), types in order: 0, 1, 2, 3, 4, 6, 0xffff
  type 6 at +0xb0: 1 entry, entry lengths summing 0x10000
  the parser's gate for type 6 := 1   (it selects 1 when the sum is nonzero)
  ARMED: erase [0x170000, 0x180000)   64 KiB, from entry (len 0x10000, x86 0xffff0000, bank 2)
```

With `--rom` and the bank dump covering that extent, it also reads what currently occupies it,
which is what separates an erase that destroys nothing from one that takes a populated block:

```sh
$ python3 poc/erase-descriptor/erase-descriptor region-8004.bin --rom rom-bank2.bin
```

```text
  ARMED: erase [0x170000, 0x180000)   64 KiB, from entry (len 0x10000, x86 0xffff0000, bank 2)
         rom-bank2.bin holds: 512 zero byte(s) then 65024 x 0xff -- erased flash, so the erase has nothing here to destroy
```

A part whose table carries no such record reports the slot as unread rather than as zero:

```text
  6 record(s), types in order: 0, 1, 2, 3, 4, 0xffff
  type 6: ABSENT. The parser never writes the gate on this part and never pre-clears it,
          so the gate is UNREAD here. That is not the same as reading zero.
```

`--part-size` sets the flash part's size, since the bank is a quarter of it: the default 2 MiB
gives a 512 KiB bank, and the 1 MB webpad takes `--part-size 0x100000`.

## What decides it

The table is found by its magic word rather than by an address, and the header's second dword gives
the offset of the first record. A record is a 16-byte header `{u16 type, u16 flags, u32, u32, u32
count}` followed by `count` 12-byte entries, with a record of type `0xFFFF` ending the list. A
type outside the set the parser dispatches stops the walk with a message instead of reporting
whatever the bytes decoded to.

The parser maps a record's type to a slot in an array of gate words and stores a value selected on
whether that record's entry lengths sum to zero — nonzero stores 1, which the erase path reads as
armed. The destination is arithmetic on the entry: the x86 ROM window is one bank wide at the top
of the 32-bit address space, so

```
flash_offset = bank * banksz + (x86_base - (2^32 - banksz))
```

## The command, and firing it

The command dispatcher takes its nibble from `EDX & 0xf0000000`, and nibble `0xE` reaches the flash
programmer with no signature verified
[[`vulnerabilities/flash-route.asm`](../../vulnerabilities/flash-route.asm)]; `EAX` carries the
guest linear address of the record to program. So the whole operation is three register writes and one instruction:

```text
  the command that reaches the programmer, with NO signature verified:
      EDX = 0xe0000000        ; command nibble 0xE
      EAX = 0x001d62dc        ; guest linear address of the record
      WRMSR 0x80868040
```

`--destroy` writes that value to `/dev/cpu/N/msr`, which needs the `msr` module loaded and root,
and `--cpu` picks the core.

The slot's address is not derived here and not printed. The parser's slot pointer moves in both
directions while it walks, so that address is a function of the walk rather than of the type.
[The unsigned sector-erase descriptor](../../vulnerabilities/README.md#unsigned-sector-erase-descriptor-high)
gives the address the erase path reads, and that path reads the slot back and tests it for zero at
two sites [[`gate-read.asm`](gate-read.asm)]. What this decides is the gate's **value**, which is a
function of the type-6 record alone.

## Annotated listings

- [`gate-read.asm`](gate-read.asm): Reads the slot an erase record wrote and tests it for zero at two sites

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
