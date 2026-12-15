; Divides by one quotient bit per step, on a chain whose length the operand widths select
;
; CMS 4.5.2, 0x0984f0-0x0985a0, 0x0986a0-0x0986c0.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0984f0-0x0985a0 --dialect listing --out emulator/divide-chain-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0986a0-0x0986c0 --dialect listing --out emulator/divide-chain-2.asm
;     python3 tools/cms-asm build emulator/divide-chain.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Operands that both fit in a byte take eight steps, operands that fit in a halfword sixteen, and
; any other pair thirty-two. The eight steps are shown whole; the other two chains continue past
; the end of the piece that starts them, and each of the three ends by writing `%r0` and `%r2`, the
; two registers the entry reads. A special register is read once at the entry and written back
; before each of the three returns. What sends a call to the thirty-two steps is not established
; here: the branch cannot read a condition produced in its own group, which leaves the zero test on
; `%r2` two groups above it and, one group above it, an encoding the disassembler has no name for.

.dialect listing
.org 0x0984f0
L_0984f0:

; ---- the two operands in one word ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r60,%r0,%r40                       ; both operands in one word, which both width tests read
        ALU0  sub %sink,%r2,%zero
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU1  rdsr %r59,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  000101000 %r0,%r40,%zero  {op=0x028}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        ALU0  000111000 %r0,%r40,%r2  {op=0x038}
        BRU   br.ne L_098580 {t=5}                   ; to the thirty-two steps
        ;;

; ---- the byte test ----
        ALU0  subil %sink,%r60,0x000000ff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000ff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x0986a0 {t=5}                  ; past a byte: on to the halfword test
        ;;

; ---- eight steps ----
        ALU1  shl_f1.c %r36,%r0,{lo8=0x01}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  divstep.b %r34,%r2,%r40  {op=0x068}    ; one quotient bit, in the byte-wide form of the step
        ALU0  shl1s_f1.c %r35,%r36,{lo8=0x01}        ; the shift that collects that bit
        ;;
        ALU1  divstep.b %r45,%r34,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r60,%r35,{lo8=0x01}
        ;;
        ALU1  divstep.b %r43,%r45,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r44,%r60,{lo8=0x01}
        ;;
        ALU1  divstep.b %r41,%r43,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r42,%r44,{lo8=0x01}
        ;;
        ALU1  divstep.b %r38,%r41,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r39,%r42,{lo8=0x01}
        ;;
        ALU1  divstep.b %r36,%r38,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r37,%r39,{lo8=0x01}
        ;;
        ALU1  divstep.b %r34,%r36,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r35,%r37,{lo8=0x01}
        ;;
        ALU1  divstep.b %r2,%r34,%r40  {op=0x068}
        ALU0  shl1s_f1 %r0,%r35,{lo8=0x01}           ; the form carrying no condition, which is where a chain ends
        ;;

; ---- the special register, and the return ----
        ALU1  wrsr sr0,%r59  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_098580:

; ---- thirty-two steps ----
        ALU1  shli.c %r41,%r0,1
        ALU0  nop  {op=0x148}
        ;;
        ALU1  divstep %r38,%r2,%r40
        ALU0  shl1s.c %r39,%r41,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;

; ---- 0x0985a0-0x0986a0 omitted: the rest of the thirty-two steps, and the return after them ----
.org 0x0986a0
L_0986a0:

; ---- the halfword test ----
        ALU0  subil %sink,%r60,0x0000ffff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000ffff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x098580 {t=5}                  ; past a halfword: to the thirty-two steps
        ;;

; ---- sixteen steps ----
        ALU1  shl_f2.c %r41,%r0,{lo8=0x01}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  divstep.h %r38,%r2,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r39,%r41,{lo8=0x01}
        ;;
