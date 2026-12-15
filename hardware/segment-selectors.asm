; Reads the segment and descriptor-table selector registers and stores each into the x86 save area
;
; CMS 4.5.2, 0x0abda8-0x0abe10.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0abda8-0x0abe10 --dialect listing --out hardware/segment-selectors.asm
;     python3 tools/cms-asm build hardware/segment-selectors.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Every store here reaches the save-state area at SMBASE plus 0xfe00, a base formed above this
; window, and the selectors take one word each from 0x1a8 to 0x1c0 above that base. `sr22` is
; not read, and the word at 0x1c0 that follows `sr21`'s takes `sr23` instead. The window holds no
; branch, so nothing here tests a value it reads.

.dialect listing
.org 0x0abda8

; ---- the selector reads and their stores ----
        LSU   ldi %r37,[sel21:66]                    ; cell 66, from on-die local data
        ALU1  rdsr %r35,sr16  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   st [%r41],%r39 ; sel=56                ; into the save-state area; sel= names the address space this access touches
        ALU1  rdsr %r33,sr17  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r38],%r37 ; sel=56
        ALU1  rdsr %r31,sr18  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r36],%r35 ; sel=56
        ALU1  rdsr %r26,sr19  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r34],%r33 ; sel=56
        ALU1  rdsr %r59,sr20  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r32],%r31 ; sel=56
        ALU1  rdsr %r46,sr21  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r30],%r26 ; sel=56                ; the sr19 read three groups above, not the sr0 read beside it
        ALU1  rdsr %r26,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r25],%r59 ; sel=56  {t=4}
        ALU1  rdsr %r44,sr23  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r25,%r26,0x00010000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the value sr0 takes back on one path below this window
        imm32 0x00010000
        cmit2
        ;;

; ---- the stores that follow the last read ----
        LSU   st [%r58],%r46 ; sel=56
        ALU1  addi %r45,%r30,12
        cmit
        ;;
        LSU   ldi %r42,[sel21:63]
        ALU1  addi %r43,%r30,16
        cmit
        ;;
        LSU   st [%r45],%r44 ; sel=56                ; the one selector slot whose address is formed in this window
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r43],%r42 ; sel=56
        ALU1  addi %r41,%r30,20
        cmit
        ;;
