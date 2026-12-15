; Reads a halfword field of the sixteen-byte record that one cell of on-die local data indexes
;
; CMS 4.5.2, 0x0e7e00-0x0e7e30.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e7e00-0x0e7e30 --dialect listing --out decoder/record-address.asm
;     python3 tools/cms-asm build decoder/record-address.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The cell is read at selector 5 and every store to it is at selector 13, so no writer of it is in
; this window. Nine further sites compute the same product and the same sum: four in this shape,
; and five in a longer one that loads the halfword into a different register and consumes it in the
; same straight-line run. The group that loads the halfword branches away instead, and the
; operation that reads it sits at 0x0e7f00, past two comparisons this window does not hold. What
; occupies 0x00237fd8 is not here either, so the window shows the stride and the constant and
; leaves the record layout to the table itself.

.dialect listing
.org 0x0e7e00

; ---- the index, times sixteen ----
        LSU   ldi %r27,[sel5:229]
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  shli %r26,%r27,4                       ; sixteen bytes to a record
        ALU0  nop  {op=0x148}
        ;;

; ---- the record's address, and the halfword it holds ----
        ALU0  addil %r25,%r26,0x00237fda  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; two past the records' base at 0x00237fd8
        imm32 0x00237fda
        ;;
        LSU   ldi %r36,[sel5:225]                    ; a cell nothing in this window reads
        ALU1  or %r35,%zero,%zero                    ; zeroes the register the next group's load writes
        ;;
        LSU   ld.h %r35,[%r25] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0e7f90 {t=4}                      ; leaves for a run that re-reads the same cell
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
