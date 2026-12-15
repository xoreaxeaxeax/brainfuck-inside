; Stores SHA-1's five initial words into the buffer whose address arrives in %r40
;
; CMS 4.5.2, 0x0b24e0-0x0b2550.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b24e0-0x0b2550 --dialect listing --out emulator/hash-init.asm
;     python3 tools/cms-asm build emulator/hash-init.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The five constants are SHA-1's initial state in order, so the buffer holds that state from
; `%r40` to `%r40` plus 16, and SHA-1 is the hash a signed firmware update is verified under
; (`../update/README.md`). The stores take selector 28, CMS's private memory
; (`../isa/README.md`), and nothing in this window sets `%r40`. The fifth store sits in the
; group that returns, and a group's slots all issue, so the buffer is complete when control
; leaves.

.dialect listing
.org 0x0b24e0
L_0b24e0:

; ---- the five constants, and an address four bytes apart for each ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  oril %r8,%zero,0x67452301  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; SHA-1's first initial word
        imm32 0x67452301
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r7,%r40,4                        ; the buffer's address plus four
        ALU0  oril %r6,%zero,0xefcdab89  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the second
        imm32 0xefcdab89
        cmit2
        ;;
        LSU   st [%r40],%r8 ; sel=28  {t=4}          ; the first word at the buffer's address; sel= names the address space this access touches
        ALU1  addi %r5,%r40,8
        ALU0  oril %r4,%zero,0x98badcfe  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the third
        imm32 0x98badcfe
        cmit2
        ;;
        LSU   st [%r7],%r6 ; sel=28  {t=4}
        ALU1  addi %r3,%r40,12
        ALU0  oril %r2,%zero,0x10325476  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the fourth
        imm32 0x10325476
        cmit2
        ;;
        LSU   st [%r5],%r4 ; sel=28  {t=4}
        ALU1  addi %r1,%r40,16
        ALU0  oril %r0,%zero,0xc3d2e1f0  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and the fifth
        imm32 0xc3d2e1f0
        cmit2
        ;;
        LSU   st [%r3],%r2 ; sel=28  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r1],%r0 ; sel=28  {t=4}           ; and the fifth, sixteen bytes in
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
