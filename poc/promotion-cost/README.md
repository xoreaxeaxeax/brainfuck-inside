# Timing the translation step

Code Morphing Software (CMS), the firmware that implements x86 on a Transmeta CPU, interprets a block of x86 the first few times it runs and compiles it to native VLIW (very long instruction word) code once the block has run often enough [[`promotion/threshold-test.asm`](../../promotion/threshold-test.asm)]. Both costs are visible to an unprivileged program, with no firmware access at all: fill a page with `inc eax` and a `ret`, enter it through an indirect call, and time every invocation with `rdtsc`. The series shows a plateau, one expensive invocation where the translation is built — the promotion — and a floor well under it, which is where the [performance](../../performance/README.md) chapter's per-instruction figures come from.

```sh
cc -static -O2 -o promotion-cost poc/promotion-cost/promotion-cost.c
./promotion-cost 0x30000000 200
```

`<base>` is a page-aligned user address the program maps itself. A translation is keyed on the guest address, so each of the three pages gets an address of its own and no address is reused.

## The three pages

| page | what it holds |
|---|---|
| `body` | 256 `inc eax` then `ret` |
| `control, ret only` | `ret` alone |
| `control, relocated twin` | the same 256 bytes at another address |

The first three invocations, the peak and the last three are printed, and the summary reports medians, since an interrupt inside a timed call inflates one sample.

## On a Transmeta CPU

On CMS 4.5.2:

```text
body: 256 body byte(s) at 0x30000000, 200 invocation(s) timed
    0          9191   <- first execution, with the first fault
    1          8379
    2          6306
    14      4831035   <- the most expensive invocation after it
    197          63
    198          63
    199          63
    plateau, 1..13           6302 cycles, 24.52 per x86 instruction
    floor after it              63 cycles, 0.25 per x86 instruction
    the step                 100.0x at invocation 14
control, ret only: 0 body byte(s) at 0x30010000, 200 invocation(s) timed
    plateau, 1..11            300 cycles
    floor after it              54 cycles
    the step                   5.6x at invocation 12
control, relocated twin: 256 body byte(s) at 0x30020000, 200 invocation(s) timed
    14      1145316   <- the most expensive invocation after it
    plateau, 1..13           6179 cycles, 24.04 per x86 instruction
    floor after it              68 cycles, 0.26 per x86 instruction
    the step                  90.9x at invocation 14
completed: 200 + 200 + 200 invocation(s) over three pages
```

The `ret`-only page plateaus at 300 cycles against the body's 6,302, and the relocated twin repeats the whole shape at another address — 24.04 cycles per instruction, promoted at the same invocation, a floor of 68.

This part reads 24.52 and 24.04 cycles per interpreted instruction and 0.25 and 0.26 translated, with promotion at the fifteenth invocation on both pages. The promoting invocation itself cost 4,831,035 cycles on one page and 1,145,316 on the other, two byte-identical pages in one run, which is the range the [performance](../../performance/README.md) chapter publishes.

On x86 hardware with no translator the series has no step, and the program prints `NO STEP` instead of a step figure.

## Usage

```text
./promotion-cost <base> [invocations]
```

`<base>` is a page-aligned user address with 192 KiB below `0xc0000000`, so below `0xbffd0000`, and `[invocations]` defaults to 200 with a minimum of eight; each is refused rather than clamped. Every page it times is its own anonymous mapping, so it needs no privilege and no change to the firmware. Setting the promotion threshold is [`tools/promotion-bound`](../../tools/README.md#promotion-bound)'s job and takes ring 0.

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
