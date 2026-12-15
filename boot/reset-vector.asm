; Carries the two immediates an x86 reset vector is summed from, and the two sums that take them
;
; CMS 4.5.2, 0x0b79a0-0x0b79b0, 0x0b7ac0-0x0b7ad0, 0x0ba3d0-0x0ba3f0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b79a0-0x0b79b0 --dialect listing --out boot/reset-vector-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b7ac0-0x0b7ad0 --dialect listing --out boot/reset-vector-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ba3d0-0x0ba3f0 --dialect listing --out boot/reset-vector-3.asm
;     python3 tools/cms-asm build boot/reset-vector.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0xfffffff0 is the address an x86 part fetches its first instruction from. Both halves of it
; are long immediates built from `%zero`, so the word a store has to change is the operation's
; own; 0x000f0000 written over the code-segment base moves the first fetch to the F-segment
; alias, which the chapter records. Both sums read the same two registers, so a change to either
; immediate reaches both, and what reads `%r40` and `%r35` afterwards is not in this window.

.dialect listing
.org 0x0b79a0

; ---- the offset ----
        LSU   sti [sel29:30],%r34  {t=4}             ; a cell of on-die local data written in the same group; sel= names the address space this access touches
        ALU1  101111011 %r0,%r33,1  {op=0x17b}  {t=2}
        ALU0  oril %r8,%zero,0x0000fff0  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the reset offset, 16 bytes below the top of a segment
        imm32 0x0000fff0
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- 0x0b79b0-0x0b7ac0 omitted: the groups between the two immediates ----
.org 0x0b7ac0

; ---- the base ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr1 sr18,%r38  {op=0x0e8}  {w=3}  {t=2}  ; a special register written in the same group
        ALU0  oril %r11,%zero,0xffff0000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the reset code-segment base
        imm32 0xffff0000
        cmit2
        ;;

; ---- 0x0b7ad0-0x0ba3d0 omitted: the routines between them and the sum ----
.org 0x0ba3d0

; ---- and the two groups that sum them ----
        ALU0  add %r40,%r11,%r8                      ; base plus offset: 0xfffffff0
        BRU   br.ne 0x0ba488 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x82800144}           ; call.m module=0,slot=324  ; a module-relative call between the two sums
        cmit
        ;;
        ALU1  addi %r45,%r61,20
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  add %r35,%r11,%r8                      ; and the same sum again, into a second register
        ALU0  sub %sink,%r61,%zero
        cmit
        ;;
