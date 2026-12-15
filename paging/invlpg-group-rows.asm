; Tests three bits of the ModRM reg field and branches to the privilege check only where all three are set
;
; CMS 4.5.2, 0x1084b0-0x1084d8, 0x108528-0x108550.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1084b0-0x1084d8 --dialect listing --out paging/invlpg-group-rows-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x108528-0x108550 --dialect listing --out paging/invlpg-group-rows-2.asm
;     python3 tools/cms-asm build paging/invlpg-group-rows.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r32` is the ModRM reg field, filled before both windows, and the decoder chapter reads the same
; register the same way in `../decoder/group-one.asm`. Each branch takes its condition from the
; `and` in the group above it, so bit 2 clear leaves for one fixed target, bit 1 clear for a
; second, bit 0 clear for 0x103858, and only a reg field with all three bits set falls through to
; the branch to 0x103840, where the privilege check this chapter prints begins. The two windows
; hold the same ten operation words apart from the two local targets at words 3 and 5, and the two
; branches they end on are the only references the image holds to 0x103840.

.dialect listing

.org 0x1084b0

; ---- the first row pair: bits 2, 1 and 0 of the reg field ----
        ALU1  andi_2.c %sink,%r32,4                  ; bit 2 of the reg field
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU0  andi_2.c %sink,%r32,2                  ; bit 1, for the branch in the group below
        BRU   br.eq 0x1084d8 {t=5}                   ; bit 2 clear: away, out of the window
        ;;
        ALU0  andi_2.c %sink,%r32,1                  ; bit 0, likewise
        BRU   br.eq 0x1084f8 {t=5}                   ; bit 1 clear: away
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x103858 {t=5}                   ; bit 0 clear: past the privilege check
        ;;
        ALU0  000101011 %r6,%r21,24  {op=0x02b}
        BRU   br 0x103840 {t=4}                      ; all three set: into the privilege check
        ;;

; ---- 0x1084d8-0x108528 omitted: the rows the three branches above leave for ----

.org 0x108528

; ---- the second row pair, the same three tests ----
        ALU1  andi_2.c %sink,%r32,4
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andi_2.c %sink,%r32,2
        BRU   br.eq 0x108550 {t=5}                   ; bit 2 clear: away, out of the window
        ;;
        ALU0  andi_2.c %sink,%r32,1
        BRU   br.eq 0x108570 {t=5}                   ; bit 1 clear: away
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x103858 {t=5}
        ;;
        ALU0  000101011 %r6,%r21,24  {op=0x02b}
        BRU   br 0x103840 {t=4}                      ; and the second reference
        ;;
