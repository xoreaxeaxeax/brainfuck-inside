; Branches to the exception routine with x86's #GP vector where the bits at VIP and VIF both read set
;
; CMS 4.5.2, 0x0bc8a8-0x0bc8d0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xbc8a8-0xbc8d0 --dialect listing --out decoder/vip-pending-fault.asm
;     python3 tools/cms-asm build decoder/vip-pending-fault.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The flags copy is read once and tested twice -- bit 20, then bit 19 only where bit 20 was set --
; so both tests read one `rdsr`. The constant 13 goes into %r40 before the second test and a zero
; into %r41 beside it, which is the vector and error-code pair the routine at `0x0912a0` reads.
; Where bit 20 is clear the branch leaves for a group three other sites also reach, so
; the two bits standing together is the only condition in this window that reaches the exception.
; `virtual-interrupt-flags.asm` holds the two sites that write bit 19 of this copy.

.dialect listing
.org 0x0bc8a8
L_0bc8a8:

; ---- the flags copy, and the bit at x86's VIP position ----
        ALU1  rdsr %r34,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  andil_2.c %sink,%r34,0x00100000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20
        imm32 0x00100000
        cmit
        ;;

; ---- the vector, and the bit at x86's VIF position ----
        ALU0  ori %r40,%zero,13                      ; x86's #GP vector, written before the test that uses it
        BRU   br.eq 0x0bc8d0 {t=5}                   ; away where bit 20 is clear, with %r40 already set
        cmit
        ;;
        ALU0  andil_2.c %sink,%r34,0x00080000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 19, of the same word
        imm32 0x00080000
        cmit
        ;;
        ALU0  or %r41,%zero,%zero                    ; the error code beside the vector, and x86 gives #GP(0) here
        BRU   br.ne 0x0912a0 {t=5}                   ; where both bits stand, the exception routine
        cmit
        ;;
