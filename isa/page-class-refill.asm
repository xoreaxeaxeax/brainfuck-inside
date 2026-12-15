; Fills the page classes for pages 0x80 to 0xff from one constant that holds class 4 in each of its four bytes
;
; CMS 4.4.0#3, 0x123dd0-0x123e30, 0x123ed0-0x123f18.
;     # one command a piece, joined in this order with the banner that names the second
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123dd0-0x123e30 --dialect listing --out isa/page-class-refill-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123ed0-0x123f18 --dialect listing --out isa/page-class-refill-2.asm
;     python3 tools/cms-asm build isa/page-class-refill.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The cursor and the end come from the cell at selector 21 index 95 that `page-class-base.asm`
; stores, plus 0x80 and plus 0x100, so the 128 bytes this fill covers are the classes of pages 0x80
; through 0xff. The select below them takes the constant: it answers the compare two groups above
; it, which puts the cursor under the end, and the three conditions class 1 has not been separated
; into agree on that pair. Inside the loop a select of the same class reloads the cell each pass
; and answers the compare the back branch reads, so the base replaces the constant only on the pass
; that leaves. The store puts four pages' class bytes in a word. Two device cells are written in
; the first piece and the address 0x0018ac5c is formed twice with nothing in either piece loading
; from it.

.dialect listing
.org 0x123dd0
L_123dd0:

; ---- the cursor, the end and the fill value ----
        LSU   ldi %r43,[sel21:95]  {t=4}             ; the map's base
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r34,%zero,0x20202020  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; class 4 in each of four bytes
        imm32 0x20202020
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r39,%r43,0x00000100  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the byte after page 0xff
        imm32 0x00000100
        cmit2
        ;;
        LSU   sti [sel14:49],%zero  {t=4}            ; a device cell, written on the way past
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r58,%r43,0x00000080  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; page 0x80's byte
        imm32 0x00000080
        cmit2
        ;;
        LSU   sti [sel14:57],%zero  {t=4}
        ALU1  sub %sink,%r58,%r39                    ; %sink discards the result and keeps the condition it sets
        ALU0  addil %r41,%zero,0x0018ac5c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; nothing in either piece loads from it
        imm32 0x0018ac5c
        cmit2
        ;;
        LSU   ldi %r42,[sel21:95]  {t=4}
        ALU1  shri %r59,%r40,12
        ALU0  oril %r38,%zero,0xfffff067  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff067
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel.c1 %r60,%r34,%r42  {op=0x198}      ; the constant, on the compare two groups above
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.b 0x123ed0 {t=5}
        cmit
        cmit2
        ;;

; ---- the fill, at that branch's target ----
.org 0x123ed0
L_123ed0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  shri %r59,%r40,12
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r58],%r60 ; sel=28  {t=4}         ; sel= names the address space this access touches
        ALU1  addi %r58,%r58,4
        ALU0  addil %r41,%zero,0x0018ac5c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018ac5c
        cmit2
        ;;
        LSU   ldi %r34,[sel21:95]  {t=4}             ; the base again, which the select below may take
        ALU1  sub %sink,%r58,%r39
        ALU0  oril %r38,%zero,0xfffff067  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff067
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel.c1 %r60,%r60,%r34  {op=0x198}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.b L_123ed0 {t=5}                    ; the same compare the select beside it answers
        cmit
        cmit2
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x123e30 {t=4}
        cmit
        ;;

