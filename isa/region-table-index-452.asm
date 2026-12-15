; Reads the same (start, end) pair out of 4.5.2's region table, from the operations 4.4.0#3 runs
;
; CMS 4.5.2, 0x0aaf30-0x0aaf80.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0aaf30-0x0aaf80 --dialect listing --out isa/region-table-index-452.asm
;     python3 tools/cms-asm build isa/region-table-index-452.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The 4.4.0#3 half of this pair is `region-table-index.asm`, `0x0a7c70-0x0a7cc0`, the same 0x50
; bytes. Four of the twenty words differ between the two windows and sixteen are identical:
;
;     +0x00   4.4.0#3 14b00000    4.5.2 00000000
;     +0x04   4.4.0#3 14b00000    4.5.2 14800003
;     +0x10   4.4.0#3 0018255c    4.5.2 00189d54
;     +0x40   4.4.0#3 a8014f9d    4.5.2 a80155f5
;
; `+0x10` is the base constant, the only difference the ISA chapter's sentence claims. `+0x40` is
; the conditional branch, and its target is `+0x78` from the window's start on both builds --
; `0x0a7ce8` there, `0x0aafa8` here -- so as a label the two are the same operation. The two words
; at `+0x00` and `+0x04` are the leading bundle, which carries no operation `cms-dis` names on
; either build; what the difference between those encodings means is UNKNOWN.
;
; So "matches operand for operand, with only the base constant differing" holds for every operation
; the two windows print, and the byte-level difference is four words rather than one.

.dialect listing
.org 0x0aaf30
L_0aaf30:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r41,%r41,3
        ALU0  addil %r39,%zero,0x00189d54  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00189d54
        ;;
        LSU   st [%sp],%r25 ; sel=12
        ALU1  scaled_index8 %r36,%r40,%r39
        ;;
        ALU1  shli %r37,%r40,3
        ALU0  subi %sink,%r41,1
        ;;
        ALU1  addk %r34,%r37,%r39,+4  {op=0x009}
        ALU0  or %r35,%r40,%zero
        ;;
        LSU   ld %r40,[%r36] ; sel=4
        ALU1  rdsr %r25,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        LSU   ld %r38,[%r34] ; sel=4
        ALU1  ori %r45,%zero,8
        ALU0  andi %r42,%r42,7
        BRU   br.eq 0x0aafa8 {t=5}
        cmit
        ;;
