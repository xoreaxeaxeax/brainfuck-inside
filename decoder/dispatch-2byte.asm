; Reads a second opcode byte and indexes it against the raised row base
;
; CMS 4.5.2, 0x112e58-0x112ec0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x112e58-0x112ec0 --dialect listing --out decoder/dispatch-2byte.asm
;     python3 tools/cms-asm build decoder/dispatch-2byte.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The entry is reached from the prefix handlers and from the `0x0f` escape, so a two-byte opcode
; and a prefixed one arrive at the same lookup. What separates them is the base each of those
; paths left behind, which this window indexes and does not set.

.dialect listing
.org 0x112e58
L_112e58:
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group

; ---- the second opcode byte ----
        LSU   ld_2.b %r35,[%r34] ; sel=49  {op=0x040}  ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  or.b %r31,%r35,%zero  {op=0x138}       ; the byte, through a byte-wide move
        ALU0  nop  {op=0x148}
        ;;
        ALU1  scaled_index %r45,%r31,%r36            ; four times the byte, added to the base the escape raised
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- the handler word, from the raised row ----
        LSU   ld %r35,[%r45] ; sel=4
        ALU1  xori %r45,%r29,-1
        ;;
        ALU1  wrsr sr58,%r35  {w=3}  {t=2}           ; sr58 is the link register, so the return below enters the handler
        ALU0  or %r45,%r35,%r45
        ;;
        ALU1  andi %r45,%r45,4
        ALU0  addi %r34,%r34,1                       ; the x86 instruction pointer, past the byte
        ;;
        ALU1  addi %r45,%r8,14
        ALU0  000101000 %r6,%r45,%zero  {op=0x028}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        ALU1  sub %sink,%r45,%r8
        ALU0  addi %r24,%r24,1
        ;;

; ---- the form tag, and the three ways out ----
        ALU0  andi_2.c %sink,%r35,3                  ; the form tag packed into the low bits
        BRU   br.nbe 0x112f10 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x112ee8 {t=4}
        ;;
