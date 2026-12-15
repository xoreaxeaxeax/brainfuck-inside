; Writes 0x50000000 into the cell the command dispatcher reads as its mode word
;
; CMS 4.5.2, 0x0ffb70-0x0ffba0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ffb70-0x0ffba0 --dialect listing --out ptt/mode-word-store.asm
;     python3 tools/cms-asm build ptt/mode-word-store.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing branches into this window. The group above it ends in the branch to the load path's
; error exit at 0x0ff990, so these groups run where that branch is not taken, and they fall into
; the block at 0x0ffba0 the routine's other paths join. Both the cell's address and the value are
; built from %zero here rather than reaching the window in a register. 0x001af77c is the cell the
; first door in `command-doors-a.asm` loads and compares against 0xf0000000, so what that door
; tests is a word CMS writes itself; other sites in the image store to the same cell, and what
; they leave there is not shown here. Nothing in the window writes %r1, %r2, %r8, %r11 or %r12,
; which the other two stores and the unnamed operation read.

.dialect listing
.org 0x0ffb70

; ---- the mode word's cell, the value, and the store ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  111001000 %r10,%r11,%r12  {op=0x1c8}   ; nine opcode bits where a name would be: this encoding has none
        ALU0  addil %r18,%zero,0x001af77c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the mode word's cell
        imm32 0x001af77c
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   st [%r2],%r8 ; sel=28  {t=4}           ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  oril %r15,%zero,0x50000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the value this site leaves in the cell
        imm32 0x50000000
        cmit2
        ;;
        LSU   st [%r1],%r10 ; sel=28
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r18],%r15 ; sel=28
        ALU1  nop  {op=0x148}
        cmit
        ;;
