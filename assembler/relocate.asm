; Holds six words at one origin, of which only the branch changes when the origin moves
;
; Hand-written, and `.org` is the only line that decides where it sits. Built at 0x100000 the six
; words are ffe28813 030080d4 04233910 030080d4 00000280 030080f4; built at 0x200000 the fifth
; becomes 00000480 and the other five do not move a bit.
;     python3 tools/cms-asm build assembler/relocate.asm --out assembler/relocate.bin
;     python3 tools/cms-dis assembler/relocate.bin 0x100000-0x100018 --base 0x100000
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A branch word carries its target as an absolute address, so a label is what makes moving a
; payload one `.org` edit rather than one edit per branch. Copying the built words to another
; origin without reassembling them would leave the branch naming 0x100000, and the arithmetic
; words would stand wherever they were put.

.dialect listing
.org 0x100000
L_top:

; ---- the words the origin does not reach ----
        ALU1  or %r35,%r34,%zero
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r36,%r35,4
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the one word it does ----
        ALU0  nop  {op=0x148}
        BRU   br L_top {t=4}
        cmit
        ;;
