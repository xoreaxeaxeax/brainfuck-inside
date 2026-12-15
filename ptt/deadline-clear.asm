; Clears 32 bytes at the cell the deadline's second counter pair is stored to
;
; CMS 4.5.2, 0x0fe540-0x0fe560.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0fe540-0x0fe560 --dialect listing --out ptt/deadline-clear.asm
;     python3 tools/cms-asm build ptt/deadline-clear.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x00261724 is the first of the two cells `deadline-store.asm` stores its second pair of counter
; reads to, the pair that takes no interval. This window is the whole of the routine: it sets up
; three arguments and leaves on a branch rather than a call, so the fill returns to whoever called
; here. At 0x186110 %r40 is the destination, %r41 the byte the fill writes and %r42 a count in
; BYTES -- that loop advances by four and compares the advance against %r42 -- so the 32 is 32
; bytes, eight words, and reaches six words past the pair. One site reaches this routine, 0x0feb98,
; and what the cells hold when it runs is not established here. The chapter calls this the cell's
; only other reference, which is a claim about every site in the image and not one a window makes.

.dialect listing
.org 0x0fe540
L_0fe540:

; ---- the three arguments, and the branch that is not a call ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r40,%zero,0x00261724  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell cleared
        imm32 0x00261724
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r42,%zero,32                      ; 32 bytes, eight words of the fill's loop
        ALU0  or %r41,%zero,%zero                    ; the byte written
        BRU   br 0x186110 {t=4}                      ; the fill, entered without a link
        cmit
        cmit2
        ;;
