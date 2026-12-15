; Scales a guest operand by the record size and tests it against 63 before the first load
;
; CMS 4.4.0#3, 0x0f11d0-0x0f1250.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f11d0-0x0f1250 --dialect listing --out msr/bounded-index.asm
;     python3 tools/cms-asm build msr/bounded-index.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r41` holds the guest's EDX on entry, copied from `%r2` by the one handler that calls this
; routine. 76 is the record size this chapter states for the array. The comparison against 63
; discards to `%sink` and nothing between it and the branch does, so that branch is the bound's
; exit and it stands before both loads. The array's base is materialized here too, and the two
; addresses the loads use come from encodings this project has not named, so what joins that
; base to the scaled operand is not visible here.

.dialect listing
.org 0x0f11d0
L_0f11d0:

; ---- the operand scaled by the record size ----
        ALU1  scaled_index %r43,%r41,%r41            ; five times the operand
        ALU0  addi %sp,%sp,-16
        ;;                                           ; end of the group
        ALU1  shli %r39,%r43,2                       ; twenty
        ALU0  addi %r60,%sp,4
        ;;
        LSU   st [%sp],%r28 ; sel=12                 ; sel= names the address space this access touches
        ALU1  sub_2 %r38,%r39,%r41                   ; nineteen
        ALU0  addil %r42,%zero,0x0024fcd0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the record array's base
        imm32 0x0024fcd0
        ;;
        LSU   st [%r60],%r27 ; sel=12
        ALU1  shli %r59,%r38,2                       ; and seventy-six, the record size
        ALU0  addi %r45,%sp,8
        imm32 0x14b00000
        ;;
        ALU1  000010011 %r58,%r59,-86  {op=0x013}    ; nine opcode bits where a name would be: this encoding has none
        ALU0  addi %r44,%sp,12
        ;;

; ---- the bound ----
        LSU   st [%r45],%r26 ; sel=12
        ALU1  subi %sink,%r41,63                     ; the operand against the last index the array holds
        ;;
        LSU   st [%r44],%r25 ; sel=12
        ALU1  000011010 %r34,%r59,{lo8=0xa8}  {op=0x01a}  ; the same, and the second load's address
        ALU0  or %r40,%zero,%zero
        imm32 0x14b00000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r28,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register
        ALU0  addil %r27,%zero,0x0022ed18  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022ed18
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r35,%r42,32
        ALU0  or %r26,%r41,%zero
        BRU   br.nbe 0x0f1340 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the two loads ----
        LSU   ld %r37,[%r58] ; sel=4
        ALU1  or %r41,%r27,%zero
        ;;
        LSU   ld %r40,[%r34] ; sel=4
        ALU1  sub %sink,%r37,%zero
        ;;
