; Hands the record array's base, a zero and its 0x1308 extent to the routine that fills a block
;
; CMS 4.4.0#3, 0x0f0160-0x0f0180.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f0160-0x0f0180 --dialect listing --out msr/record-fill.asm
;     python3 tools/cms-asm build msr/record-fill.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The three operands the callee at 0x17dc30 consumes are the destination, the word it writes and
; the extent it writes over. `bounded-index.asm` materializes the same base, 0x0024fcd0, and
; carries the 76-byte stride the chapter divides the extent by. Neither that stride nor the unit
; 0x1308 counts is visible in these operations.

.dialect listing
.org 0x0f0160
L_0f0160:

; ---- the base, the extent and the word written ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r40,%zero,0x0024fcd0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the record array's base
        imm32 0x0024fcd0
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  oril %r42,%zero,0x00001308  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 0x1300 of records and the eight bytes before them
        imm32 0x00001308
        cmit
        ;;
        ALU0  or %r41,%zero,%zero                    ; the word the fill writes
        BRU   br 0x17dc30 {t=4}                      ; the fill returns to this routine's caller
        cmit
        ;;
