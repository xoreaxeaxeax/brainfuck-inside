; Spins on bit 3 of sr8 until it is set, then lets one port write go out
;
; Boot ROM bank 0, stage 2, which runs from 0x0500a8 after the loader copies it from flash +0x2ea0; the window is 0x050138-0x050158.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x72f34)) count=$((0x20))
;     python3 tools/cms-asm emit w.bin --base 0x050138 --dialect listing --out serial/paced-write.asm
;     python3 tools/cms-asm build serial/paced-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing in this window sets `%r52`, the register the port write takes its address from, or
; `%r40`, the byte it writes. The chapter names this shape as the loader's own at its send
; sites, and putting it in front of a port write paced 86 writes through a boot.
;
; WHAT BIT 3 GATES, AND WHAT IT IS NOT. CMS runs these same four lines: `loc_11f450` of a CMS
; 4.5.2 image reads `sr8`, masks 8, branches back on equal and then stores one byte at selector
; 10. `loc_0ad730` runs the same spin in front of `ldi_2 %r40,[sel6:43]` and a `sti
; [sel14:43]` that follows it — a device cell, with no port and no serial line in reach — so the
; bit gates an access leaving the core and is not a property of a UART. A 16550 reports its
; transmit holding register empty in bit 5 of the line-status register, mask 0x20, and this
; block tests 0x08. The firmware's own 64-entry bank-0 name pool calls this register
; `%pci_status`; what bit 3 reports is not established, and the two uses above are what it is
; known to gate.

.dialect listing
.org 0x050138
L_050138:

; ---- the ready bit, the spin, and the write it gates ----
        ALU1  rdsr %r41,sr8  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; bank-0 sr8, which the firmware names %pci_status
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  andi_2.c %sink,%r41,8                  ; bit 3 of it, with only the condition kept
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_050138 {t=5}
        cmit
        ;;
        LSU   st.b [%r52],%r40 ; sel=10  {op=0x044}  ; the port write: selector 10 is a store to an x86 I/O port
        ALU1  nop  {op=0x148}
        cmit
        ;;
