; Loads a page's class byte and tests bit 5 at the two sites that go on to clear it
;
; CMS 4.4.0#3, 0x090700-0x090728, 0x0ce890-0x0ce8c0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x90700-0x90728 --dialect listing --out isa/page-class-bit-test-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0xce890-0xce8c0 --dialect listing --out isa/page-class-bit-test-2.asm
;     python3 tools/cms-asm build isa/page-class-bit-test.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each piece loads the class byte of one page, at an index the operations above its window
; compute, and the fall-through at its end is the path that reaches the `andil 0x000000df` of
; `page-class-clear-sites.asm`. Each piece also compares the page's address against the
; local-data cell at index 96 and zeroes `%r45`, and the block its first branch reaches tests that
; register and rejoins the same clear. Neither window writes to memory.

.dialect listing
.org 0x090700

; ---- the byte, and the bit tested out of it ----
        LSU   ld.b %r41,[%r39] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU1  shr_f1 %r39,%r41,{lo8=0x05}            ; bit 5 of the class byte down to bit 0
        ALU0  sub %sink,%r44,%r58                    ; the page's address against the cell at index 96
        ;;
        ALU1  xori %r38,%r39,-1                      ; inverted, so the andi below keeps a clear bit 5
        ALU0  or %r45,%zero,%zero
        ;;
        ALU0  andi_2.c %sink,%r38,1
        BRU   br.nb 0x090748 {t=5}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x090790 {t=5}                   ; taken where bit 5 is clear
        ;;

; ---- the same test at the second site, through selector 20 ----
.org 0x0ce890
        LSU   ld.b %r38,[%r37] ; sel=20  {op=0x050}
        ALU1  or %r4,%r42,%zero
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ldi %r42,[sel21:96]
        ALU1  shr_f1 %r37,%r38,{lo8=0x05}
        cmit
        ;;
        ALU1  xori %r36,%r37,-1
        ALU0  sub_2.c %sink,%r41,%r42
        cmit
        ;;
        ALU1  andi %r35,%r36,1
        ALU0  or %r45,%zero,%zero
        cmit
        ;;
        ALU0  sub_2.c %sink,%r35,%zero
        BRU   br.nb 0x0ce908 {t=7}
        cmit
        ;;
        ALU0  addi %r34,%r2,4
        BRU   br.eq 0x0ce918 {t=7}                   ; taken where bit 5 is set
        cmit
        ;;
