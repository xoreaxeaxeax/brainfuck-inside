; Raises the row base by four rows and re-enters dispatch for the second opcode byte
;
; CMS 4.5.2, 0x113360-0x113370.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113360-0x113370 --dialect listing --out decoder/escape-0f.asm
;     python3 tools/cms-asm build decoder/escape-0f.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; x86's `0x0f` byte dispatches here. Adding `0x1000` crosses the handler table's four one-byte
; rows into its four `0f`-escaped ones and keeps the operand and address sizes of the row the
; thread was already dispatching through. Nothing here writes `%r29`, the register the prefix
; handlers record their own bit in; what a second `0x0f` would do therefore rests on the escaped
; rows' own entry for that opcode, which this window does not show.

.dialect listing
.org 0x113360

; ---- the row base, raised four rows ----
        ALU0  addil %r36,%r36,0x00001000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; `0x1000` is four rows of 256 four-byte entries
        imm32 0x00001000
        ;;                                           ; end of the group
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        BRU   br 0x112e58 {t=4}                      ; the second dispatch point
        ;;
