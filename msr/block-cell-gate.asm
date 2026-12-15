; Tests bit 2 of one cell on each of four register numbers, and calls a different routine for three
;
; CMS 4.4.0#3, 0x0a72e8-0x0a7308, 0x0a7348-0x0a7388, 0x0a7530-0x0a7548.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a72e8-0x0a7308 --dialect listing --out msr/block-cell-gate-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7348-0x0a7388 --dialect listing --out msr/block-cell-gate-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7530-0x0a7548 --dialect listing --out msr/block-cell-gate-3.asm
;     python3 tools/cms-asm build msr/block-cell-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r34`, `%r35` and `%r36` all arrive holding 0x0018ab6c, put there by the comparison groups at
; 0x0a7000 and 0x0a7310, so the four numbers these blocks serve read one cell and not four. Bit 2
; of that cell is the whole test: base 0o05 with 13 in its destination field traps when its two
; sources agree and writes nothing when they differ, measured on a part in both ALU slots, so a
; cleared bit 2 leaves `#GP` and a set one reaches the call. The three callees are one per number,
; 0x0f11d0 being the routine `bounded-index.asm` holds. The fourth number has no callee and
; branches to the common exit after the same test. The register the guest reads as EAX is saved
; across each call, and `%r2` is copied into `%r41` on two of the three paths that call.

.dialect listing
.org 0x0a72e8

; ---- 0x8086_8023 ----
L_0a72e8:
        LSU   ld %r35,[%r34] ; sel=4                 ; sel= names the address space this access touches; the cell at 0x0018ab6c
        ALU1  or %r40,%r0,%zero                      ; the guest's EAX, put back after the call
        ;;                                           ; end of the group
        ALU1  or %r41,%r2,%zero                      ; the guest's EDX, which the callee takes as its operand
        ALU0  andi %r34,%r35,4                       ; bit 2
        ;;
        ALU0  000101000 %r13,%r34,%zero  {op=0x028}  ; traps when bit 2 is clear; 13 is x86's #GP vector
        BRU   call 0x0f15d0 {t=4}                    ; 0x8086_8023's routine
        ;;
        ALU0  or %r0,%r40,%zero
        BRU   br 0x0a6e48 {t=4}
        ;;

; ---- 0x0a7308-0x0a7348 omitted: the comparison group that reaches the two blocks below ----
.org 0x0a7348

; ---- 0x8086_8021 ----
L_0a7348:
        LSU   ld %r35,[%r35] ; sel=4
        ALU1  or %r40,%r0,%zero
        ;;
        ALU1  or %r41,%r2,%zero
        ALU0  andi %r34,%r35,4
        ;;
        ALU0  000101000 %r13,%r34,%zero  {op=0x028}
        BRU   call 0x0f11d0 {t=4}                    ; the routine bounded-index.asm holds
        ;;
        ALU0  or %r0,%r40,%zero
        BRU   br 0x0a6e48 {t=4}
        ;;

; ---- 0x8086_8022 ----
L_0a7368:
        LSU   ld %r35,[%r36] ; sel=4                 ; the same cell through a third register
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  or %r40,%r0,%zero
        ALU0  andi %r34,%r35,4
        ;;
        ALU0  000101000 %r13,%r34,%zero  {op=0x028}
        BRU   call 0x0f1418 {t=4}                    ; 0x8086_8022's routine, reached with no copy of %r2
        ;;
        ALU0  or %r0,%r40,%zero
        BRU   br 0x0a6e48 {t=4}
        ;;

; ---- 0x0a7388-0x0a7530 omitted: the LongRun handlers and the signature-check entries ----
.org 0x0a7530

; ---- 0x8086_8024, which calls nothing ----
L_0a7530:
        LSU   ld %r35,[%r34] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  andi %r34,%r35,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  000101000 %r13,%r34,%zero  {op=0x028}
        BRU   br 0x0a6e48 {t=4}
        ;;
