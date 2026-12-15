; Copies the save-state area out of guest memory and into the firmware's own frame
;
; CMS 4.5.2, 0x0ac0d0-0x0ac130.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ac0d0-0x0ac130 --dialect listing --out smm/rsm-copy.asm
;     python3 tools/cms-asm build smm/rsm-copy.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Cell 39 is the SMBASE register, and a 32 KB alignment test is the whole of what guards the value
; written into it, so the address these loads take is that value plus 0xfe00 with nothing in the
; loop bounding it. `%r40` takes 64 and the loop decrements it into itself. No operation in the
; loop discards a result to `%sink`, which is how the condition a branch reads is written here, so
; what the back-edge answers is not readable from this window. Two further addresses are computed
; off the stack pointer plus 0x1f0 inside the loop and neither is read here.

.dialect listing
.org 0x0ac0d0
L_0ac0d0:

; ---- the source and the destination ----
        LSU   ldi %r1,[sel21:39]                     ; cell 39, from on-die local data
        ALU1  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  addil %r0,%r1,0x0000fe00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the save-state area, SMBASE plus 0xfe00
        imm32 0x0000fe00
        cmit
        ;;
        ALU1  or %r43,%r0,%zero
        ALU0  or %r41,%sp,%zero                      ; the destination pointer, off the stack pointer
        cmit
        ;;
        ALU1  ori %r40,%zero,64                      ; 64 into the register the loop decrements
        ALU0  addi %r42,%r0,4
        cmit
        ;;
L_0ac0f0:

; ---- two words a pass ----
        LSU   ld_2 %r10,[%r43] ; sel=48  {t=4}       ; selector 48 is guest memory through the x86 TLB; sel= names the address space this access touches
        ALU1  addi %r59,%r41,4
        ALU0  addil %r46,%sp,0x000001f0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a third base, whose two offsets are read below this window
        imm32 0x000001f0
        cmit2
        ;;
        LSU   ld_2 %r58,[%r42] ; sel=48  {t=4}
        ALU1  addi %r43,%r43,8
        ALU0  subi %r40,%r40,1
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r41],%r10 ; sel=28  {t=4}         ; selector 28 is a store to CMS's own memory
        ALU1  addi %r32,%r46,-36
        ALU0  addi %r41,%r41,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r59],%r58 ; sel=28  {t=4}
        ALU1  addi %r38,%r46,-12
        ALU0  addi %r42,%r43,4                       ; the next pass's second address, four above its first
        BRU   br.ne L_0ac0f0 {t=5}
        cmit
        cmit2
        ;;
