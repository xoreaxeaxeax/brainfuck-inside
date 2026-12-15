# Demos

| demo | description |
|---|---|
| [Multiplication that subtracts](opcode-swap/README.md) | one word aims every `IMUL` at the subtract handler, so `1 * 1`, `2 * 2` and `100 * 100` all print zero |
| [A GenuineIntel i9 at 10 THz](cpu-forgery/README.md) | fourteen words into CMS's `CPUID` tables name the CPU an Intel Core i9 at ten terahertz |
| [A new x86 instruction](../bf/README.md) | one word makes an undefined two-byte opcode a complete Brainfuck interpreter, 274 words of native VLIW code planted from user space |
| [The new instruction under a debugger](bf-gdb/README.md) | the same instruction single-stepped in gdb, one Brainfuck operator per x86 step |
| [Hexdumping the firmware's private memory](cms-dump/README.md) | one word planted before boot removes a range check, and `cpuid` reads any of that memory sixteen bytes at a time, writing nothing |
| [Pi in native VLIW](pi/README.md) | 201 bundles of the native instruction set compute pi in Q28 fixed point and print `3.14159265` out of the serial port, with no x86 instruction executing |

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
