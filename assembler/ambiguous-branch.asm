; Carries a branch whose condition field is set and which is taken regardless, beside two that clear that field
;
; CMS 4.5.2, 0x0b8d90-0x0b8dd0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xb8d90-0xb8dd0 --dialect listing --out assembler/ambiguous-branch.asm
;     python3 tools/cms-asm build assembler/ambiguous-branch.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Sixteen goes into a register, one is taken off it, and a signed-greater test sends control back
; for the next subtraction until the register reaches zero. The branch between the subtraction and
; the test is unconditional and jumps over the operation after it, which nothing else reaches, so
; that operation never runs. The two branches below the return carry the same encoding as that one
; with its condition field clear, so one plain branch in this image carries a field the other
; 5,544 of its type do not.

.dialect listing
.org 0x0b8d90
L_0b8d90:
        ALU1  nop  {op=0x148}
        ALU0  ori %r40,%zero,16
        ;;                                           ; end of the group

; ---- the countdown ----
L_0b8d98:
        ALU0  subi %r40,%r40,1
        BRU   br.c4 L_0b8da8 {t=4}                   ; the suffix spells condition field 4, which a type-4 branch does not read: it is taken either way
        ;;
        ALU1  nop  {op=0x148}
        ALU0  000101011 %r31,%zero,0  {op=0x02b}     ; the jumped-over operation, and no branch in this image reaches it
        ;;

; ---- the test that ends it ----
L_0b8da8:
        ALU0  nop  {op=0x148}
        BRU   br.gt.s L_0b8d98 {t=5}                 ; condition field 15, which a type-5 branch does read: signed greater
        ;;
        ALU1  101111000 %r0,%r37,%zero  {op=0x178}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        ;;

; ---- the same branch encoding with a clear condition field ----
        ALU0  ori %r41,%zero,36
        BRU   br 0x0b8fb0 {t=4}
        ;;
        ALU0  ori %r41,%zero,44
        BRU   br 0x0b8fb0 {t=4}
        ;;
