; Stores the PCI configuration address a dword write to port 0xcf8 supplies, with the reserved bits cleared
;
; CMS 4.5.2, 0x0a27b8-0x0a2800.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa27b8-0xa2800 --dialect listing --out hardware/config-address.asm
;     python3 tools/cms-asm build hardware/config-address.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The port number arrives in `%r40`, the datum in `%r41` and the access size in `%r42`, and the
; caller has already bounded the port to 0xcf8-0xcff above this window. Two tests send everything
; else to the data-port path at 0x0a2800: the port against 0xcf8 and the size against four. What
; falls through stores the datum anded with 0x80fffffc into 0x002375b8, keeping the enable bit and
; the bus, device, function and register fields and clearing the reserved bits, and returns -1.
; Which of the two branches reads which of the two tests is not established here.

.dialect listing
.org 0x0a27b8
L_0a27b8:

; ---- the port offset, and the slot the store reaches ----
        ALU0  subil %r59,%r40,0x00000cf8  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000cf8
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r39,%zero,7
        ALU0  addil %r36,%zero,0x002375b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the address-port slot
        imm32 0x002375b8
        ;;

; ---- the two tests ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  subi %sink,%r42,4                      ; four bytes, the only size this path takes
        ALU0  000110000 %r31,%r39,%r59  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        BRU   br.ne 0x0a2800 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  andil %r37,%r41,0x80fffffc  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the enable bit and the four fields, with the reserved bits cleared
        imm32 0x80fffffc
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0a2800 {t=5}
        ;;

; ---- the store, and the return ----
        LSU   st [%r36],%r37 ; sel=28                ; sel= names the address space this access touches
        ALU1  ori %r40,%zero,-1
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
