; Validates that an update file matches the platform it is applied to
;
; CMS 4.5.2, 0x0b03d0-0x0b0440.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b03d0-0x0b0440 --dialect listing --out update/platform-gate.asm
;     python3 tools/cms-asm build update/platform-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A mask and an expected value are read out of the file's own header, the mask is anded with
; a word of platform state, and the result is compared against the expected value. The same
; shape runs twice over two pairs of header words. Both comparisons fail to one exit, which
; writes status 4, so a caller learns that a pair disagreed and not which.

.dialect listing
.org 0x0b03d0
L_0b03d0:

; ---- the header, and the state it is checked against ----
        LSU   ldi %r58,[sel20:157]  {t=4}            ; the parser's state
        ALU1  addi %r40,%sp,72
        ALU0  addi %r43,%sp,104
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r38,%sp,108
        ALU0  addil %r59,%r58,0x00000428  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the header inside it
        imm32 0x00000428
        cmit2
        ;;
        LSU   ld %r42,[%r43] ; sel=20                ; sel= names the address space this access touches
        ALU1  addi %r45,%r59,4
        cmit
        ;;
        LSU   ld %r41,[%r59] ; sel=20
        ALU1  addi %r35,%sp,76
        cmit
        ;;

; ---- the first pair: mask the state, compare ----
        LSU   ld %r39,[%r40] ; sel=20
        ALU1  and %r44,%r41,%r42                     ; mask the state with the file's mask
        cmit
        ;;
        LSU   ld %r36,[%r45] ; sel=20
        ALU1  sub_2.c %sink,%r44,%r39                ; against the file's expected value
        cmit
        ;;
        LSU   ld %r37,[%r38] ; sel=20  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0b0438 {t=7}                   ; disagree -> the error exit
        cmit
        cmit2
        ;;

; ---- the second pair, the same shape ----
        LSU   ld %r34,[%r35] ; sel=20
        ALU1  and %r60,%r36,%r37                     ; the second mask
        cmit
        ;;
        ALU1  sub_2.c %sink,%r60,%r34
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  or %r44,%r60,%zero
        BRU   br.eq 0x0b0440 {t=7}
        cmit
        ;;
L_0b0438:
        ALU0  ori %r40,%zero,4
        BRU   br 0x0ae380 {t=4}
        cmit
        ;;
