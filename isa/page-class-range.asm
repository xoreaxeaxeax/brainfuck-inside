; Writes one class byte to every page of a range its caller supplies
;
; CMS 4.4.0#3, 0x123d20-0x123d70.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123d20-0x123d70 --dialect listing --out isa/page-class-range.asm
;     python3 tools/cms-asm build isa/page-class-range.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r40` arrives as the first address, `%r41` as the last and `%r42` as the byte, all three from
; outside the window, and nothing here writes `%r42`. The map byte's address is the first address
; shifted right 12 added to the base in the cell at selector 21 index 95, the cell
; `page-class-base.asm` stores. The loop steps the address by 0x1000 and the byte's address by one,
; so one byte covers each 4 KiB page, and the compare the back branch reads is the one in the
; group that stores. A first address at or above the last leaves through the guard without writing,
; and both exits go to 0x130470. Two slots name `%r31` under an opcode whose destination field
; this project has not resolved, and nothing in the window reads that register.

.dialect listing
.org 0x123d20
L_123d20:

; ---- the page, and the map's base ----
        LSU   ldi %r45,[sel20:35]  {t=4}
        ALU1  shri %r38,%r40,12                      ; one byte to each 4 KiB page
        ALU0  000110000 %r31,%r41,%r40  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        imm32 0x14b00000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ldi %r39,[sel21:95]  {t=4}             ; the map's base, from the cell page-class-base.asm stores
        ALU1  shli %r40,%r38,12                      ; the first address, back down to its page
        ALU0  oril %r43,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00001000
        cmit2
        ;;

; ---- the guard ----
        ALU1  sub %sink,%r40,%r41                    ; %sink discards the result and keeps the condition it sets
        ALU0  000110000 %r31,%r45,%r41  {op=0x030}
        cmit
        ;;
        ALU0  add %r44,%r38,%r39                     ; the map byte for that page
        BRU   br.nb 0x130470 {t=5}                   ; a first address at or above the last writes nothing
        cmit
        ;;

; ---- one byte a page ----
L_123d50:
        ALU1  add %r40,%r40,%r43
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st.b [%r44],%r42 ; sel=28  {op=0x044}  ; sel= names the address space this access touches
        ALU1  sub %sink,%r40,%r41
        cmit
        ;;
        ALU0  addi %r44,%r44,1
        BRU   br.b L_123d50 {t=5}                    ; the compare in the group that stores, not the one beside it
        cmit
        ;;

; ---- the exit the loop falls through to ----
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x130470 {t=4}
        cmit
        ;;

