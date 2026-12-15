; Rounds the allocator's cursor up to a 64-byte boundary beside the store that sets the page-class map's base
;
; CMS 4.4.0#3, 0x11c660-0x11c6a0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11c660-0x11c6a0 --dialect listing --out isa/page-class-base.asm
;     python3 tools/cms-asm build isa/page-class-base.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r28` arrives from outside the window and leaves it advanced past the map, so it is the cursor
; the base is taken from, and `%r30` arrives the same way with no producer here. `%r31` is named
; by two further slots: the unnamed `0x070` in the first group, under an opcode whose destination
; field this project has not resolved, and base 0o04's member in the group that rounds, whose
; field is the x86 exception vector rather than a destination -- it traps when its two sources
; differ, measured on a part in this slot, and 31 is the value whose delivery is unread. So the
; `andi` beside it is the only write of `%r31` in that group, and `0x070` is the one operation
; left that could make the store read something else. The second store's
; word comes from the device cells and nothing in the window reads it back. The store beside the
; cursor's first add takes both its operands from above the window.

.dialect listing
.org 0x11c660

; ---- the map's size ----
        ALU1  shri %r32,%r30,12                      ; one byte to each 4 KiB page
        ALU0  001110000 %r31,%r40,%r41  {op=0x070}   ; nine opcode bits where a name would be: this encoding has none
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- the cursor rounded up ----
        LSU   st [%r25],%r36 ; sel=14                ; sel= names the address space this access touches
        ALU1  addi %r34,%r28,63
        cmit
        ;;
        ALU0  andil %r35,%r30,0x00007fff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the compare beside the round-up reads this
        imm32 0x00007fff
        cmit
        ;;
        ALU1  andi %r31,%r34,-64                     ; -64 clears the low six bits
        ALU0  000100000 %r31,%r35,%zero  {op=0x020}   ; 31 is a vector field here, not a second write of %r31
        cmit
        ;;

; ---- the base stored, and the cursor advanced ----
        LSU   ldi_2 %r33,[sel6:9]
        ALU1  add %r26,%r31,%r32                     ; the base plus the map's size
        cmit
        ;;
        LSU   sti [sel29:95],%r31                    ; page-class.asm reads this cell as the map's base
        ALU1  addi %r25,%r26,63
        cmit
        ;;
        LSU   sti [sel29:96],%r33  {t=4}             ; index 96 takes the top of RAM, not the base
        ALU1  andi %r28,%r25,-64                     ; the cursor the next allocation starts from
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x118860 {t=4}
        cmit
        cmit2
        ;;
