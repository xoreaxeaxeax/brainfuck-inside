# The verifier hashes one buffer and the programmer reads it again

Code Morphing Software (CMS) verifies a firmware update by hashing the host's payload buffer and
checking a DSA signature over the digest. The routine that then programs flash reads its source
bytes **again**, and on the update path that read goes to guest memory rather than to a CMS-side
copy — two independent reads of memory the guest owns, with the check between them and nothing
re-validating afterwards. Two reads of guest memory with the check between them are
[the check-time/use-time payload gap](../../vulnerabilities/README.md#check-timeuse-time-payload-gap-critical),
rated critical.

`toctou-window` locates both reads in an image you supply and reports which caller sends the
programmer to guest memory. It opens the image read-only, touches no hardware and sends nothing
anywhere.

[The instruction set](../../isa/README.md) defines the spellings a listing prints: the `sel=`
selector, which names the address space a load or store touches, and the integer registers `%rNN`.

## Running it

```sh
$ python3 poc/toctou-window/toctou-window cms-4.4.0.image
```

```text
  sha1_hash_buffer  0x0ab360  -- hashes the payload buffer
      0x0ab450  ld_2       %r0,[%r11]  ; sel=48     <- reads GUEST memory
      0x0ab4a0  ld_2       %r0,[%r11]  ; sel=48     <- reads GUEST memory
      6 CMS-space (sel=20) load(s) in the same range

  flash_page_program  0x0ac0c0  -- programs one flash page
      0x0ac130  ld_2       %r60,[%r42]  ; sel=48    <- reads GUEST memory
      2 CMS-space (sel=20) load(s) in the same range
```

The programmer's guest read is reached only when its first argument is zero, and the two callers
differ exactly there [[`source-argument.asm`](source-argument.asm)] — the update path against the
[persistent-translation](../../ptt/README.md) (PTT) and erase path:

```text
      the update path          region_program_record's call at 0x0aca70 arg0 = 0  -> the programmer reads GUEST memory
      the PTT and erase path   sub_0ae8d0's call at 0x0aeb70            arg0 = 1  -> the programmer reads CMS memory only
```

## What decides it

Selector 48 is the x86 guest's address space. The tool disassembles each routine with the
published [`cms-dis`](../../tools/cms-dis) and matches on that selector, so a build that moved the
code reports no sites rather than the wrong ones. The argument that chooses between the two
source reads is resolved by walking back from the `call` to the nearest assignment.

The window sits inside a single call rather than between two passes: the hash, the check and the
programmer's re-read are all reached from one `WRMSR`, and the guest buffer is live throughout.
Flash page programming is milliseconds per page, and the update regions captured off five parts —
Crusoe TM5700, TM5800 and TM3200 — run from 296 bytes to 485,572, so a region's last page is read
many milliseconds after its digest was taken.

## On hardware

On CMS 4.4.1#4, driving the IDE controller's
bus master against the verification window, a clobber landing at the window's start changed the
outcome every time, and one landing 93 ms or more in never changed it. The race needs a
bus-master-capable device, and a second platform booting a flash card has none.

Whether the range programmed is byte-identical to the range hashed is open: the programmer's
source cursor and limit both arrive from its caller through a loop nobody has traced, which leaves
three outcomes — the same range, a superset whose extra bytes were never hashed, or a CMS-staged
copy that closes the window entirely.

## Annotated listings

- [`source-argument.asm`](source-argument.asm): Passes zero as the programmer's source-space argument at the update path's call and one at the other

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
