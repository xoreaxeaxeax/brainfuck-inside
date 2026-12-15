; Writes a later shift's count operand with an encoding that has no established name
;
; CMS 4.5.2, 0x16d188-0x16d1c0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x16d188-0x16d1c0 --dialect listing --out disassembler/unnamed-encoding.asm
;     python3 tools/cms-asm build disassembler/unnamed-encoding.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The unnamed encoding's destination %r59 is read as a shift count by the `shl` at 0x16d1b0 and by
; nothing else in this window. Its low byte is not a quantity that shift consumes: bits 2-4 are the
; shift's opcode base less 16 and bits 0-1 are the shift's width, so 11 names a word-width left
; shift, and at all 369 sites this encoding has in an arithmetic slot in this image the shift its
; low byte names follows and takes the site's destination as its count. What the operation computes
; from %r40 is UNKNOWN: a reduction of %r40 to the count that shift needs and a control word the
; shifter decodes from %r40 together with those same field bits both fit every site, and no
; measurement on a part separates them. The `-1` on the subtraction is the sign reading of the byte
; 0xff, and which extension this encoding takes is not established, so the comparison is against -1
; or against 255. The `{t=4}` on the load is that word's own top three bits: a group's header sits
; in those bits of its second word, this is its fourth, and what a 4 means there is not established.
; Each name beside the nine bits rests on a different footing: the load on a measurement on a live
; part, the 8-bit add on x86's own decode table, the or on a sibling encoding that was measured, the
; subtraction on an argument about its own sites, and the branch on the type field its own word
; carries, which holds no opcode at all.

.dialect listing
.org 0x16d188
        ALU1  ori %r58,%zero,1                       ; 1, the word the shift below moves left
        ALU0  subi %sink,%r40,-1                     ; %sink discards the difference and keeps the condition the branch below reads
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld %r35,[%sp] ; sel=4  {t=4}           ; selector 4 is CMS's own private memory; sel= names the address space this access touches
        ALU1  001111011 %r59,%r40,11  {op=0x07b}     ; nine opcode bits where a name would be: this encoding has none
        ALU0  addi %r36,%sp,4                        ; the word the 1 above is stored to, at 0x16d1a8
        BRU   br.eq 0x16d268 {t=5}
        cmit
        cmit2
        ;;

; ---- the store, and the shift that reads the count ----
        ALU1  addi %r35,%sp,16
        ALU0  ori %r34,%r35,1
        cmit
        ;;
        LSU   st [%r36],%r58 ; sel=12
        ALU1  andi %r41,%r34,-7
        cmit
        ;;
        LSU   st [%r35],%zero ; sel=12  {t=4}
        ALU1  shl %r43,%r58,%r59                     ; the shift the encoding above writes the count for
        ALU0  addi %r36,%sp,12
        imm32 0x00000000
        cmit2
        ;;
