; The two 4.4.0#3 routine entries the object table names, each opening a frame the 4.5.2 pair opens the same way, against two addresses that begin no routine
;
; CMS 4.4.0#3, 0x0f4bd0-0x0f4bf0, 0x0f4cb8-0x0f4cc8, 0x0fb540-0x0fb570, 0x0fd710-0x0fd740.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f4bd0-0x0f4bf0 --dialect listing --out ptt/entry-frames-4403-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f4cb8-0x0f4cc8 --dialect listing --out ptt/entry-frames-4403-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0fb540-0x0fb570 --dialect listing --out ptt/entry-frames-4403-3.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0fd710-0x0fd740 --dialect listing --out ptt/entry-frames-4403-4.asm
;     python3 tools/cms-asm build ptt/entry-frames-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `0x0fb540` is the validator and `0x0fd710` the command dispatcher, the 4.4.0#3 column of the
; object table. Each is a branch target in the image's own record: `cms-dis --xrefs 0x0fb540`
; reports two references, the `call`s at `0x0fd790` and `0x0fdaa0`, and `0x0fd710` reports exactly
; one, the `call` at `0x0a6c30` -- which is the first address of `../msr/ptt-command-write.asm`, so
; the single site the table's dispatcher row claims is in the model-specific-register handlers is
; that listing's own window.
;
; Both open a frame the way the 4.5.2 pair does, and the opening operand is what the table compares:
; `addi %r2,%sp,-12` here against `addi %r2,%sp,-12` at `0x0fe980` in `entry-frames.asm`. The
; dispatcher's is `addi %r3,%sp,-20`, a different register and a different displacement, so "opening
; `addi %r2,%sp,-12` in both" is the validator row's claim and not the dispatcher row's.
;
; Two constants ride along. The validator loads `0x001d60dc` and then `0x5ecaed01`; neither is one
; of the chapter's two container magics, `0xCAFEFACE` and `0x00ACEACE`, and what they are is
; UNKNOWN. The dispatcher loads `0x001a8464`, one word below `0x001a8468` -- the mode word the same
; table's last row names on this build.
;
; The first two windows hold `0x0f4be0` and `0x0f4cc0`, which begin no routine and hold no magic.
; Both sit inside one routine, entered at `0x0f48d8` and ending at the group `0x0f4d50`, which the
; single `call` at `0x0f48c0` reaches; `cms-dis --xrefs 0x0f4be0` and `cms-dis --xrefs 0x0f4cc0`
; each report nothing. At `0x0f4be0` the store writes back the word loaded from `[%r1]` at
; `0x0f4bc8` and incremented by one at `0x0f4bd0`, and the same group calls `0x0b3450` with `%r13`
; in `%r40` and 32 in `%r41`; that callee is reached from 23 sites. At `0x0f4cc0` an `ori` puts 2
; in `%r4` in the same group as the branch that tests the `and.c` above it, so the 2 is written
; whichever way the branch goes [INFERRED, from the one commit the group carries].
;
; Where this build does hold the two magics. `0xCAFEFACE` occurs twice as an aligned word, at
; `0x0f3500` and `0x0f86d0`, and `0x00ACEACE` once, at `0x0f35e0`; a fourth byte sequence matches
; at `0x0f8dc1`, which no word boundary falls on and so carries no immediate. `0x0f3500` is
; `subil_2.c %sink,%r7,0xcafeface` in the routine entered at `0x0f34e8`, `0x0f35e0` is
; `subil_2.c %sink,%r3,0x00aceace` one group after `andil %r3,%r2,0x00ffffff` in the routine
; entered at `0x0f35b0` -- this build's form of the window `masked-magic.asm` carves out of 4.5.2 --
; and `0x0f86d0` is `oril %r3,%zero,0xcafeface`, which builds the constant instead of comparing it.
; Each of the two compare sites sits exactly `0x16e0` below one of this file's first two windows,
; `0x0f3500` below `0x0f4be0` and `0x0f35e0` below `0x0f4cc0`. The two sites are `0xe0` apart here
; and `0xe0` apart on 4.5.2 as well, at `0x0f6970` and `0x0f6a50`, which `record-walk.asm` and
; `masked-magic.asm` already span.
;
; A CMS 4.3.4 image holds `0xCAFEFACE` at `0x0f4be0` and `0x00ACEACE` at `0x0f4cc0` themselves,
; `0xe0` apart in the same order. A padded extract, whose file offset is its address the way the
; two images `../references/README.md` builds are padded, carries them at those two offsets, and
; the unpadded extract at `0x66be0` and `0x66cc0`, `0x8e000` lower -- the `code_start` that padding
; fills.
; [CONFIRMED on a 4.3.4 extract this release does not build; 4.3.4 is the build the chapter's own
; database load was measured on.] So the pair reads as that build's magic sites carried under this
; build's name [INFERRED]. The rival reading, that two four-byte words match two pre-named offsets
; by chance, would also have to put them `0xe0` apart in the same order; the reading that they are
; 4.4.0#3 sites is refused by the words actually there, `0x84470007` and `0xf3b13f02`, neither of
; which is an immediate.

.dialect listing
.org 0x0f4bd0

; ---- 0x0f4be0, a counter stored back beside a call, and the test above it ----
        ALU1  addi %r0,%r2,1
        ALU0  sub_2.c %sink,%r12,%zero
        cmit
        ;;
        ALU0  addi %r3,%r13,8
        BRU   br.ne 0x0f4c00 {t=7}
        cmit
        ;;
        LSU   st [%r1],%r0 ; sel=28  {t=4}           ; the incremented word written back
        ALU1  ori %r41,%zero,32
        ALU0  or %r40,%r13,%zero
        BRU   call 0x0b3450 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0f4bf0-0x0f4cb8 omitted: the rest of the routine's body between the two windows ----
.org 0x0f4cb8

; ---- 0x0f4cc0, a 2 loaded in the same group as a branch ----
        ALU1  addi %r5,%r2,32
        ALU0  and.c %sink,%r3,%r1
        cmit
        ;;
        ALU0  ori %r4,%zero,2
        BRU   br.eq 0x0f4cf8 {t=7}
        cmit
        ;;

; ---- 0x0f4cc8-0x0fb540 omitted: the rest of that routine, which ends at 0x0f4d50, and everything up to the validator ----
.org 0x0fb540

; ---- the validator's entry: the frame, and the two constants it loads ----
L_0fb540:
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r2,%sp,-12
        cmit
        ;;
        ALU1  addi %r1,%r2,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%sp],%r11 ; sel=28  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r11,%zero,0x001d60dc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001d60dc
        cmit2
        ;;
        LSU   st [%r1],%r12 ; sel=28  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r12,%zero,0x5ecaed01  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x5ecaed01
        cmit2
        ;;

; ---- 0x0fb570-0x0fd710 omitted: the validator's body, and everything between the two routines ----
.org 0x0fd710

; ---- the command dispatcher's entry: a wider frame, and the cell below the mode word ----
L_0fd710:
        ALU1  addi %r3,%sp,-20
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  addi %r5,%r3,4
        ALU0  addi %sp,%sp,-32
        cmit
        ;;
        LSU   st [%r3],%r15 ; sel=28  {t=4}
        ALU1  addi %r4,%r3,8
        ALU0  addil %r1,%zero,0x001a8464  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001a8464
        cmit2
        ;;
        LSU   st [%r5],%r14 ; sel=28
        ALU1  addi %r2,%r3,12
        cmit
        ;;
        LSU   st [%r4],%r13 ; sel=28
        ALU1  ori %r0,%zero,1
        cmit
        ;;
