; Returns the two addresses that bound the allocator's arena
;
; CMS 4.5.2, 0x138d18-0x138d38.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x138d18-0x138d38 --dialect listing --out update/arena-bounds.asm
;     python3 tools/cms-asm build update/arena-bounds.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x001f1880 stands 0x10000 above 0x001e1880, so the arena's 64 KB is the difference between two
; constants in the code and not a size held anywhere. Neither address is derived here from the
; size of memory or from the image's own layout. The setup at 0x0ae940 calls both routines and
; stores what they return into the arena's three state words.

.dialect listing
.org 0x138d18
L_138d18:
        ALU0  addil %r40,%zero,0x001e1880  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the lower address
        imm32 0x001e1880
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_138d28:
        ALU0  addil %r40,%zero,0x001f1880  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the upper address, 64 KB above
        imm32 0x001f1880
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
