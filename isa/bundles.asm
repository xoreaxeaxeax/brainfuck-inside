; Carries one bundle of each header type, including the two that spend a word on an immediate
;
; CMS 4.5.2, 0x08e5d0-0x08e610.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e5d0-0x08e610 --dialect listing --out isa/bundles.asm
;     python3 tools/cms-asm build isa/bundles.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; These bundles are consecutive in the image and nothing joins one to the next: the first is a
; branch target from outside this window, which is what its label says, and the two branches
; here leave the window. Where a word goes to a 32-bit immediate it stands in the word a branch
; would occupy, and what decides between the two is the commit bit in the first arithmetic
; slot's word rather than anything in the immediate; the value prints twice, once as that
; operation's operand and once as the `imm32` line that is the word itself.

.dialect listing
.org 0x08e5d0
L_08e5d0:

; ---- both arithmetic slots, 64-bit ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- the first arithmetic slot and a branch, 64-bit ----
        ALU0  ori %r41,%zero,1                       ; %zero reads as zero, so this loads a constant
        BRU   call 0x0a1230 {t=4}
        ;;

; ---- load/store, both arithmetic slots and an immediate, 128-bit ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  subi %sink,%r40,-1                     ; %sink discards the result and keeps the condition it sets
        ALU0  addil %r42,%zero,0x00237724  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237724                             ; the spare word, an immediate because the commit bit above it is clear
        ;;

; ---- load/store, both arithmetic slots and a branch, 128-bit ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x08e758 {t=5}
        cmit
        ;;

; ---- the first arithmetic slot and an immediate, 64-bit ----
        ALU0  addil %r39,%zero,0x00238018  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00238018
        ;;

; ---- load/store and the second arithmetic slot, 64-bit ----
        LSU   ld.b %r0,[%r42] ; sel=4  {op=0x050}    ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
