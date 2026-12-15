# Hexdumping the firmware's private memory

An ordinary user — no `sudo`, no kernel module — prints the code-morphing layer's own memory, a
region the operating system cannot address [[`isa/selectors.asm`](../../isa/selectors.asm)],
sixteen bytes per `cpuid` [[`cpuid/handler.asm`](../../cpuid/handler.asm)]:

![an unprivileged program hexdumping CMS's private memory](demo.webp)

```
# code morphing software internal memory config
  cpuid 9085f8b8 -> eax=000ea720 ebx=000ea6d8 ecx=000ea6e0 edx=6867694e
18a9f0  20 a7 0e 00 d8 a6 0e 00  e0 a6 0e 00 4e 69 67 68   ...........Nigh
18aa00  74 6d 61 72 65 00 55 6c  74 72 61 20 56 69 6f 6c  tmare.Ultra Viol
```

Each line is one `cpuid`: the address folds into the leaf, and the four words come back in EAX,
EBX, ECX and EDX. The banner above the dump is the leaf that was issued and the registers it
returned.

Reading stores nothing. It rides the read-only form of the
[backdoored `CPUID` primitive](../../README.md#backdooring-a-readwrite-primitive) — a
single word planted before the firmware starts turns the handler's out-of-range branch into a
fall-through, which removes the range check so the handler's index reaches any 16-byte-aligned
address in the firmware's address space, with all four words of each line returned live. That word
is one branch: the group that rejects a leaf above the top of the range now falls through to the
test below it ([`cpuid/patches.asm`](../../cpuid/patches.asm)):

```asm
0a8450  BRU   ae0150ac  br.nbe     0x0a8560   ; stock: a leaf above the top is rejected
0a8450  BRU   8001508b  br         0x0a8458   ; planted: the same group falls through instead
```

[`cms-mem.c`](../../tools/README.md#cms-memc), compiled on the part, walks a range through it:

```sh
$ ./cms-mem 0x18a9f0 --count 64
```

The demo illustrates dumping various interesting sections of CPU-private memory:
DOOM difficulty names, diagnostic strings, the in-circuit emulator's enable bit,
and the signing key's `bignum_one` beside `dsa_verify`.

The form of the same primitive that stores is [the CPU forgery](../cpu-forgery/README.md).

[Back to the demos](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
