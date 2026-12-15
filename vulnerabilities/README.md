# Vulnerabilities

The defects found in the Code Morphing Software (CMS), the firmware that implements x86 on a Transmeta CPU, grouped by the interface they sit behind, each a check that is missing or defeatable and reachable from ring 0 or from unprivileged x86 with no primitive already in place. The end-to-end chain that strings several of them into native code execution is in [the warm-reset exposure](../reset/README.md), [the boot chain](../boot/README.md), and [synthesizing a new instruction](../bf/README.md). Severity is where the defect ends if it is driven there.

Listings are from a CMS 4.5.2 image — [build your own](../references/README.md#firmware-images) in place of `cms-4.5.2.image`.

| defect | severity | interface | status | parts/builds |
|---|---|---|---|---|
| [Resume descriptor is trusted](#resume-descriptor-is-trusted-critical) | critical | resume descriptor | actual | 4.5.2 |
| [CMS memory and SMRAM exposed](#cms-memory-and-smram-exposed-by-shrinking-the-reservation-critical) | critical | north bridge | actual | 4.5.2 (CMS region); HP t5710 4.5.2 (SMRAM) |
| [SMM code execution](#smm-code-execution-critical) | critical | north bridge | actual | 4.5.2, on two platforms |
| [Check-time/use-time payload gap](#check-timeuse-time-payload-gap-critical) | critical | update path | actual | 4.4.1 |
| [Pre-authentication arena overflow](#pre-authentication-arena-overflow-high) | high | update path | actual | 4.4.0#3, 4.4.1, 4.5.2 |
| [Flash-program path with no signature check](#flash-program-path-with-no-signature-check-high) | high | flash, via PTT command | actual flaw, exploit static | 4.4.0#3 |
| [Unsigned sector-erase descriptor](#unsigned-sector-erase-descriptor-high) | high | update path | actual flaw, never fired | 4.4.0#3 |
| [SMBASE reloaded from OS-writable memory](#smbase-reloaded-from-os-writable-memory-high) | high | SMM | actual, static | 4.4.0#3, 4.5.2 |
| [Persistent write into SMM handler's segment](#persistent-write-into-the-smm-handlers-segment-high) | high | SMM | actual | 4.5.2, on two platforms |
| [Second region programmed with verification off](#second-region-programmed-with-verification-off-medium) | medium | update path | actual flaw, gated off on both parts read | 4.1.7#3, 4.4.0#3, 4.4.1#4 |
| [Forgeable platform-compat gate and status oracle](#forgeable-platform-compat-gate-and-status-oracle-medium) | medium | update path | actual, pre-auth, repeatable | 4.4.1 |
| [Crafted persistent-translation database loads](#crafted-persistent-translation-database-loads-medium) | medium | PTT | actual load / suspected forgery | 4.3.4, 4.4.0#3 |
| [`RDMSR` branch through a guest-chosen address](#rdmsr-branch-through-a-guest-chosen-address-medium) | medium | MSR surface | actual flaw, no word reaching the guest out of window | 4.4.0#3, 4.4.1#4, TC1000 4.3.4, LifeBook 4.2.6 |
| [Undocumented-MSR memory-safety overruns](#undocumented-msr-memory-safety-overruns-medium) | medium | MSR surface | suspected | 4.4.0#3 |
| [ROM bank-select accepted from x86](#rom-bank-select-accepted-from-x86-medium) | medium | flash, via PCI config | actual | SG210 4.5.2; refused on HP t5710 4.5.2, TC1000 4.3.4 |
| [Relocatable PM_CR2 port](#relocatable-pm_cr2-port-medium) | medium | PM_CR2, via PCI config | actual, hazard | LifeBook 4.2.6, HP t5710 4.5.2, FLORA 3.0.9 |
| [No rollback protection](#no-rollback-protection-medium) | medium | update path | actual | 4.5.2 downgraded to 4.4.1 |
| [No resident-image integrity check](#no-resident-image-integrity-check-medium) | medium | flash, boot loader | actual | SG210 boot ROM |
| [Unchecked signature limb count](#unchecked-signature-limb-count-low) | low | update path | suspected | 4.4.1 |
| [Undocumented north-bridge ROM-decode register](#undocumented-north-bridge-rom-decode-register-low) | low | north bridge | actual on one part | HP t5710 4.5.2 |
| [Never-rotated signing key](#never-rotated-signing-key-low) | low | update path | actual | 4.1.7#3, 4.2.6, 4.3.4, 4.4.0#3, 4.4.1#4, 62.0.1-4.4.0#1, 4.5.2#1 |
| [In-circuit emulator shipped disabled](#in-circuit-emulator-shipped-disabled-low) | low | ICE | — | 3.0.9#1, 4.1.7#3, 4.4.0#3, 4.4.1#4, 62.0.1-4.4.0#1, 4.5.2#1 |

`actual` is shown on hardware or decided by the image's code; `suspected` is read from the image with the impact unmeasured.

| severity | the defect reaches |
|---|---|
| critical | native code execution, or guest reads and writes of CMS's own memory |
| high | corruption inside CMS, or an unsigned write to flash, with no control of where it lands |
| medium | a crossing that needs a precondition unmet on some parts, a hard stop, or firmware state read out |
| low | a design property with no reachable write, or an effect that only positions another defect |

# Firmware update and signature path

## Pre-authentication arena overflow (high)

The DSA verifier allocates and copies the signature's bignum components from limb counts in the update header (`+0x38`, `+0x3c`), which the attacker chooses. The allocator tests the request against the arena as a count of 32-bit limbs and advances the cursor by a count of bytes.

The request reaches the allocator in `%r40`, and two operations one group apart turn it into two
quantities: the comparison takes the limb count as it stands, and the cursor the allocator stores
back takes four times it plus sixteen [[`arena-advance.asm`](arena-advance.asm)]:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0ab258-0x0ab2a8
```

```asm
0ab258  ld             %r36,[%r13] sel=20  ; the arena's cursor
0ab258  scaled_indexi  %r12,%r40,16        ; four times the limb count plus sixteen, the byte quantity
0ab260  ld             %r35,[%r37] sel=20  ; the limit, four bytes past it
0ab260  add            %r34,%r40,%r36      ; the limb count added to that same cursor, unscaled
0ab268  sub_2.c        %sink,%r34,%r35     ; and the unscaled sum against the limit
0ab270  br.7.be        0x0ab280            ; past the failure call at 0x0ab278
0ab288  ld             %r3,[%r13] sel=20   ; the same cursor word the test read
0ab290  add            %r6,%r12,%r3        ; plus the byte quantity
0ab2a0  st             [%r13],%r6 sel=28   ; and back into the cursor
```

The branch answers the compare one group back, and nothing in its own group writes a condition.
`scaled_indexi` is the disassembler's name for an index register times four plus an 8-bit
immediate, and `cms-dis --legend` puts that name among the ones resting on an argument about the
encoding in its slot rather than on a measurement on a live part — so the factor of four is what
the tool reads out of this image and not a factor measured on a part. `%r40` is the allocator's
argument and nothing in this window says where it came from: the call site at `0x0ad190` loads two
words out of its own frame at `+0x38` and `+0x3c`, through selector 20 and so from CMS's own
memory, and the component routine at `0x0ab4d0` moves each of them into the allocator's argument
and writes neither again [[`limb-count-uses.asm`](limb-count-uses.asm)]. Those two offsets are
where the update container's header declares its `r` and `s` limb counts, so what the frame holds
is a CMS-side copy of the header; what fills it sits above all four windows of that listing.

A ring-0 `WRMSR` of a crafted container writes up to ~166 KB of chosen bytes past a 64 KB arena, before any modular exponentiation — a large, reproducible corruption: on 4.5.2 a guest `seq 1 5` printed `-nan` minutes after a 166,496-byte overflow. The chosen bytes land as the values of writes to addresses CMS picks, over the nine tenths of the image's stores whose destination a static walk could place. [`poc/arena-overflow`](../poc/arena-overflow/README.md) builds a container with chosen limb counts and prints where its bytes land.

---

## Flash-program path with no signature check (high)

A command nibble reaches the JEDEC programmer through a path that touches no DSA or SHA routine [[`flash-route.asm`](flash-route.asm)]:

```
WRMSR 0x80868040, nibble 0xE  ->  ptt_8042_commands 0x0fd710  ->  0x0fb9b8  ->  0x0ae8d0  ->  flash_page_program 0x0ac0c0
```

All three calls are direct call edges. Nothing on the route reads a function pointer out of memory, and `0x0ac0c0` occurs nowhere as data in the CMS 4.4.0#3 image; the programmer's own entry at that address, and the bound it tests before either read, are in [[`source-read.asm`](source-read.asm)].

The nibble is tested where the route starts, inside the command dispatcher that a `WRMSR` of
`0x80868040` enters, and the call below that test is the first of the three
[[`flash-route.asm`](flash-route.asm)]:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0fd8e8-0x0fd900
```

```asm
0fd8e8  subil_2.c  %sink,%r11,0xe0000000  ; the command nibble against 0xE in a word's top four bits
0fd8f0  br.7.ne    0x0fd938               ; any other nibble leaves here
0fd8f8  call       0x0fb9b8               ; and the first of the three calls
```

CMS builds the programmed record itself, so the written byte is CMS-chosen without a separate CMS-memory write. The ring-0 entry was reached on hardware; the program itself was never issued.

---

## Unsigned sector-erase descriptor (high)

The update parser (`0x0ab8d0` on 4.4.0#3) walks the firmware's own descriptor table and writes a gate slot for a record of type 6, which arms a 64 KB JEDEC erase with UNPROTECT asserted over the top of bank 2 [[`record-source.asm`](record-source.asm)][[`erase-gate.asm`](erase-gate.asm)]:

```
record type 6  ->  gate 0x1c5234 := 1  ->  erase [0x170000, 0x180000)
```

The value is a select on that record's entry-length sum, stored through a slot pointer rather than to a constant address. Seven of the nine descriptor tables held carry a type-6 record, each a single entry of 64 KB based at `0xffff0000` in bank 2, so the sum is nonzero and the gate takes 1; the destination follows from that entry. On CMS 3.0.9 and 4.2.6 no type-6 record appears, and there the slot is never written and never pre-cleared, so what the gate holds on those two has not been read, which is not the same as reading zero.

The gate's value and the store that lands it are five operations, and the address that store takes
is the slot pointer the dispatch above it left in `%r37` [[`erase-gate.asm`](erase-gate.asm)]:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0abb48-0x0abb70
```

```asm
0abb48  sub_2.c   %sink,%r36,%zero    ; the entry-length sum against zero
0abb48  or        %r60,%r1,%zero      ; the slot's +4 address
0abb50  sel_2.c2  %r1,%zero,1         ; one unless the sum came out zero
0abb58  st        [%r60],%r36 sel=28  ; the sum, into the slot at +4
0abb60  st        [%r37],%r1 sel=28   ; the gate, the slot's own first word
```

The records the walk reads are not the host's. In a CMS 4.4.0#3 image the parser copies 512 bytes into `0x1c4fe4` from an address held in a field of CMS's own state block, through selector 17 — the flash and ROM window — and returns without walking anything unless the first copied word is `0xa9876543`, so the descriptor values are per-part firmware data and an attacker who cannot already write flash cannot choose the erase destination. The same copy clears five of the six descriptor slots at `0x1c51e4` on its way in and leaves `0x1c5234`, the erase gate, untouched, which is why what that slot holds on a build carrying no type-6 record has never been read [[`record-source.asm`](record-source.asm)].

That destination reads blank on every ROM capture held — 512 zero bytes then 65,024 bytes of `0xFF` — so the erase has nothing measured to destroy, and 64 KB of erased flash at a firmware-chosen address is what one `WRMSR` buys. The erase was never issued.

---

## Check-time/use-time payload gap (critical)

The verifier hashes the caller's payload buffer in guest memory (in a CMS 4.4.0#3 image, `sha1_hash_buffer 0x0ab360`, at `0x0ab450` and `0x0ab4a0`) — each word read at selector 48 and stored into CMS's stack before the block function sees it [[`hash-read.asm`](hash-read.asm)] — the DSA check runs, and the routine that programs flash then reads its source bytes from guest memory again (`flash_page_program 0x0ac0c0`, at `0x0ac130`). Nothing re-validates between the two reads. That second read exists at two sites a few bundles apart, one through CMS's own address space and one through the guest's, and an argument chooses between them: the update path passes the value that selects the guest, and the persistent-translation and erase path passes the other [[`source-read.asm`](source-read.asm)]. The window sits inside a single call rather than between two passes, and flash page programming is milliseconds per page over regions running to hundreds of kilobytes, so a region's last page is read long after its digest was taken. [`poc/toctou-window`](../poc/toctou-window/README.md) locates both reads in an image you supply.

The second read is two loads of one address with the argument's test between them and one bound
test ahead of both, so the limit that applies to a CMS address applies unchanged to a guest
address:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0ac110-0x0ac138
```

```asm
0ac110  sub      %sink,%r42,%r43     ; the address against its bound, ahead of either read
0ac118  br.nb    0x0ac178
0ac120  ld       %r60,[%r42] sel=20  ; selector 20, CMS's own memory
0ac120  sub_2.c  %sink,%r40,%zero    ; the argument that chooses
0ac128  br.7.ne  0x0ac178
0ac130  ld_2     %r60,[%r42] sel=48  ; and the same address at selector 48, guest memory through the x86 TLB
```

On hardware the verdict depends on when a competing write arrives. Driving the IDE controller's bus master on CMS 4.4.1#4, a clobber landing at the window's start changed the outcome every time, and one landing 93 ms or more in never changed it. Whether the range programmed is byte-identical to the range hashed is open: the programmer's cursor and limit arrive from its caller through an untraced loop, which leaves three outcomes — the same range, a superset whose extra bytes were never hashed, or a CMS-side copy that would close the window entirely.

---

## Second region programmed with verification off (medium)

The region worker is called twice for the index-2 region; the second call passes `verify = 0` (`dsa_verify_region 0x0adb70` → `0x0adf30` on 4.4.0#3). A payload that clears a successful signed first pass installs the second region unsigned [[`verify-flag.asm`](verify-flag.asm)]. The gate that switches that worker off was read on two platforms, at 4.4.1 and at 4.5.2. Neither image yields that path to a static read, so on both the gate is located by the status the update returns rather than in code, and on both it is closed.

Both calls reach the same worker and differ in two registers, one of them the verify argument:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0adeb8-0x0adf40
```

```asm
0adeb8  or     %r40,%r13,%zero   ; the first call's first argument
0adec0  ori    %r43,%zero,1      ; verify on
0adec0  call   0x0acc80          ; the region worker
0adf20  or     %r40,%r14,%zero   ; the second call takes its first argument from another register
0adf30  or     %r43,%zero,%zero  ; verify off
0adf30  call   0x0acc80          ; the same worker
```

---

## Forgeable platform-compat gate and status oracle (medium)

The compatibility check `(cms_internal & hdr_mask) == hdr_expected` reads both operands from the attacker's header, and the pre-auth status codes return 160+ bits of part identity with no trace. A crafted header reaches the verifier on any part and reads out identity before authentication. [`poc/status-oracle`](../poc/status-oracle/README.md) emits the header and decodes an observed status code into the bits it carries.

The mask and the expected value are two words of the header's stack copy, and the platform word
they are applied to is the one operand of the three the attacker does not supply
[[`update/platform-gate.asm`](../update/platform-gate.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0b03f0-0x0b0440
```

```asm
0b03f0  ld       %r42,[%r43] sel=20  ; the file's mask, at %sp+104
0b03f8  ld       %r41,[%r59] sel=20  ; the platform word, 0x428 into the parser's state
0b0400  ld       %r39,[%r40] sel=20  ; the file's expected value, at %sp+72
0b0400  and      %r44,%r41,%r42      ; mask the platform word with the file's mask
0b0408  sub_2.c  %sink,%r44,%r39     ; against the file's expected value
0b0410  br.7.ne  0x0b0438            ; disagree -> the error exit
0b0438  ori      %r40,%zero,4        ; status 4
0b0438  br       0x0ae380            ; the shared error return
```

The status itself is the readout: a mismatch against a device word writes its own code and leaves
through the shared exit, which status 20 reaches before the signature is verified
[[`poc/status-oracle/gate-chain.asm`](../poc/status-oracle/gate-chain.asm)]:

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x0ad088-0x0ad0d0
```

```asm
0ad088  ld_2     %r45,[%r12] sel=6   ; a device word, at 0x45c in the device cells
0ad090  ld       %r42,[%r58] sel=20  ; the parser's state, 0x614 into it
0ad0a8  ld       %r37,[%r11] sel=20
0ad0a8  sel.c7   %r36,%r38,%r39      ; that word ored with 10 or 26, on three bits of the device word
0ad0b0  ld       %r34,[%r35] sel=20  ; the header's own word, at %sp+120
0ad0b0  andn     %r44,%r36,%r37      ; mask off what the state allows
0ad0b8  sub_2.c  %sink,%r44,%r34     ; and require nothing left over
0ad0c0  br.7.eq  0x0ad0d0            ; match -> the next pair
0ad0c8  ori      %r40,%zero,20       ; mismatch -> status 20
0ad0c8  br       0x0aafa0            ; the shared exit
```

---

## Unchecked signature limb count (low)

Allocation and copy are sized from a declared component length that is never compared to the component's value; a 16,028-limb component holding the value 1 is accepted as well-formed. The effect is a 4-byte-resolution handle on the arena cursor — a positioning aid for the overflow.

The declared count sizes the allocation at `0x0ab580` in a CMS 4.4.0#3 image, is stored as the component's length, and tests the copy loop's counter [[`limb-count-uses.asm`](limb-count-uses.asm)]; the only later read of the copied limbs rewrites that length — so nothing in the window those three uses share ever compares the count against a limb. Those same three uses are annotated on CMS 4.5.2, where the stored length is also what bounds the write into the block [[`update/limb-copy.asm`](../update/limb-copy.asm)].

# Memory and System Management Mode

## Resume descriptor is trusted (critical)

The warm-boot loader looks for a resume request at guest address `0x400` of its own region and gates the rest of the descriptor on a 128-bit magic in the first four words — `ce4907ed`, `4f3eca44`, `6d446f31`, `12eb5b6d` — tested as three `subil`/`br.ne` pairs and a fourth compare whose answer is carried in a register, any mismatch taking the cold-boot path [[`reset/resume-check.asm`](../reset/resume-check.asm)].

Those four words are the whole admission check: with word 0 off by one bit the part takes the cold-boot path. With all four matching, the loader reads the resume address from `+0x14` and branches to it on a single test — zero versus non-zero — and no range check
[`reset/trampoline.asm`](../reset/trampoline.asm):

```sh
$ python3 tools/bootchain loader.bin --stage trampoline
```

```asm
050020  sub   %sink,%r40,%zero  ; the only test on the resume address
050028  br.eq 0x050040          ; cold path; else %r40 (guest-written) becomes the branch target
050030  wrsr  sr58,%r40         ; the guest-written word becomes the link register
050030  br    0x057270          ; -> the resume target
```

Writing the descriptor chooses where the loader transfers after a warm reset; the full layout and the loader's listing are in [the warm-reset exposure](../reset/README.md), and [`poc/resume-plant`](../poc/resume-plant/README.md) reads it and plants it. This branch is where the demonstrated chain starts: native code in the loader patches CMS before CMS runs, which turns `CPUID` into a read/write of CMS memory, and that primitive installs [a new x86 instruction](../bf/README.md) — 1,096 bytes of native VLIW behind the previously undefined opcode `0f 37`, which runs Brainfuck.

---

## CMS memory and SMRAM exposed by shrinking the reservation (critical)

The boundary between guest memory and CMS's private DRAM is a CMS-held top-of-memory value, enforced in software. Shrinking the reservation from ring 0 moves that boundary up and declassifies the range below it, the bytes the SMRAM carve-out moves off among them, to guest reads, and those addresses take writes as well — without setting the SMM open bit:

```sh
setpci -s 00:00.0 4c.w=0080   # raises the top of memory; the CMS region and SMRAM's old bytes become guest-addressable
```

[`poc/tom-shrink`](../poc/tom-shrink/README.md) moves the boundary, samples the band and puts the field back.

---

## SMM code execution (critical)

`SM_LOCK` at `00:00.0 +0x72` gates the SMRAM aperture. The carve-out's position is a function of the reservation size at `+0x4c`, which the lock leaves writable, so the register the attack uses is not the register the lock covers. Shrinking the reservation moves the carve-out off its bytes and releases them as ordinary guest DRAM; ring 0 writes entry code of its choosing there, restores the field so the carve-out lands back over it, and the next system-management interrupt executes it. A three-instruction payload wrote two words to low memory and returned through `RSM` with the part still running. Setting the lock first and then executing has run on one of the two platforms, an HP t5710 at CMS 4.5.2; the Blue Coat SG210 appliances ran the chain with the lock clear.

```sh
setpci -s 00:00.0 4c.w=0080   # the carve-out follows the top of memory off its bytes
setpci -s 00:00.0 4c.w=0100   # and back over whatever ring 0 left there
```

The [System Management Mode chapter](../smm/README.md#code-execution-in-smm) carries the steps and the payload.

---

## SMBASE reloaded from OS-writable memory (high)

`RSM` validates only SMBASE alignment, then bases 63 CMS-issued writes on it, so a guest-chosen SMBASE in ordinary memory relocates the SMM save area. The alignment test and the write into the SMBASE register sit in one seven-group window, and the only other condition in it answers a different frame word ([`smm/smbase-check.asm`](../smm/smbase-check.asm)):

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0ad2c0-0x0ad300
```

```asm
0ad2c0  ld         %r31,[%r27] sel=20     ; the incoming SMBASE, out of the save-state area
0ad2d0  andil_2.c  %sink,%r31,0x00007fff  ; its low fifteen bits: the 32 KB alignment test
0ad2e0  andi_2.c   %sink,%r29,8           ; bit 3 of the other frame word, the window's one other condition
0ad2e0  br.ne      0x0911d0               ; any of those fifteen bits set -> away
0ad2f0  sti        [sel29:39],%r31        ; and otherwise into cell 39, the SMBASE register
0ad2f0  br.eq      0x0ad398               ; the branch beside the store answers the bit-3 test, not the alignment one
```

---

## Persistent write into the SMM handler's segment (high)

A 16-byte sentinel written into the SMM handler's segment survives closing and reopening the aperture, so a write placed there outlives the exposure that made it possible, until power-off. The same write at the same address persists the same way on a second part, where the handler's layout is not mapped. The carve-out also answers at its own physical address, `boundary + 0xe0000 + (addr - 0xa0000)`, and reaching it there takes the aperture bit and no reservation change. [`poc/smram-sentinel`](../poc/smram-sentinel/README.md) writes it, closes and reopens the aperture, and restores the bytes it found.

This route and [the reservation-field route](#smm-code-execution-critical) reach the same handler segment by different write paths, and a set `SM_LOCK` separates them. This one needs the aperture bit, which the lock refuses: `SM_OPEN` took `0x4a` before the lock was set and a later `0x5a` left `0x1a` [[`poc/smram-sentinel/smram-control.asm`](../poc/smram-sentinel/smram-control.asm)]. The other writes through the reservation field, which the lock leaves alone. The sentinel published here sits at the alias of `0xAF800`, SMBASE + `0xF800`, where the next interrupt fetches from SMBASE + `0x8000`.

A guest write reaches four bits of the dword `SM_RAM_CR` sits in, and two tests between the merge
and the store interlock the lock bit against the aperture bit. A write that arrives while the
stored word already has `SM_LOCK` set leaves for the shared epilogue at `0x0a2d50`, which restores
the registers the configuration-space routine saved, leaves -1 in `%r40` and stores nothing, and
which 91 branches of that routine reach [[`shared-epilogue.asm`](shared-epilogue.asm)]; this path
carries no store before it. A write that sets `SM_LOCK` is stored with `SM_OPEN` cleared. So the
word this path stores has bit 20 set or bit 22 set and not both, and once bit 20 is set in the
shadow this path stores nothing further. That is what the register's definition requires: the TM5800 BIOS writer's
guide gives `SM_RAM_CR` at `72h` and states that `SM_OPEN` must be reset before `SM_LOCK` is set,
that setting `SM_LOCK` resets `SM_OPEN` and leaves it read only, and that only a power-on reset
clears `SM_LOCK`. The annotated listing of the whole window is
[[`poc/smram-sentinel/smram-control.asm`](../poc/smram-sentinel/smram-control.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0a3690-0x0a3730
```

```asm
0a3690  andil     %r58,%r26,0x80580000   ; the only bits of this word a write reaches: 31, 22, 20 and 19
0a36a0  andn      %r44,%r25,%r58         ; the stored word with those four cleared
0a36b0  and       %r45,%r27,%r58         ; and the guest's data reduced to them
0a36c0  or        %r41,%r44,%r45         ; the two merged
0a36c0  andi_2.c  %sink,%r28,12          ; the byte enables that reach 0x72 and 0x73
0a36d0  oril      %r43,%zero,0x00100000  ; bit 20, SM_LOCK; nothing else in the window reads %r43
0a36d8  rdsr2     %sink,sr25             ; op 0x160 over rb=43: the stored word against SM_LOCK, not the special-register read this prints as
0a36d8  br.eq     0x0a2d50               ; the shared epilogue; this branch answers the byte-enable test, not the operation beside it
0a36e0  rdsr2     %sink,sr41             ; the same operation over the merged word
0a36e0  br.ne     0x0a2d50               ; answers 0x0a36d8: a stored word with SM_LOCK set abandons the write
0a36e8  andil     %r42,%r41,0xffbfffff   ; the merged word with bit 22, SM_OPEN, cleared
0a36f0  sel.c2    %r25,%r41,%r42         ; the merged word, or the cleared one, on the test at 0x0a36e0
0a3710  st        [%r40],%r25 sel=28     ; whichever it was is what the store carries
```

The two `rdsr2` lines are a renderer defect, and the paragraph above reads past it. Both words are
opcode `0x160` with `rb = 43`, and `%r43` is the `0x00100000` the `oril` loads one bundle earlier,
bit 20, `SM_LOCK`. The disassembler names `0x160` after a bank-2 special-register read, which fits
the sites whose destination is a general register and whose `rb` field is zero. At these two the
destination is `%sink` and `rb` is set, which is the opcode's register form: `and %sink,%r25,%r43`
and `and %sink,%r41,%r43`, two general registers tested against each other, with the printed `sr25`
and `sr41` being `%r25` and `%r41` [[`isa/bundle-packing.asm`](../isa/bundle-packing.asm)]. The
renderer prints no `rb` operand for this opcode at all, which is why the constant the two tests read
appears on neither line. That split between the opcode's two site populations has not been run on a
part, and the annotated listing above states the register form against the rendering for the same
reason.

The interlock is therefore inferred from the image rather than measured, and the competing reading
is the printed one. If `0x160` at these two sites is the special-register read, `rb` is not an
operand, neither test touches the lock bit, and the interlock does not hold. Against that: the
`oril` one bundle up would be dead, since nothing else in the window reads `%r43`; the two `ra`
numbers are the stored word and the merged word, which are the two registers a lock test would read;
and the same shape stands on CMS 4.4.03 at `0x0a2f20`-`0x0a2f90`, where both `0x160` sites carry the
`rb` of that build's own `0x00100000` register [[`lock-test-sites.asm`](lock-test-sites.asm)]. The
measurement that would separate the two readings has not been run: with the lock set, write this
dword with bit 19 or bit 31 changed and `SM_OPEN` left alone, then read it back. The branch at
`0x0a36e0` on 4.5.2 abandons the whole write, so all four reachable bits should come back unchanged; a
readback showing `SM_OPEN` alone refused while another reachable bit moved would place the refusal
in the byte rather than in this code, and would leave the printed reading standing. The hardware
result the interlock explains is the refusal above, where `SM_OPEN` took `0x4a` before the lock was
set and a later `0x5a` left `0x1a`.

What the interlock does not cover: it is this one write path, on CMS 4.5.2 and 4.4.03, entered by a
guest write to `00:00.0 +0x72`, and it says nothing about any other writer of these bits. The
routine the store calls has a second caller at `0x0a3860`, on the `+0x10` write path, where the
merge and the store carry no test of the lock bit [[`offset-10-merge.asm`](offset-10-merge.asm)],
and [the reservation-field route](#smm-code-execution-critical) reaches the same handler segment
through
`+0x4c` without touching this word. The three remaining shipped builds are unchecked, and the two
checked here already differ in two register numbers and in the shadow base, so no address here
carries to a third by itself. The reading stops at the call: `0x0a6030` is named here as the target
of the two call sites that reach it and no listing opens the operations at it, so what it does with
the stored word, and whether the shadow cell this path writes is the decode the north bridge
consults, are not settled here.

# Model-specific registers and persistent translation

## Crafted persistent-translation database loads (medium)

[Persistent translation](../ptt/README.md) (PTT) carries CMS translations across boots. Its loader `ptt_db_load` (`0x0fc370` on 4.4.0#3 [[`ptt-loader-entry.asm`](ptt-loader-entry.asm)], `0x0ff790` on 4.5.2 [[`ptt/load-entry.asm`](../ptt/load-entry.asm)]) admits a well-formed container through six gates an attacker's header satisfies, and the container's integrity value is `SHA1(44 bytes of platform identity + the previous call's digest, 20 bytes + digest #1)`, where the identity words are the same ones the update status oracle hands out:

```
WRMSR 0x80868040, EAX = guest linear address of a crafted database   ; one command, under a per-boot word budget
```

The defect is the admission: a command copies a guest's words into a sized firmware buffer, and nothing authenticates the words before they land. What a crafted database then reaches is open. Its records are parsed out of CMS's resident table rather than the buffer the command fills, and the stage that moves them there was never exercised, so no crafted database has been parsed. The load was measured on CMS 4.3.4; the copy on 4.5.2, 4,096 bytes in one command and 8,192 across two on one boot; end-to-end digest forgery is static.

---

## `RDMSR` branch through a guest-chosen address (medium)

One branch of the `RDMSR` read path computes a load address from `ECX` with no clamp and transfers control through the loaded word:

```
addr = 0x00187650 + 4*((ECX + 0x7f797fe7) mod 2^32)   ; loaded into sr58, then branched
```

The branch's operations carry both constants, the scaling and the load
[`msr/record-arithmetic.asm`](../msr/record-arithmetic.asm):

```sh
$ python3 tools/cms-dis cms-4.4.0#3.image 0x12aff8-0x12b028   # this one build: 4.5.2 holds no such table
```

```asm
12aff8  addil        %r37,%r41,0x7f797fe7   ; guest ECX, rebased
12b000  addil        %r34,%zero,0x00187650  ; the table base
12b008  scaled_index %r34,%r37,%r34         ; base + 4 * the rebased number
12b018  ld           %r45,[%r34] sel=4      ; CMS's own space
12b020  wrsr         sr58,%r45              ; the link register a later return branches through
```

Adding a constant modulo 2^32 is a bijection and `0x00187650` is 4-byte aligned, so every 4-byte-aligned address in the 32-bit space is some `ECX`'s load address.

An out-of-range `ECX` routes through an out-of-bounds CMS load used as a branch target. Four builds carry that table, and of the two on parts that run, CMS 4.3.4 routes no out-of-range number to it while 4.2.6 routes every number above `0x8086_8024` — 2,138,669,019 of them — to the same unclamped load. No word reaches the guest for a register number outside the implemented window, and whether a transfer happens is unestablished. The contents are reachable as well as the address: 366 of the 409 CMS cells a `WRMSR` path fills with guest-tainted data sit on that 4-byte grid, each at one `ECX`, and 17 of them take a guest register with nothing done to it — see the [model-specific registers](../msr/README.md) chapter.

---

## Undocumented-MSR memory-safety overruns (medium)

Two writes in the `8020` register group compute addresses the structures they index do not bound. The probe loop masks the record index to 0–63 and the insert path reads the same register unmasked, where a record is 76 bytes at `base + 8 + 76k` and an 8-byte head plus 64 records is the whole 4,872-byte extent — so index 64 computes the extent's end. `WRMSR 0x80868021` builds a copy count from a byte of a record, and at the maximum count of 64 the byte loop's last store lands 24 bytes past a 58-byte run.

The probe loop and the insert path take the index from the same register, `%r44`, and only the loop masks it:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0f4410-0x0f4478
```

```asm
0f4410  andi         %r60,%r44,63     ; loop head: the index, masked to 0-63
0f4418  scaled_index %r36,%r60,%r60   ; five times it
0f4420  shli         %r59,%r36,2      ; twenty times it
0f4428  sub_2        %r43,%r59,%r60   ; nineteen times it
0f4430  scaled_index %r42,%r43,%r39   ; seventy-six times it, over the base
0f4438  addi         %r41,%r42,8      ; eight bytes into the structure
0f4470  101000000    %r60,%r44,%zero  ; insert path: the index, unmasked
```

The copy count comes from a byte at `0x0f3dd8`, and it bounds a byte-at-a-time loop whose store runs until the trip count built from that byte runs out [[`overrun-b.asm`](overrun-b.asm)].

`cms-dis` has no name for the opcode at `0x0f4470` and prints its nine opcode bits, so the listing does not show what it does to its operand [[`overrun-a.asm`](overrun-a.asm)][[`overrun-b.asm`](overrun-b.asm)].

# ROM and chipset

## ROM bank-select accepted from x86 (medium)

When the JEDEC secure bit (OEM table `+0x424` bit 0) is clear, a PCI config write selects which of the four flash banks the processor addresses, so x86 can aim flash programming at a bank of its choosing. The secure bit is clear on at least one part held.

North-bridge `00:00.0 +0xA1` is not storage. A read of the dword holding it reads the ROM-control register, composes a byte from it, and stores that byte at `+0xA1` in the shadow the read returns [[`bank-select-read.asm`](bank-select-read.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x0a4b30-0x0a4b60
```

```asm
0a4b30  rdsr2        %r43,sr54              ; the ROM-control register
0a4b30  addil        %r42,%zero,0x00237259  ; +0xA1 in the shadow
0a4b40  andi         %r41,%r43,63           ; six bits of it
0a4b50  st.b         [%r42],%r41 sel=28     ; CMS's own memory
0a4b50  br           0x0a48d8               ; the exit that returns the shadow dword
```

A second composition in the same routine, taken when bit 7 of the byte already there is set, puts `0x80` and one bit of a device word beside three bits of the register instead. CMS 4.3.4, which one of the two refusing parts runs, composes the same offset at `0x0a3f10` with no mask and no second composition [[`rom-control-copy.asm`](rom-control-copy.asm)]; the other refusing part runs the 4.5.2 above, as the accepting part does, so the composition is not what decides the split.

---

## Undocumented north-bridge ROM-decode register (low)

North-bridge `00:00.0 +0x41` widens the ROM decode: with `0x7f` in that register the top 256 KB of bank 3 aliases into four otherwise unclaimed 64 KB windows. One part does this and a second does not, and the two ship byte-identical CMS containers on the same north-bridge revision with that register reading the same at rest, so the difference is not the build.

---

## Relocatable PM_CR2 port (medium)

A PCI config write moves the PM_CR2 port to any I/O port, which captures a subsequent write to that port, and it is one of five such windows rather than the only one: the same routine compares the requested port against four further slots at selector 5 indices 218 to 221, each written from one of the north bridge's configuration dwords `0xd8`, `0xe0`, `0xe8` and `0xf0`, and LOCK_PM reads clear on every part captured. The port-claim routine at `0x0a0860` on 4.5.2 tests `0x64`, `0x60` and `0x92` before it reads the relocated port, and takes the PCI config range `0xcf8`-`0xcff` through the same exit, so each of those leaves with -1 — the value that routes the access into CMS — and the capture reaches only ports CMS does not already answer for itself [[`port-claim.asm`](port-claim.asm)]. Relocating it to an unclaimed port and capturing a write is a hard stop on two of three parts, recoverable by power; CMS 3.0.9 relocates and captures without stopping, so the stop is platform- or build-specific.

# Design weaknesses

## Never-rotated signing key (low)

Seven builds spanning October 2000 to June 2004, across four CPU families, verify against the same DSA-1024 public key over SHA-1:

```
q = 0x800f502a4020e2fb2a2a828d490c4fb5f4af9b9b      # 160-bit, at 0x1826d4 in 4.4.0#3 and 0x189ecc in 4.5.2
# identical p, q, g, y in 4.1.7#3, 4.2.6, 4.3.4, 4.4.0#3, 4.4.1#4, 62.0.1-4.4.0#1, 4.5.2#1
```

A container signed for any of those parts verifies on any other. The private key was not recovered.

The 3.0.9 image, built January 2001, carries a different DSA-1024 key in the same descriptor shape, so one key does not cover every part Transmeta shipped. Which table that build's verifier reads is untraced. [`poc/one-key`](../poc/one-key/README.md) locates the key in an image you supply and compares across images.

---

## No rollback protection (medium)

The update header carries no version comparison, so an older genuine signed image installs over a newer one; a part was downgraded from 4.5.2 to 4.4.1 with a stock signed image.

---

## No resident-image integrity check (medium)

The boot loader checksums six flash ranges before any payload runs, but never re-checks a stage after it is copied into DRAM, and in-flash copies carry no signature. A change to the resident image is invisible to the firmware's checks.

What the check does cover is one sum per range against a word the same flash holds, with a match
exit and a mismatch exit [[`flash/selfcheck-verdict.asm`](../flash/selfcheck-verdict.asm)]:

```sh
$ python3 tools/bootchain loader.bin --stage loader --range 0x3ff1ee0-0x3ff1f10
```

```asm
3ff1ee0  ld_2          %r46,[%r45] sel=1  ; the stored sum, at selector 1, the space flash reads take
3ff1ee8  sub           %sink,%r44,%r46    ; against the sum just accumulated
3ff1ef0  br.eq         0x3ff0da0          ; equal -> carry on
3ff1ef8  001000101.w0  [%r0],%r41 sel=13  ; a store form the disassembler does not name
3ff1f08  ori           %r40,%zero,1
3ff1f08  br            0x3ff29a0          ; the mismatch exit
```

---

## In-circuit emulator shipped disabled (low)

Six builds spanning 2000 to 2004 carry a debug command channel — on five of them a dispatcher (`sub_160b00` in 4.5.2, `sub_158090` in 4.4.0#3) over 33 `{id, handler}` pairs including `WritePhysMem`, and on 3.0.9 a dense 29-entry handler array that wires `XCPBPT_Set` and `FillPhysMem` where the others wire neither. The enable flag reads zero in all six images and, on one running part at CMS 4.5.2, at run time. CMS sets that flag itself once the channel's howdy packet sends, and the handshake behind it is a memory protocol on cells no attacker-sourced write reaches.

The write that would reach the flag is CMS's own, and bit 0 of an OEM-table field decides whether
it lands on the flag or on a scratch address [[`ice/enable-flag.asm`](../ice/enable-flag.asm)]:

```sh
$ python3 tools/cms-dis cms-4.5.2.image 0x161ee8-0x161f28
```

```asm
161ee8  ldi       %r39,[sel20:157]       ; a pointer out of CMS's private memory
161ef0  addil     %r38,%r39,0x00000574   ; 0x574 into it, the field the test reads
161ef8  addil     %r36,%zero,0x001b2da4  ; the enable flag's own address
161f00  ld        %r37,[%r38] sel=4      ; read the field
161f08  andi_2.c  %sink,%r37,1           ; bit 0, with only the condition kept
161f08  ori       %r35,%zero,120         ; 0x78, the scratch address
161f10  sel.c2    %r25,%r35,%r36         ; clear gives 0x78, set gives the flag
161f20  st.b      [%r25],%r34 sel=12     ; the store, reaching whichever one that was
```

## Annotated listings

- [`arena-advance.asm`](arena-advance.asm): Tests a limb count against the arena limit and advances the cursor by four times it plus sixteen
- [`limb-count-uses.asm`](limb-count-uses.asm): Carries the update header's two limb counts to the allocator and copies that many guest words into the block
- [`flash-route.asm`](flash-route.asm): Carries the three call sites that take a command nibble to the flash page programmer
- [`source-read.asm`](source-read.asm): Reads the bytes to program from either CMS's own memory or the guest's, on an argument
- [`record-source.asm`](record-source.asm): Copies the record stream out of flash and returns unless its first word is the magic
- [`erase-gate.asm`](erase-gate.asm): Walks the firmware's own descriptor table and writes the slot an erase record uses
- [`overrun-a.asm`](overrun-a.asm): Masks a record index inside the probe loop and leaves it unmasked on the insert path
- [`overrun-b.asm`](overrun-b.asm): Builds a copy count from one byte of a record and copies that many bytes
- [`verify-flag.asm`](verify-flag.asm): Calls one region worker from three sites, passing a different verify argument at the third
- [`hash-read.asm`](hash-read.asm): Reads the guest's payload words at selector 48 and stages each one in CMS memory before compressing
- [`lock-test-sites.asm`](lock-test-sites.asm): Abandons a guest write to the SMRAM control registers when the stored word already has the lock bit set
- [`offset-10-merge.asm`](offset-10-merge.asm): Merges a guest write at `+0x10` into the stored word and stores its top twelve bits
- [`bank-select-read.asm`](bank-select-read.asm): Recomposes the ROM bank-select byte from a special register, by one of two compositions bit 7 of that byte selects
- [`rom-control-copy.asm`](rom-control-copy.asm): Stores the ROM-control register's low byte into the shadow at `+0xA1`
- [`port-claim.asm`](port-claim.asm): Decides whether CMS claims an I/O port, from three fixed ports and one it stores
- [`ptt-loader-entry.asm`](ptt-loader-entry.asm): Opens the 4.4.0#3 database loader's frame, the window the 4.5.2 loader opens at 0x0ff790
- [`shared-epilogue.asm`](shared-epilogue.asm): Restores the registers the config-space routine saved and leaves -1 in `%r40` with no store on the way

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
