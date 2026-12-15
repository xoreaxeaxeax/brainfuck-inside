; Folds the subtract's constant together with the ModRM register fields and writes the result to a special register
;
; CMS 4.5.2, 0x108d70-0x108d80, 0x1087d0-0x108820.
;     # one command a piece, the entry first and then the point it branches to
;     python3 tools/cms-asm emit cms-4.5.2.image 0x108d70-0x108d80 --dialect listing --out demos/opcode-swap/subtract-handler-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1087d0-0x108820 --dialect listing --out demos/opcode-swap/subtract-handler-2.asm
;     python3 tools/cms-asm build demos/opcode-swap/subtract-handler.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The first piece is where the one-byte table's entry for `SUB r32,r/m32` points. Eight points in
; the interpreter branch into the second piece, this one among them, each from a single operation
; carrying a constant of its own, so nothing below that branch is the subtract's. `%r21`, `%r32`
; and `%r33` hold the ModRM byte's mode, register and r/m fields, and `%r29` records which prefixes
; the instruction has carried; all four are set above this window. What reads bank 3's `sr0` is not
; here, and the `MOVSB` handler writes that same register before each of its two guest accesses.

.dialect listing
.org 0x108d70

; ---- the entry the swapped word names ----
        ALU0  oril %r40,%zero,0x13400003  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the subtract's constant
        imm32 0x13400003
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br 0x1087d0 {t=4}
        ;;

.org 0x1087d0

; ---- the register form, and where the memory forms leave ----
L_1087d0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r38,%r32,8
        ALU0  subi %sink,%r21,24                     ; a mod of 3, which is the register form
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r46,%r33,2
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x108820 {t=5}                   ; the memory forms leave here
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the word, and the register it is written to ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r41,%r32,14
        ALU0  andi %r42,%r29,4
        imm32 0x00000000
        ;;
        ALU1  or %r40,%r46,%r40                      ; the constant, with the r/m field in it
        ALU0  or %r38,%r38,%r41                      ; the register field, at both of the places it lands
        ;;
        ALU1  or %r39,%r38,%r40                      ; the two halves into one word
        ALU0  000100000 %r6,%r42,%zero  {op=0x020}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr3 sr0,%r39  {op=0x1e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x1146d0 {t=4}                      ; back into the interpreter's instruction fetch
        cmit
        ;;
