# The new instruction under a debugger

The Code Morphing Software (CMS), the firmware that implements x86 on the CPU, can be made to decode
an undefined opcode as a complete Brainfuck interpreter — the same synthesized instruction as
[`bf/`](../../bf/README.md)'s, here added to a running processor and single-stepped in gdb:

![a Brainfuck program running inside one x86 instruction, stepped in gdb](demo.webp)

The program here sets the step budget to one, so each `bf` runs a single Brainfuck operator
and `ni` walks the program one operator per x86 instruction.

```text
pwndbg> tbreak *0x80483ed
pwndbg> run
pwndbg> ni
pwndbg> ni
 EBX  0x80496a0 tape      ◂— 0
 EDX  0x8048500 prog      ◂— '++++++++[>++++[>...'
*EIP  0x80483f5 main+37   ◂— bf
 ► 0x80483f5 <+37>    bf
pwndbg> ni
 EBX  0x80496a0 tape      ◂— 1
*EDX  0x8048501 prog+1    ◂— '+++++++[>++++[>+...'
*EIP  0x80483f7 main+39   ◂— cmp byte ptr [edx], 0
 ► 0x80483f7 <+39>    cmp    byte ptr [edx], 0
```

One `ni` over the instruction advanced the first tape cell to 1 and the program pointer to its
second operator. With the budget left at zero the same instruction runs the whole program instead,
as done in [`bf/`](../../bf/README.md).

The internal bf handler checks the budget after every bf instruction ([`bf/handler.asm`](../../bf/handler.asm)):

```asm
1b2f48  nop | sub   %sink,%r46,%zero  ; is a step budget set?
1b2f50  nop | br.eq 0x1b2f68          ; no -> fetch the next byte
1b2f58  nop | sub   %sink,%r45,%zero  ; the budget, against zero
1b2f60  nop | br.eq 0x1b3340          ; spent -> done
```

This demo uses `0f 37`; the capture at the top of the overview uses `0f 27`, another encoding undefined
on a Transmeta CPU and sharing the same stock `#UD` raiser `0x00101228`
[[`decoder/ud-handler.asm`](../../decoder/ud-handler.asm)].

The mechanism, the handler and the plant are in [`bf/`](../../bf/README.md).

[Back to the demos](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
