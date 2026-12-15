# Performance

Interpreted x86 on a Transmeta CPU costs about 24 native cycles per instruction; once the Code Morphing Software (CMS) — the firmware that implements x86 — translates a block to native VLIW, the same work costs about 0.25, roughly a hundred times less. A block pays a translation on the execution that promotes it. At five of eight fresh addresses it paid twice, promoting around the fifteenth execution and again at the twenty-eighth or twenty-ninth, with an intermediate speed between the two. The one-byte promotion threshold decides when the crossover happens and can hold the whole machine on the slow path.

The numbers below were timed with `rdtsc` on a Crusoe TM5900 (CMS 4.5.2).

## Interpret versus translate

A page of 256 `inc eax` ending in a `ret`, entered by an indirect call, costs about 6,200 cycles per invocation while it is interpreted — 24 cycles for each of its 257 instructions. The invocation that promotes the block to native code costs 1.1 to 4.8 million cycles, the translation built in line: two byte-identical pages in one run spanned that whole range. From the next invocation on, the block runs at about 64 cycles, 0.25 for each x86 instruction. [`poc/promotion-cost`](../poc/promotion-cost/README.md) reproduces both per-instruction figures, and the [promotion](../promotion/README.md) chapter plots one such run: a flat interpreted plateau, a single spike, then a translated floor nearly a hundred times lower.

## The threshold

The one-byte promotion threshold sets how many interpreted executions a block runs before it is translated [[`promotion/threshold-test.asm`](../promotion/threshold-test.asm)] — `0x00191f58` on CMS 4.5.2 and `0x0018ac30` on 4.4.0#3. Writing it, which takes the read/write primitive (see the [overview](../README.md)), moves the onset and, past the counter's six-bit ceiling, removes translation entirely:

| threshold byte | first promotion at | interpreted plateau | translated plateau |
|---|---|---|---|
| `0x0f` (stock) | 15 | ~6,200 cycles | ~64 cycles |
| `0x3f` | 63 | ~6,300 cycles | ~64 cycles |
| `0xff` | never | ~6,190 cycles | — |

At `0xff` two fresh blocks each stayed at the interpreted plateau for every one of 200 invocations, with no translation spike and no fast state; a restore to `0x0f` promoted them at the 15th. Held interpreted this way the same 257 instructions cost about 97 times what the translated copy costs, and one write reverses it.

## Why it matters

A patch to the interpreter's opcode table lapses when the block promotes, around its fifteenth execution. Raising the threshold to `0xff` keeps every block interpreted and the patch live, at the hundred-fold cost above; a site that calls the [new instruction](../bf/README.md) once needs no such hold, since its block never reaches a fifteenth execution; a loop over it does, for the same reason any interpreter patch does.

## LongRun

The clock is not fixed: LongRun scales it down to save power and reports the current operating point through `CPUID`, which on the timed part, a Crusoe TM5900 at CMS 4.5.2, read 533 MHz at 1050 mV idle and 800 MHz at 1250 mV loaded. The figures here are cycle counts, so the interpret-to-translate ratio holds across operating points.

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
