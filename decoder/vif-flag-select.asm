; Writes the bit at x86's VIF position from the interrupt-flag bit of a merged flags word
;
; CMS 4.5.2, 0x097a30-0x097a38, 0x097ac0-0x097b20.
;     # one command a piece, in this order
;     python3 tools/cms-asm emit cms-4.5.2.image 0x97a30-0x97a38 --dialect listing --out decoder/vif-flag-select-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x97ac0-0x97b20 --dialect listing --out decoder/vif-flag-select-2.asm
;     python3 tools/cms-asm build decoder/vif-flag-select.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The first piece is the read of sr0 that the second piece's four uses of %r32 all reach: no
; operation between the two pieces writes %r32, and the three calls between them go to `0x0965f0`,
; whose two return paths write %r40 and not %r32. %r40 is therefore a halfword that routine loads
; through selector 32. The merge is three operations: the flags copy is xored against %r40, the
; difference has bits 17, 19 and 20 forced to zero, and the xor back puts %r40's bits everywhere
; except those three. Bit 9 of the merged word is the condition both selects take, so the bit at
; x86's VIF position ends as the interrupt-flag bit of the word the call fetched, and bits 17, 19
; and 20 are the three the merge keeps from the copy sr0 held. The mask on bit 8 beside the first
; select is read past the end of this window.

.dialect listing
.org 0x097a30

; ---- the flags copy both of the sites below read ----
        ALU1  rdsr %r32,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  subi %sink,%r45,1
        ;;                                           ; end of the group

; ---- 0x097a38-0x097ac0 omitted: the privilege checks, and three calls that fetch the word ----

; ---- %r40's bits except 17, 19 and 20 ----
.org 0x097ac0
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  xor %r35,%r32,%r40                     ; the bits the fetched word and the copy disagree on
        ALU0  oril %r45,%r32,0x00080000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the copy with bit 19 set
        imm32 0x00080000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  andil %r59,%r35,0xffe5ffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 17, 19 and 20 dropped from that difference
        imm32 0xffe5ffff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  xor %r42,%r32,%r59                     ; so the merged word keeps those three from the copy
        ALU0  addil %r36,%zero,0x00238038  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00238038
        ;;

; ---- bit 9 of that word decides bit 19 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  andil_2.c %sink,%r42,0x00000200  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 9, x86's interrupt flag
        imm32 0x00000200
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r44,%r32,%r45                  ; bit 9 clear picks the copy, set picks it with bit 19 set
        ALU0  andil %r58,%r42,0x00000100  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 8, read past this window
        imm32 0x00000100
        ;;
        ALU0  andil %r43,%r44,0xfff7ffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the same word with bit 19 cleared
        imm32 0xfff7ffff
        ;;
        ALU1  sel.c2 %r32,%r43,%r44                  ; on the same condition, so bit 19 ends as bit 9 was
        ALU0  nop  {op=0x148}
        ;;
