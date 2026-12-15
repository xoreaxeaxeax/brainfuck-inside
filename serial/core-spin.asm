; Reads a device cell, waits for bit 3 of sr8, and puts two of its bits back with the rest re-read
;
; CMS 4.5.2, 0x0ad610-0x0ad620, 0x0ad730-0x0ad788.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0xad610-0xad620 --dialect listing --out serial/core-spin-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0xad730-0xad788 --dialect listing --out serial/core-spin-2.asm
;     python3 tools/cms-asm build serial/core-spin.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r41` reaches the spin holding the word the first group read out of cell 43. Every path from the
; routine's entry at 0x0ad5a0 to the spin passes that group, and nothing between them writes the
; register, so bits 1 and 13 of the cell survive the wait while the other thirty are taken from a
; second read of the same cell. The spin's branch returns to its own first group, so `sr8` is read
; again on each pass through it. Neither a port store nor a serial line is in reach of these
; operations: what the bit gates here is a read of a device cell and a write back to it, and what
; bit 3 reports is not established.

.dialect listing
.org 0x0ad610

; ---- the read whose two bits the write below puts back ----
        LSU   ldi_2 %r41,[sel6:43]                   ; selector 6 is the device cells
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;                                           ; end of the group

; ---- 0x0ad620-0x0ad730 omitted: other cells, and two more waits on sr8 ----
.org 0x0ad730
L_0ad730:

; ---- the ready bit, and the spin on it ----
        ALU1  rdsr %r40,sr8  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; bank-0 sr8, which the firmware names %pci_status
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andil_2.c %sink,%r40,0x00000008  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 3 of it, with only the condition kept
        imm32 0x00000008
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0ad730 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the cell read, and the two bits put back into it ----
        LSU   ldi_2 %r40,[sel6:43]                   ; the same cell again, for the thirty bits it keeps
        ALU1  nop  {op=0x148}
        ALU0  andil %r41,%r41,0x00002002  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 1 and 13 of the value that arrived
        imm32 0x00002002
        ;;
        ALU0  andil %r40,%r40,0xffffdffd  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the cell's other thirty bits
        imm32 0xffffdffd
        ;;
        ALU1  nop  {op=0x148}
        ALU0  or %r41,%r40,%r41
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   sti [sel14:43],%r41                    ; back to the same cell, eight higher in the selector
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        ;;
