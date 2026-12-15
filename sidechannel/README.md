# Side channels

Guest x86 code runs under the Code Morphing Software (CMS) that translates it. One guest-steered value reaches a CMS table — the LongRun performance level, which indexes a record array — and that index is bounds-checked on hardware. The signature check on a firmware update runs in variable time on operands a guest already holds, and the divide an x86 `DIV` reaches picks a chain of eight, sixteen or thirty-two steps from the width of the operands the guest supplies [[`divide-width.asm`](divide-width.asm)].

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image` — except the LongRun record arithmetic, which that build composes differently and which has no counterpart located there; an opcode the `cms-dis` disassembler has not named prints as its raw 9-bit value in the mnemonic column. [The instruction set](../isa/README.md) defines the rest of the spellings they print: the slot names `ALU0`, `ALU1` and `LSU`, and the `sel=` selector, which names the address space a load or store touches.

## The LongRun readout

LongRun is Transmeta's clock-and-voltage scaling. A guest selects a performance level by `WRMSR 0x8086_8018`, and the level is stored through a pointer CMS loads, where an earlier operation masks it to 31 bits for a reader in the store's group [[`level-store.asm`](level-store.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0xa9c60-0xa9cd8 --no-words
```

```asm
0a9c60  LSU   ld         %r35,[%r34]  ; sel=4  ; the pointer the two stores add to
0a9c68  ALU0  andi_2.c   %sink,%r35,1  ; bit 0 of that word
0a9c70  ALU1  subi       %sink,%r2,7  ; EDX against 7
0a9c80  ALU1  sel.c3     %r27,%r2,7  ; one of EDX and 7
0a9c90  LSU   st         [%r26],%r27  ; sel=12  ; the selected value, to the pointer plus 8
0a9ca8  ALU0  andil      %r34,%r0,0x7fffffff  ; EAX (the requested level) masked to 31 bits
0a9cc0  LSU   st         [%r25],%r0  ; sel=12  ; stored unconditionally, to the pointer plus 4
```

A `RDMSR` of the same register returns two cells four bytes apart in EAX and EDX, the order the register's documented fields put the selected level and the maximum in [[`level-readout.asm`](level-readout.asm)].

A later `RDMSR` reads a field out of a 224-byte record for that level, from a fixed base plus `224 * level`
[`msr/record-arithmetic.asm`](../msr/record-arithmetic.asm):

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x12afc8-0x12afe8   # this one build: see the header
```

```asm
12afc8  ALU1  shli      %r39,%r42,3           ; level * 8
12afd0  ALU0  sub_2     %r38,%r39,%r42        ; level*8 - level = level*7
12afd8  ALU1  shli      %r37,%r38,5           ; * 32  ->  level * 224
12afe0  ALU0  addil     %r43,%r37,0x0022f3f0  ; base + 224 * level
```

## The bound

In CMS 4.3.4, levels 0, 1, 2, 5 and 6 return records (1000 MHz / 1350 mV at level 0 down to 300 MHz / 800 mV at level 6); levels 7 and 8 raise a general-protection fault and leave the stored level unchanged. Levels 3 and 4 were not written. The table's seven entries come from the level count CMS loads beside the store, which reads 6 as the highest level, and the bound is what refuses 7 and 8. The check that rejects an out-of-range level is in the image.

## The timing of the signature check

The signature check runs in variable time: the modular exponentiation adds about 103 ms when it runs, well above the few-millisecond noise of the call around it. Its operands are the hash of the caller's own buffer, the caller's `r` and `s`, and the image's public key, so the time it takes is a function of values the caller already holds.

[Back to the overview](../README.md)

## Annotated listings

- [`level-store.asm`](level-store.asm): Masks the requested performance level to 31 bits and stores a register through a loaded pointer
- [`level-readout.asm`](level-readout.asm): Hands back the stored performance level and the stored maximum as the two registers a read returns
- [`divide-width.asm`](divide-width.asm): Combines the two operands and picks a chain length by comparing them against two width limits

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
