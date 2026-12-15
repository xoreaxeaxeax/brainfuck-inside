# Promotion

The Code Morphing Software (CMS) interprets an x86 block until it is hot, then translates it into native VLIW held in a translation cache; for an undefined opcode the interpreter's table is then not consulted for that block, and for a defined one it may still be — measured both ways on two defined opcodes. "Hot" is a per-target execution count compared against a one-byte threshold.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`. [The instruction set](../isa/README.md) defines the spellings they print: the slot names `ALU0`, `ALU1`, `LSU` and `BRU`; the `sel=` selector, which names the address space a load or store touches; and the integer registers `%rNN`, among them `%zero` and `%sink`.

## The promotion test

The interpreter's branch handlers — JMP, CALL, RET and the Jcc family — converge on one test. It folds a value computed from the branch target into a 32 KB count array, reads that target's count, increments it, and compares it to the threshold byte [[`threshold-test.asm`](threshold-test.asm)][[`target-count.asm`](target-count.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x101050-0x101098
```

```asm
101050  ALU1  shli  %r45,%r40,17           ; fold the target value...
101058  ALU1  add   %r60,%r40,%r45         ; ...with itself shifted...
101060  ALU1  shri  %r59,%r60,17           ; ...into a 15-bit index
101068  ALU0  addil %r40,%r59,0x00263980   ; the 32 KB count array
101070  ALU0  addil %r41,%zero,0x00191f58  ; the threshold byte
101078  LSU   ld.b  %r43,[%r40] sel=4      ; this target's count
101080  LSU   ld.b  %r38,[%r41] sel=4      ; the threshold
101080  ALU1  andi  %r42,%r43,63           ; the count is six bits wide
101088  ALU1  addi  %r44,%r42,1            ; count + 1
101090  ALU0  sub   %sink,%r44,%r38        ; equals the threshold?
101090  BRU   br.ne 0x100f70               ; no -> keep interpreting
```

A call sits between the target's linear address and the fold, so what is folded is the register that call returns; the [decoder](../decoder/README.md) chapter shows the sequence.

## The one-byte threshold

The threshold is a single byte, `15`, at `0x00191f58` in 4.5.2 and `0x0018ac30` in 4.4.0#3. It is
data rather than code, so the word dump reads it — the third word of the line below, whose low byte
is the threshold:

```sh
$ python3 tools/cms-dis cms-4.5.2.image --words 0x191f58-0x191f5c
```

```text
191f50: 00000001 00000000 0000000f 00000064
```

The count is masked to six bits (`andi %r42,%r43,63`) and the comparison is against count + 1, which tops out at 64, so a higher threshold is never reached and the block never promotes.

A clamp is what holds the count there: 63 stands in place of anything higher, the two bits above the count go back beside it, and the byte is written to the cell it was read from [[`threshold-test.asm`](threshold-test.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x1010d0-0x1010f8 --no-words
```

```asm
  loc_1010d0:   ; xrefs: 1010a0
1010d0  ALU1  subi       %sink,%r44,63
1010d8  ALU0  and_f1     %r41,%r43,{lo8=0xc0}
1010d8  ALU1  sel.c3     %r42,%r44,63
1010e0  ALU1  or.b       %r39,%r41,%r42
1010f0  LSU   st.b       [%r40],%r39  ; sel=12
```

## On hardware

Writing that byte moves the onset; [`tools/promotion-bound`](../tools/README.md#promotion-bound) reads and sets it through one `CPUID` per call, so what it needs is a part whose leaf handler already carries the store patch and not ring 0. On a Transmeta CPU running CMS 4.5.2, `0x3f` put the first promotion at 63 executions and a second at 118; restored to `0x0f`, the first came at 15. Set to `0xff` — above the counter's six-bit ceiling — two fresh blocks ran 200 invocations each with no invocation costing over 100,000 cycles, so neither promoted.

## Watching a block promote

Timed with `rdtsc` at the stock threshold, one block runs interpreted at about 6,600 cycles for its first 14 invocations. At invocation 15 on this base it pays a translation cost of roughly 1.3 million cycles — 15 at twelve of twenty block base addresses, with 10, 11, 13 and 14 at the rest. From then on it runs the compiled copy at 69 to 73 cycles, nearly a hundred times faster.

![Cycles per invocation of one block on a Crusoe TM5900: a flat interpreted plateau near 6,600 cycles through invocation 14, a 1.3-million-cycle spike at invocation 15, then a translated plateau near 75 cycles](promotion-cliff.svg)

The cost lands on the execution the threshold byte selects. This is a single run on CMS 4.5.2, and the threshold-move figures come from a second platform of the same model and build.

## What it means for a patch

An interpreter-table patch governs only a block's first dozen-or-so executions; the translated copy then bypasses the interpreter. The exception is measured at one opcode: a patched entry for `0f 77` was honored on all 120 executions of a promoted block, with the planted code writing the output byte, so the translated form reaches that entry. A one-shot program always shows the patch, and a tight loop heals itself mid-run unless the byte is raised. Raising the threshold holds everything on the interpreted path, at a cost the [performance](../performance/README.md) chapter measures.

[Back to the overview](../README.md)

## Annotated listings

- [`threshold-test.asm`](threshold-test.asm): Folds a branch target into a 32 KB array, increments that target's byte and compares it to a threshold
- [`target-count.asm`](target-count.asm): Translates a branch target's linear address, then counts the translation into the array the threshold byte governs

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
