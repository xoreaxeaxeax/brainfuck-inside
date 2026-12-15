; Splits the ModRM byte into three fields and indexes one of two addressing tables with two of them
;
; CMS 4.5.2, 0x1147b0-0x114838, 0x112d70-0x112d90.
;     # one command a piece, joined in this order with the lines that name
;     # which dispatch path each one is on
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1147b0-0x114838 --dialect listing --out decoder/modrm-byte-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x112d70-0x112d90 --dialect listing --out decoder/modrm-byte-2.asm
;     python3 tools/cms-asm build decoder/modrm-byte.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One ModRM byte is fetched through selector 49, the interpreter's opcode fetch, and cut into
; three fields, and mod*8 | rm is an index of 0 to 31 into one of two tables 96 bytes apart. The
; two pieces are the interpreter's two dispatch paths: on the dispatch loop's path the two
; candidate bases are already in %r38 and %r40, which that loop fills from a run-time cell and
; its own +96, so the select here only chooses between them; on the prefix path they are built
; from a long immediate, and the three fields were cut above the window. Which base a path takes
; is bit 1 of the handler word the dispatch loaded, and the one operation that reads the word
; this table hands back has no established name.

.dialect listing
.org 0x1147b0

; ---- the byte the dispatch loop's path fetches, cut into three fields ----
L_1147b0:
        LSU   ld_2.b %r31,[%r34] ; sel=49  {op=0x040}  ; the ModRM byte; sel= names the address space this access touches
        ALU1  sel.c2 %r38,%r38,%r40                  ; one of the two table bases, on a condition this window does not set
        ALU0  000110000 %r13,%r39,%r24  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        imm32 0x00000000
        ;;                                           ; end of the group
        LSU   sti [sel13:138],%r44
        ALU1  shri %r32,%r31,3                       ; the byte down three, which puts mod*8 and reg in one register
        ALU0  andi %r33,%r31,7                       ; rm
        imm32 0x00000000
        ;;
        ALU1  andi %r21,%r32,24                      ; mod times eight
        ALU0  addi %r34,%r34,1
        ;;
        ALU1  or_f2 %r29,%zero,{lo8=0x00}
        ALU0  or %r44,%r33,%r21                      ; mod*8 | rm, the index into the table
        ;;

; ---- the index, and the register form's early return ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  scaled_index %r44,%r44,%r38            ; four times the index, added to the base
        ALU0  subi %sink,%r21,24                     ; a mod of 3, which is the register form
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r24,%r24,1
        ALU0  andi %r32,%r32,7                       ; reg, which a handler shared by two opcodes tests
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq  ; the register form returns before the table is read
        cmit
        ;;

; ---- the table word ----
        LSU   ld %r44,[%r44] ; sel=20                ; the table word, out of CMS's private memory
        ALU1  nop  {op=0x148}
        ;;
        ALU1  111111000 %r0,%r58,%r44  {op=0x1f8}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x2000000 {t=0}                     ; ret
        ;;

.org 0x112d70

; ---- the prefix path, where the two bases come from a long immediate ----
        ALU0  addil %r43,%zero,0x0018e8fc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the first table's base, formed from %zero
        imm32 0x0018e8fc
        ;;
        ALU1  addi %r44,%r43,96                      ; and the second, 96 bytes on
        ALU0  andi_2.c %sink,%r35,2                  ; bit 1 of the handler word, which chooses between them
        ;;
        ALU1  sel.c2 %r45,%r43,%r44
        ALU0  or %r44,%r33,%r21                      ; the same index, cut above this window
        ;;
        ALU1  scaled_index %r33,%r44,%r45            ; four times it, off the chosen base
        ALU0  nop  {op=0x148}
        ;;
