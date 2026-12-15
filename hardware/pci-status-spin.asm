; Reads sr8, waits for bit 3, and stores one byte to an x86 I/O port when it is set
;
; CMS 4.5.2, 0x11f450-0x11f470.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x11f450-0x11f470 --dialect listing --out hardware/pci-status-spin.asm
;     python3 tools/cms-asm build hardware/pci-status-spin.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing in this window sets `%r43`, the address the byte goes to. The branch returns to the
; first group of this window, so `sr8` is read again on each pass through it. What bit 3 reports
; is not established here.

.dialect listing
.org 0x11f450
L_11f450:

; ---- the ready bit, the spin, and the store it gates ----
        ALU1  rdsr %r45,sr8  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  or_f1 %r26,%zero,{lo8=0x32}            ; the byte the store below carries
        ALU0  andi_2.c %sink,%r45,8                  ; bit 3 of the sr8 value, with only the condition kept
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_11f450 {t=5}
        cmit
        ;;
        LSU   st.b [%r43],%r26 ; sel=10  {op=0x044}  ; selector 10 is a store to an x86 I/O port; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
