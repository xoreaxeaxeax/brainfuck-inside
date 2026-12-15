; Subtracts one multi-word value from another in place, carrying a borrow between words
;
; CMS 4.5.2, 0x0b3e18-0x0b3ea0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b3e18-0x0b3ea0 --dialect listing --out emulator/multiword-subtract.asm
;     python3 tools/cms-asm build emulator/multiword-subtract.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The subtract half of the pair the chapter's sentence names, where `multiword-shift.asm` is
; the shift half. The load's selector 20 and the store's 28 are one space read and written: a
; store selector is its load selector plus eight (`../isa/README.md`), and the space is CMS's
; private memory. The borrow the loop subtracts is zero before the first word, so that word's
; subtraction takes nothing off it. The address the loop walks comes out of a cell twelve bytes
; into whatever `%r15` holds, and `%r11`, the length the counter is compared against, is written
; from `%r13` above the loop and read twice above that write.
;
; The store is in place, so the value being reduced is overwritten by the difference and no
; second buffer receives anything.

.dialect listing
.org 0x0b3e18
L_0b3e18:

; ---- the pointer, the counter and the borrow ----
        ALU1  addi %r0,%r15,12                       ; a cell twelve bytes into what %r15 points at
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  or %r42,%r12,%zero                     ; the counter the loop increments
        ALU0  addi %r1,%r14,12
        cmit
        ;;
        LSU   ld %r59,[%r0] ; sel=20                 ; the address the loop walks, out of that cell; sel= names the address space this access touches
        ALU1  sub_2.c %sink,%r12,%r11
        cmit
        ;;
        LSU   ld %r41,[%r1] ; sel=20
        ALU1  scaled_index %r39,%r12,%r59            ; four times %r12, past that address
        cmit
        ;;
        ALU0  or %r38,%zero,%zero                    ; the borrow starts at zero
        BRU   br.b 0x0b3ea8 {t=7}
        cmit
        ;;
L_0b3e40:

; ---- the length, and the address the loop starts from ----
        ALU1  sub %sink,%r42,%r13
        ALU0  sub_2.c %sink,%r11,%r13
        cmit
        ;;
        ALU0  sub_2.c %sink,%r38,%zero
        BRU   br.eq 0x0b3f10 {t=7}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r59,%r42,%r59            ; four times the counter, past the address loaded above
        ALU0  or %r11,%r13,%zero                     ; the length the counter is compared against
        BRU   br.nb 0x0b3f10 {t=5}
        cmit
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0b3f10 {t=7}
        cmit
        ;;
L_0b3e68:

; ---- one word, the borrow in, and the borrow out ----
        LSU   ld %r1,[%r59] ; sel=20                 ; a word of the value
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub_2 %r0,%r1,%r38                     ; less the borrow standing from the word below
        ALU0  addi %r42,%r42,1
        cmit
        ;;
        ALU1  sub %sink,%r42,%r11                    ; the counter against the length
        ALU0  sub_2.c %sink,%r0,%r1                  ; the difference against what was loaded: did it borrow
        cmit
        ;;
        LSU   st [%r59],%r0 ; sel=28  {t=4}          ; written back over the word it read
        ALU1  sel_2.c3 %r38,%zero,1                  ; 0 or 1, the borrow the next word takes
        ALU0  nop  {op=0x148}
        BRU   br.nb 0x0b3f10 {t=5}
        cmit
        cmit2
        ;;
        ALU1  sub_2.c %sink,%r38,%zero
        ALU0  addi %r59,%r59,4                       ; and one word on
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0b3e68 {t=7}
        cmit
        ;;
