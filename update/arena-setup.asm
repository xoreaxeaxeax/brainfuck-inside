; Writes the arena's base, cursor and limit before the first allocation
;
; CMS 4.5.2, 0x0ae940-0x0ae990.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ae940-0x0ae990 --dialect listing --out update/arena-setup.asm
;     python3 tools/cms-asm build update/arena-setup.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The three words sit at 0x001cc9e8, 0x001cc9ec and 0x001cc9f0 in CMS's private memory, and the
; limit word takes the upper bound's address itself rather than a length. The allocator at
; 0x0ae628 forms addresses for the cursor and the limit alone and none for the first word, so
; the base this routine leaves there is not what its bounds check reads.

.dialect listing
.org 0x0ae940

; ---- the lower bound ----
        LSU   st [%r9],%r11 ; sel=28  {t=4}          ; sel= names the address space this access touches
        ALU1  or %r16,%r43,%zero
        ALU0  or %r18,%r42,%zero
        BRU   call 0x138d18 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r12,%zero,0x001cc9f0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the third word
        imm32 0x001cc9f0
        cmit2
        ;;

; ---- the upper bound ----
        ALU0  or %r11,%r40,%zero                     ; keep the lower address
        BRU   call 0x138d28 {t=4}
        cmit
        ;;
        ALU0  addil %r34,%zero,0x001cc9e8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the first word
        imm32 0x001cc9e8
        cmit
        ;;

; ---- the three words ----
        LSU   st [%r12],%r40 ; sel=28                ; the limit
        ALU1  addi %r35,%r34,4                       ; the second word
        cmit
        ;;
        LSU   st [%r34],%r11 ; sel=28                ; the base
        ALU1  nop  {op=0x148}
        cmit
        ;;

; ---- into the allocator ----
        LSU   st [%r35],%r11 ; sel=28  {t=4}         ; the cursor, level with the base
        ALU1  or %r40,%r18,%zero
        ALU0  nop  {op=0x148}
        BRU   call 0x0ae628 {t=4}
        cmit
        cmit2
        ;;
