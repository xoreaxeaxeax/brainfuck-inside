# The CPUID primitive

In x86, `cpuid` is a machine instruction that reports information about the
processor. It arranges the processor information in a series of "leaves". The
instruction takes as input a "leaf" number in the `eax` register, and sometimes
a "subleaf" number in `ecx`. When it executes, it reports the leaf information
back to the caller through `eax`, `ebx`, `ecx`, and `edx`. This interface makes
`cpuid` an ideal candidate for installing a CMS backdoor — with a very small
patch to the CPU's `cpuid` logic, the leaf lookup can be made to read/write
private CPU memory from addresses supplied in the input registers, and report
results in the normal `cpuid` output registers.

`cpuid` on a Transmeta CPU is Code Morphing Software (CMS), the firmware that
implements x86: it answers a leaf number by loading four words out of CMS's
private memory, and the leaf decides which words. Changing one or two of the
handler's words turns the instruction into a reader and a writer of that memory,
with the address carried in the leaf and the store value in EBX, callable from
an ordinary unprivileged process.

The addresses below are from CMS 4.5.2 — [build your
own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

## The stock handler

In the normal configuration, one leaf names one address. The handler rebases the
requested leaf, scales it by sixteen, adds the base of a table in CMS memory,
and loads four consecutive words into the registers it returns:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0a8470-0x0a84a8 --no-words
```

```asm
0a8470  ALU0  addil      %r60,%r0,0x7f7a0000       ; EAX rebased: leaf - 0x80860000
0a8478  ALU0  addi       %r25,%r25,-112            ; the table's base, less its header
0a8478  ALU1  shli       %r35,%r60,4               ; 16 bytes per leaf
0a8480  ALU1  add        %r34,%r35,%r25            ; the CMS address this leaf selects

  loc_0a8488:   ; xrefs: 0a8520 0a8550
0a8490  ALU0  addi       %r39,%r34,12              ; the fourth word's address
0a8490  ALU1  addi       %r40,%r34,4               ; the second word's
0a8498  LSU   ld         %r0,[%r34]  ; sel=4       ; -> EAX
0a8498  ALU1  addi       %r38,%r34,8               ; the third word's
0a84a0  LSU   ld         %r3,[%r40]  ; sel=4       ; -> EBX
0a84a0  ALU1  sub        %sink,%r26,%zero
```

So the address a call reads is `[0x0a8420] - 112 + 16 * (EAX - 0x80860000)`, and the four loads are
one per returned register [[`handler.asm`](handler.asm)]. Their cells, and the constants the leaf is
tested against, are where a plant goes:

```sh
$ python3 tools/cms-map cms-4.5.2.image
```

```text
build 4.5.2
  bracket        0x0a8448                                     the imm32 0x80860007, paired with the range base 0x80860000 16 bytes away
  dead_lsu       0x0a84cc 0x0a84ec 0x0a850c 0x0a851c 0x0a852c 0x0a853c 6 nop.lsu words in 0x0a8448-0x0a8530
  other_bases    0x0a8500 0x0a8510                            two molecules sharing the immediate 0x00191e00
  quarter_r0     0x0a849c                                     load 1 of 4 at sel=4, into %r0
  quarter_r1     0x0a84bc                                     load 4 of 4 at sel=4, into %r1
  quarter_r2     0x0a84ac                                     load 3 of 4 at sel=4, into %r2
  quarter_r3     0x0a84a4                                     load 2 of 4 at sel=4, into %r3
  scratch_alu    0x0a8488                                     both ALU slots nop, immediately before the address arithmetic
  vendor_base    0x0a8420                                     addil of 0x00191ee0, the nearest before the quarters
  vendor_leaf0   0x0a8458                                     the range base 0x80860000 of that pair
```

Each field is found by structure, and an image that cannot supply one is an error instead of a
default.

## Changing it

Two tests bracket the leaf, one against the bottom of the vendor range and one against its top,
each with a reject branch [[`handler.asm`](handler.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0a8440-0x0a8468 --no-words
```

```asm
0a8440  ALU0  addi       %r43,%r25,12
0a8440  BRU   br.be      0x0a84f0                  ; the extended path
0a8448  ALU0  subil      %sink,%r0,0x80860007      ; the range top
0a8450  ALU0  addi       %r41,%r25,4
0a8450  BRU   br.nbe     0x0a8560                  ; reject, above the top
0a8458  ALU0  subil      %sink,%r0,0x80860000      ; the range base
0a8460  ALU0  or         %r40,%r25,%zero
0a8460  BRU   br.b       0x0a8560                  ; reject, below the base
```

Using the boot hook, we can patch four words in the handler; `--patches` derives
the four from the image's code [[`patches.asm`](patches.asm)]:

```sh
$ python3 tools/cms-map cms-4.5.2.image --patches
```

```text
build 4.5.2
  cmsread  cell 0x0a8450  0xae0150ac -> 0x8001508b  the range top's reject branch aimed at the range base's own molecule (0x0a8458, which both rejects share as 0x0a8560), an unconditional direct branch, its encoding taken from the 5544 word(s) this image renders as a plain jump
  write    cell 0x0a84a4  0x2500c4a3 -> 0x2447038b  the handler's own store operation, value %r3, address %r34 reaching A = 0 mod 16, selector 28
  read     cell 0x0a849c  0x2500048b -> 0x2500108b  the same load with its selector field moved to 16
  bracket  cell 0x0a8448  0x80860007 -> 0x9085ffff  the measured widened top; the only value here not derived from the image
  store patch by residue, each address register read off the image's own displacement words:
    A =  0 mod 16   0x2447038b   address register %r34
    A =  4 mod 16   0x244703a3   address register %r40
    A =  8 mod 16   0x2447039b   address register %r38
    A = 12 mod 16   0x2447039f   address register %r39
```

Aiming the top's reject branch at the bottom test makes the leaf check fall through, so the four
loads run for any leaf and nothing is stored: one word, and a call reads four words of CMS memory.
The reject that branch leaves behind writes zero into all four of the registers those loads fill,
and the extended leaves are served from a second table base 224 bytes below the vendor path's
[[`extended-path.asm`](extended-path.asm)].

Moving the handler's store operation onto the second load's cell makes the instruction store EBX at
the address the leaf names, and changing the first load's selector — the field that names the
address space it touches — from 4 to 16 makes EAX the word at a raw physical address; each of those
two goes in with the widened top, which is what admits a leaf far enough above the vendor range to
carry an arbitrary address. The store reaches a 16-byte-aligned address as written, and
`--residue N` prints one word per 4-byte offset within the line, each with the address register read
off the handler's displacement words.

The widened top is the one value of the four not taken from the image, and it changes how the
operation beside it renders: the bracket test prints `subil %sink,%r0,0x80860007` against a stock
image and `subil %sink,%r0,0x9085ffff` once the constant is in place, because a long immediate
resolves out of the bundle it sits in. Builds differ in what they can supply — 4.4.0#3 has no store
operation in the window before its bracket, so the same command prints three of the four words and
`write NOT DERIVED: no store in the handler to take the store operation from`.

## Arming it

The words go in before CMS executes, over stage four's final `ret` at the native address
`A = 0x052950` ([boot chain](../boot/README.md#the-deepest-hook)).
[`cms-plant`](../tools/README.md#cms-plant) composes the blocks that carry them:

```sh
python3 tools/cms-plant blocks --image cms.image \
    --loader loader.bin --hook 0x052950 \
    --patch write > blocks.manifest
```

Delivering that manifest to a part and resetting into it is the
[warm-reset route](../reset/README.md). One reboot arms one form: the store and the raw-physical
read are mutually exclusive, since each takes the bracket for itself. A planted word lives in CMS's
resident image in RAM, which stage 4 and the unpacker stub rebuild on every boot, so the platform answers
`cpuid` that way until the next reboot.

## Driving it

The address travels in the leaf, so a CMS address `A` becomes the leaf
`0x80860000 + (A - floor) / stride` — on a stock handler the floor is the table base less 112
and the stride is 16, and `cms-map` prints that base as `vendor_base`. At that stride a leaf
names one address in four and none at all below the floor. Two further planted words set the
floor to 0 and the stride to 4, after which the leaf is `0x80860000 + (A >> 2)` and every
4-aligned address is reachable [[`patches.asm`](patches.asm)]; `cms-mem` takes that form as `--floor 0 --stride 4`, and the two
examples below use it.

Reading the `0f 37` decode-table entry at CMS `0x18e5d0` is then one instruction from user space:

```asm
; read CMS 0x18e5d0  ->  leaf = 0x80860000 + (0x18e5d0 >> 2) = 0x808c3974
    mov   eax, 0x808c3974
    cpuid                      ; 0f a2
    ; eax = [0x18e5d0], ebx = [0x18e5d4], ecx = [0x18e5d8], edx = [0x18e5dc]
```

```asm
; write CMS 0x18e5d0  <-  0x001b2f00
    mov   eax, 0x808c3974      ; address 0x18e5d0, as above
    mov   ebx, 0x001b2f00      ; the word to store
    cpuid                      ; 0f a2  ->  [0x18e5d0] = ebx
```

[`cms-mem.c`](../tools/README.md#cms-memc) runs on the part, one `cpuid` per call;
[`cms-mem.sh`](../tools/README.md#cms-memsh) drives a part over a connection and keeps the value
passed and the value expected separate on a write; and [`cms-rw`](../tools/README.md#cms-rw) takes a
file of operations and returns a verdict with an exit status. A decode-table entry pointed at four
zero words stops the core, which is the hazard a planted address carries.

[`demos/cms-dump/`](../demos/cms-dump/README.md) hexdumps CMS's private memory this way from an
unprivileged process, and [`bf/`](../bf/README.md) plants a whole instruction handler through the
same channel.

## Annotated listings

- [`handler.asm`](handler.asm): Reads four words of CMS memory into the registers a guest `cpuid` returns
- [`patches.asm`](patches.asm): The words a plant changes, beside the words they replace
- [`extended-path.asm`](extended-path.asm): Serves the extended leaf range from a second table base, and zeroes all four registers on a reject

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
