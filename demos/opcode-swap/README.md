# Multiplication that subtracts

A C program — [`demo.c`](demo.c) — compiled on the platform's 2009 toolchain with
`gcc demo.c -o demo -static`, prints zero for every multiplication:

![a C program printing zero for 1 * 1, 2 * 2 and 100 * 100](demo.webp)

```
1 * 1 = 0
2 * 2 = 0
100 * 100 = 0
```

The same binary prints `1`, `4` and `10000` when the word goes back.

x86 on the CPU is implemented by the Code Morphing Software (CMS), whose interpreter
dispatches each opcode through a table of handler addresses in CMS's private memory.
The interpreter's two-byte opcode table holds `IMUL r32,r/m32` at `0f af`.
Using the `cpuid` read/write primitive, we modify the pointer for the `IMUL`
handler to redirect it to `SUB r32,r/m32`, which turns every multiply into a
subtract, so `n * n` evaluates as `n - n` [[`subtract-handler.asm`](subtract-handler.asm)].

[`cms-patch`](../../tools/README.md#cms-patch) derives the word and the address from an image you
supply : bits 1:0 decide how the ModRM byte is consumed
([`decoder/modrm-byte.asm`](../../decoder/modrm-byte.asm)), and bit 2 is set on
exactly the opcode bytes a `lock` prefix may precede, so a pair differing there
changes whether the patched opcode faults under `lock`:

```sh
$ python3 tools/cms-patch cms.image --patch opcode-swap
```

The platform keeps running through the rewiring because code already promoted to a native
translation no longer reaches the interpreter's table — CMS
[`promotion/`](../../promotion/README.md).

## Annotated listings

- [`subtract-handler.asm`](subtract-handler.asm): Folds the subtract's constant together with the ModRM register fields and writes the result to a special register

[Back to the demos](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
