; Builds a copy count from one byte of a record and copies that many bytes
;
; CMS 4.5.2, 0x0f3d90-0x0f3e40.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f3d90-0x0f3e40 --dialect listing --out vulnerabilities/overrun-b.asm
;     python3 tools/cms-asm build vulnerabilities/overrun-b.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A byte at offset 21 of the record is zero-extended, rounded up by three and shifted right by
; two, which converts a byte length into a count of words. That count then bounds a loop that
; moves one byte per pass, so each unit the count stands for is spent on a byte instead.

.dialect listing
.org 0x0f3d90
        ALU0  or %r59,%r45,%zero
        BRU   br.lt.s 0x0f3f38 {t=5}
        ;;                                           ; end of the group
L_0f3d98:

; ---- one byte moved into the record ----
        ALU1  or %r36,%r34,%zero
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r39,[%r36] ; sel=4  {op=0x050}   ; a byte of the source
        ALU1  addi %r34,%r41,20
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r34],%r39 ; sel=12  {op=0x044}  ; into the record at 20
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r35,%r41,21
        ALU0  nop  {op=0x148}
        ;;
L_0f3dd0:

; ---- the count, built from a byte of the record ----
        ALU1  or %r37,%r35,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r37,[%r35] ; sel=4  {op=0x050}   ; the length byte
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  zxtb %r36,%zero,%r37                   ; zero-extended, so at most 255
        ;;
        ALU1  addi %r35,%r36,3                       ; rounded up
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sari %r60,%r35,2                       ; bytes to words
        ALU0  or %r59,%r40,%zero
        ;;
        ALU1  addi %r34,%r41,21
        ALU0  sub %sink,%r60,%zero                   ; is the count zero
        ;;
        ALU0  addi %r58,%r41,22
        BRU   br.eq 0x0f3f68 {t=5}                   ; nothing to copy -> skip
        ;;
L_0f3e08:

; ---- the copy, one byte a pass ----
        LSU   ld_2.b %r39,[%r59] ; sel=32  {op=0x040}  ; one byte from the source
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r58],%r39 ; sel=12  {op=0x044}  ; one byte into the destination
        ALU1  addi %r59,%r59,1                       ; advance the source
        ;;
        ALU1  subi %r60,%r60,1                       ; one off the count
        ALU0  nop  {op=0x148}
        ;;
        ALU0  addi %r58,%r58,1                       ; advance the destination
        BRU   br.ne L_0f3e08 {t=5}
        ;;
        ALU0  addi %r34,%r41,21
        BRU   br 0x0f3f68 {t=4}
        ;;
L_0f3e38:
        LSU   ld %r39,[%r42] ; sel=4                 ; sel= names the address space this access touches
        ALU1  addi %r36,%r41,4
        ;;
