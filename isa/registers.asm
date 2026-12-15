; Reads and writes a special register in each of the four banks
;
; CMS 4.5.2, 0x092430-0x092440, 0x092490-0x0924a0, 0x11bcf8-0x11bd10, 0x162170-0x162180.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x092430-0x092440 --dialect listing --out isa/registers-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x092490-0x0924a0 --dialect listing --out isa/registers-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x11bcf8-0x11bd10 --dialect listing --out isa/registers-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x162170-0x162180 --dialect listing --out isa/registers-4.asm
;     python3 tools/cms-asm build isa/registers.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Bank 3's read and write of `sr55` are not the read-modify-write bank 2's pair is: the value
; written comes from `%r35`, which nothing in this window sets, and what the read puts in `%r25`
; reaches nothing here. `sr55` is the register `page-class-write.asm` builds its tag from. The
; `{t=2}` these lines carry separates the move from another operation on the same encoding:
; `../data/isa-opcodes.json` gives bank 0's write opcode a second name, divstep, at type 0.

.dialect listing
.org 0x092430
L_092430:

; ---- bank 0, opcodes 0x060 and 0x068 ----
        ALU1  wrsr sr58,%r31  {w=3}  {t=2}           ; sr58 is the link register
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  rdsr %r25,sr25  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the number stays in the first source field on a read too
        ALU0  nop  {op=0x148}
        ;;

; ---- 0x092440-0x092490 omitted: the rest of this routine ----
.org 0x092490

; ---- bank 1, opcodes 0x0e0 and 0x0e8 ----
        ALU1  wrsr1 sr18,%r34  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r38,sr17  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;

; ---- 0x0924a0-0x11bcf8 omitted: code unrelated to these moves ----
.org 0x11bcf8

; ---- bank 2, opcodes 0x160 and 0x168 ----
        LSU   ldi_2 %r34,[sel6:59]                   ; a device cell, at fixed index 59: selector 6
        ALU1  rdsr2 %r59,sr11  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; sr11, read
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU1  or %r60,%r34,%r38
        ALU0  andi %r58,%r59,-2                      ; bit 0 cleared
        cmit
        ;;
        ALU1  wrsr2 sr11,%r58  {op=0x168}  {w=3}  {t=2}  ; and the same register written back
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- 0x11bd10-0x162170 omitted: code unrelated to these moves ----
.org 0x162170

; ---- bank 3, opcodes 0x1e0 and 0x1e8 ----
        ALU1  rdsr3 %r25,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; bank 3's two opcodes are this move only at {t=2}; at {t=0} they are selects
        ALU0  andi %r34,%r35,-121
        cmit
        ;;
        LSU   st [%r36],%zero ; sel=28               ; %zero reads as zero; sel= names the address space this access touches
        ALU1  wrsr3 sr55,%r34  {op=0x1e8}  {w=3}  {t=2}
        cmit
        ;;
