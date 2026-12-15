; Fills the page-class map from one constant that holds class 7 in each of its four bytes
;
; CMS 4.4.0#3, 0x123d70-0x123dd0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123d70-0x123dd0 --dialect listing --out isa/page-class-init.asm
;     python3 tools/cms-asm build isa/page-class-init.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r40` arrives from outside the window and, shifted right 12, is what the end of the fill is
; formed from; the two callers at `0x0b3ea0` and `0x0b4c70` each set it in the group that calls, one
; from a stack word and one from the cell at selector 20 index 35. Whether the fill reaches the
; whole map turns on that argument being the extent the allocator sized the map by, which these
; operations do not show; `page-class-base.asm` carries that computation. The cell the base comes
; from is at selector 21, on-die local data, while the words the loop writes go to selector 28,
; CMS's own memory. The compare in the guard's group tests the word at `0x0018ac5c`, zero in this
; image and loaded at four further sites, and nothing in the window reads its result. That compare
; and the unnamed `ALU1` encoding beside it both name `%r31` as their destination, under opcodes
; whose destination field this project has not resolved.

.dialect listing
.org 0x123d70
L_123d70:

; ---- the base, the end and the fill value ----
        LSU   ldi %r58,[sel21:95]  {t=4}             ; the map's base, from the cell page-class-base.asm stores
        ALU1  shri %r42,%r40,12                      ; one byte to each 4 KiB page
        ALU0  addil %r41,%zero,0x0018ac5c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018ac5c
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  add %r39,%r42,%r58                     ; the end the fill runs to
        ALU0  oril %r34,%zero,0x000fffff  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; a megabyte less one
        imm32 0x000fffff
        cmit2
        ;;
        LSU   ld %r38,[%r41] ; sel=20  {t=4}         ; CMS's own memory; sel= names the address space this access touches
        ALU1  sub %sink,%r58,%r39                    ; %sink discards the result and keeps the condition it sets
        ALU0  oril %r60,%zero,0x38383838  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x38383838
        cmit2
        ;;

; ---- the guard ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  000111000 %r31,%r40,%r34  {op=0x038}   ; nine opcode bits where a name would be: this encoding has none
        ALU0  000100000 %r31,%r38,%zero  {op=0x020}
        BRU   br.nb 0x123dd0 {t=5}                   ; the base at or above the end leaves the map untouched
        cmit
        cmit2
        ;;
L_123db0:

; ---- the fill ----
        LSU   st [%r58],%r60 ; sel=28  {t=4}         ; four pages' class bytes to a word
        ALU1  addi %r58,%r58,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  sub %sink,%r58,%r39
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.b L_123db0 {t=5}
        cmit
        ;;
