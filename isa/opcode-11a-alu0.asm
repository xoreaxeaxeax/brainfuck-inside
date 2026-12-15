; Carries the image's one ALU0 operation of an opcode the table records in ALU1 alone, beside the store that reads its result
;
; CMS 4.5.2, 0x15f510-0x15f580.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x15f510-0x15f580 --dialect listing --out isa/opcode-11a-alu0.asm
;     python3 tools/cms-asm build isa/opcode-11a-alu0.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The ALU0 slot of the group at `0x15f530` holds opcode 0x11a, which the opcode table records in
; ALU1 alone, so the mnemonic on that line is the name of the other slot's record. Two halfword
; fields of the structure `%r40` addresses are written across the window: the one at offset 24
; takes the low twelve bits of `%r42`, replaced by the byte `0xff` where all twelve are set, and
; the one at offset 26 takes `%r42` shifted right twelve and xored with that same byte. The two
; groups between those stores are the branch target's setup and reach neither field.

.dialect listing
.org 0x15f510
L_15f510:

; ---- the field addresses and the all-ones mask ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r44,%r40,24                      ; the halfword field the low twelve bits are stored to
        ALU0  110000010 %r43,%zero,{lo8=0x00}  {op=0x182}  ; nine opcode bits where a name would be: this encoding has none
        imm32 0x00000fff
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- both halves of the value, and the store of the low twelve ----
        ALU1  shri %r37,%r42,12
        ALU0  and.h %r39,%r42,%r43  {op=0x120}
        cmit
        ;;
        ALU1  or_f2 %r34,%zero,{lo8=0xff}            ; the byte written in place of all-ones low bits
        ALU0  sub.h %sink,%r39,%r43  {op=0x170}
        cmit
        ;;
        LSU   st.h [%r44],%r39 ; sel=28  {op=0x044}  {t=4}  ; sel= names the address space this access touches
        ALU1  addi %r35,%r40,26                      ; the halfword field the ALU0 result is stored to
        ALU0  xor_f2 %r36,%r37,{lo8=0xff}  {op=0x11a}  ; opcode 0x11a in ALU0, which the table records in ALU1 alone
        BRU   br.ne L_15f550 {t=5}
        cmit
        cmit2
        ;;
        LSU   st.h [%r44],%r34 ; sel=28  {op=0x044}  {t=4}  ; 0xff in place of the twelve set bits
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;

; ---- the branch target's setup, then the store of the ALU0 result ----
L_15f550:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  shri %r42,%r41,26
        ALU0  addil %r39,%zero,0x00237198  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237198
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r43,%r40,19
        ALU0  andi_2.c %r60,%r42,3
        imm32 0x00000000
        cmit2
        ;;
        LSU   st.h [%r35],%r36 ; sel=28  {op=0x044}  {t=4}  ; the ALU0 result into the second field
        ALU1  subi %sink,%r60,2
        ALU0  addi %r38,%r39,8
        BRU   br.eq 0x15f5d0 {t=5}
        cmit
        cmit2
        ;;
