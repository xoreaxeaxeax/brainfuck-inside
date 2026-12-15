; Commits an x86 instruction and leaves the dispatch loop where one cell of on-die local data is nonzero
;
; CMS 4.5.2, 0x112bf0-0x112c40.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x112bf0-0x112c40 --dialect listing --out decoder/pending-check.asm
;     python3 tools/cms-asm build decoder/pending-check.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The two operations with no established name and the write of %r24 into %r8 are the same commit the
; loop's own entry at 0x114700 carries and `ud-handler.asm` describes, so the x86 instruction is
; retired before the cell is read. The cell is index 170 through selector 5, which
; `flags-pending-set.asm` writes bit 0 of. The compare against zero is a byte compare, so the test
; covers the cell's low eight bits and nothing above them, and what the bits other than 0 hold is
; not shown here. Neither is what wrote the cell: this window reads it and does not set it.

.dialect listing
.org 0x112bf0
L_112bf0:

; ---- the commit ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  100001011 %r0,%r0,1  {op=0x10b}  {t=3}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU1  101111011 %r0,%r34,12  {op=0x17b}  {t=2}
        ALU0  or %r8,%zero,%r24                      ; the byte count, as at the loop's entry
        ;;
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x148}
        ;;

; ---- the cell, and the exit it governs ----
        LSU   ldi %r38,[sel5:170]                    ; selector 5 reads on-die local data, at fixed index 170
        ALU1  nop  {op=0x148}
        ;;
        ALU1  sub.b %sink,%r38,%zero  {op=0x170}     ; the low byte alone, against zero
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x100fe0 {t=5}                   ; out of the loop where the byte is nonzero
        ;;
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x148}
        ;;

; ---- the ordinary continuation ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index8.w0 %r0,%r0,%r0  {op=0x058}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x112cb0 {t=4}                      ; on to the row select, which picks the next opcode's table row
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;
