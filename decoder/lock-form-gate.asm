; Refuses a LOCK prefix on the operand forms of an opcode whose per-byte decode tag admits it
;
; CMS 4.5.2, 0x109790-0x109818, 0x108720-0x108770.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x109790-0x109818 --dialect listing --out decoder/lock-form-gate-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x108720-0x108770 --dialect listing --out decoder/lock-form-gate-2.asm
;     python3 tools/cms-asm build decoder/lock-form-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; %r29 carries the prefix state and %r32 the ModRM reg field, both filled before these windows,
; and %r21 carries the mod field times eight. The first window is the handler the table names for
; the one-byte opcode 0x81, whose eight operations the reg field picks: reg against 7 sends one
; path to a four-bit mask of %r29, and the mask goes to an operation whose destination field holds
; 6, x86's #UD vector. The second window reaches the same mask and the same operation where mod
; times eight equals 24, the register form. The operation taking each mask traps when its two
; sources differ, so a mask that keeps the bit is the refusal and a mask that clears it is not, and
; the vector it delivers is the 6 in its destination field. What the listing cannot show is where
; that polarity comes from: a planted bundle of this same operation, not this window.
.dialect listing
.org 0x109790

; ---- the reg field against 7 ----
        ALU1  addi %r46,%r34,4
        ALU0  or %r39,%zero,%zero
        ;;                                           ; end of the group
        LSU   ld.h %r39,[%r34] ; sel=49  {op=0x050}  ; sel= names the address space this access touches
        ALU1  000111000 %r13,%r37,%r24  {op=0x038}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        LSU   ld_hi.h %r39,[%r46] ; sel=49  {op=0x058}
        ALU1  subi %sink,%r32,7                      ; reg against 7
        ALU0  addi %r24,%r24,2
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or.h %r27,%r39,%zero  {op=0x138}
        ALU0  addi %r34,%r34,2
        BRU   br.eq L_109800 {t=5}                   ; a reg of 7 leaves for the mask below
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the other values of reg, which read no prefix state ----
        ALU0  nop  {op=0x148}
        BRU   call 0x1018b0 {t=4}
        ;;
        ALU1  andi_2.c %sink,%r32,4                  ; bit 2 of reg
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andi_2.c %sink,%r32,2
        BRU   br.eq 0x109818 {t=5}                   ; on the bit-2 test above, not on the test beside it
        ;;
        ALU0  andi_2.c %sink,%r32,1
        BRU   br.eq 0x109840 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xaa800048}           ; br.ne %r36  ; this word has no spelling in the listing dialect, so it carries its raw value
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  xor.c.h %r36,%r28,%r27  {op=0x11c}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;

; ---- the prefix state, and the refusal ----
L_109800:
        ALU1  andi %r46,%r29,4                       ; bit 2 of the prefix state, which a LOCK prefix sets at 0x112fc0
        ALU0  nop  {op=0x148}
        ;;
        ALU0  000100000 %r6,%r46,%zero  {op=0x020}   ; destination field 6 is x86's #UD vector
        BRU   call 0x101768 {t=4}
        ;;
        ALU0  sub_2.c.h %sink,%r28,%r27  {op=0x134}
        BRU   br 0x114700 {t=4}
        ;;

.org 0x108720

; ---- mod times eight against 24 ----
L_108720:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r38,%r32,8
        ALU0  subi %sink,%r21,24                     ; 24 is a mod of 3, the register form
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r46,%r33,2
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x108770 {t=5}                   ; a memory operand leaves here
        cmit
        ;;

; ---- the register form takes the same mask and the same refusal ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r41,%r32,14
        ALU0  andi %r42,%r29,4
        imm32 0x00000000
        ;;
        ALU1  or %r40,%r46,%r40
        ALU0  or %r38,%r38,%r41
        ;;
        ALU1  or %r39,%r38,%r40
        ALU0  000100000 %r6,%r42,%zero  {op=0x020}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr3 sr0,%r39  {op=0x1e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x1146d0 {t=4}
        cmit
        ;;
