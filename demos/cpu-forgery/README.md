# A GenuineIntel i9 at 10 THz

Making the CPU report itself an Intel Core i9 at ten terahertz:

![CPUID reporting a GenuineIntel i9-9900K at 10 THz](demo.webp)

```
   vendor_id = "GenuineIntel"
   brand = "Intel(R) Core(TM) i9-9900K CPU @ 10.00THz"
```

Using the `CPUID` write primitive, we modify the `CPUID` handlers (again) in the
CMS (Code Morphing Software), to change what the processor reports about itself.

Leaf 0 returns its vendor string from a live entry at CMS `0x191dc0` on the CMS 4.5.2 image this
ran against [[`cpuid/extended-path.asm`](../../cpuid/extended-path.asm)].
Two stores -- `ntel` into `0x191dc8` and `ineI` into `0x191dcc` -- turn
`GenuineTMx86` into `GenuineIntel`.

Patching Transmeta's current-frequency leaf takes some extra work, because CMS
maintains that entry as live state and rewrites it on the very `cpuid` that
reads it: the leaf handler ([`cpuid/handler.asm`](../../cpuid/handler.asm))
calls the refill before it reads the record, and both of the refill's exits
write all four words [[`frequency-refill.asm`](frequency-refill.asm)]. A planted
figure holds once the refill's branch is replaced with a jump to its return.

[`cms-patch`](../../tools/README.md#cms-patch) derives the vendor-string stores from an image you
supply:

```sh
$ python3 tools/cms-patch cms.image --patch intel
```

## Annotated listings

- [`frequency-refill.asm`](frequency-refill.asm): Fills the four words of one CPUID record, or zeroes all four when bit 0 of an OEM-table field is clear

[Back to the demos](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
