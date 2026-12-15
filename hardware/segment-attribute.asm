; Saves one segment's base, limit and attribute word, each through a select that attribute decides
;
; CMS 4.5.2, 0x0abb10-0x0abbe0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0abb10-0x0abbe0 --dialect listing --out hardware/segment-attribute.asm
;     python3 tools/cms-asm build hardware/segment-attribute.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The base these stores reach is the save-state area at SMBASE plus 0xfe00, formed above this
; window. An operand reads the value a register held before its group, and nothing between the
; mask at 0x0abb40 and the last select writes that condition again, so all three selects answer
; the one mask. Each select writes one of its two inputs, and which one is not shown here.
; `%r10` takes the select here; `%r13`, `%r14` and `%r15` reach one of the same shape at
; 0x0abc30, 0x0abc90 and 0x0abcf0, while `%r11` and `%r12` are stored with no select at 0x0abbf0
; and 0x0abc20.

.dialect listing
.org 0x0abb10
L_0abb10:

; ---- the attribute word, and the bit the selects read ----
        LSU   ldi %r30,[sel21:106]  {t=4}            ; cell 106, from on-die local data
        ALU1  rdsr1 %r32,sr16  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the attribute word, out of the second bank of the special-register file
        ALU0  addil %r42,%r40,0x00000104  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000104
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ldi %r59,[sel21:107]  {t=4}
        ALU1  addi %r46,%r42,8
        ALU0  addi %r44,%r42,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r42],%r30 ; sel=56  {t=4}         ; into the save-state area; sel= names the address space this access touches
        ALU1  addi %r41,%r42,36
        ALU0  addi %r25,%r42,12
        imm32 0x00000000
        cmit2
        ;;
        LSU   ldi %r45,[sel21:108]  {t=4}
        ALU1  addi %r34,%r42,44
        ALU0  andil_2.c %sink,%r32,0x00000080  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 7 of it, with only the condition kept
        imm32 0x00000080
        cmit2
        ;;

; ---- the three values, each through a select ----
        LSU   st [%r44],%r59 ; sel=56  {t=4}
        ALU1  ori %r26,%zero,17                      ; one of the two values the attribute word's slot takes
        ALU0  addi %r35,%r34,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   ldi %r58,[sel21:109]  {t=4}
        ALU1  sel.c2 %r33,%r26,%r32                  ; one of those two, on the condition the mask above set
        ALU0  addi %r37,%r34,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r46],%r45 ; sel=56  {t=4}
        ALU1  sel.c2 %r36,%zero,%r10
        ALU0  addi %r42,%r42,60
        imm32 0x00000000
        cmit2
        ;;
        LSU   ldi %r39,[sel21:38]  {t=4}
        ALU1  rdsr %r31,sr24  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the limit, out of the first bank
        ALU0  addil %r30,%r40,0x0000013c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000013c
        cmit2
        ;;
        LSU   st [%r25],%r58 ; sel=56  {t=4}
        ALU1  sel.c2 %r43,%zero,%r31
        ALU0  addi %r59,%r30,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r41],%r39 ; sel=56  {t=4}
        ALU1  rdsr %r44,sr25  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r25,%r30,16
        imm32 0x00000000
        cmit2
        ;;

; ---- the slots they are stored into ----
        LSU   st [%r35],%r33 ; sel=56  {t=4}         ; the attribute word's slot, 0x138 into the area
        ALU1  rdsr %r41,sr26  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r58,%r30,12
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r37],%r36 ; sel=56  {t=4}         ; the base's slot, 0x134
        ALU1  rdsr1 %r32,sr18  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r39,%r30,20
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r34],%r43 ; sel=56  {t=4}         ; the limit's slot, 0x130
        ALU1  rdsr1 %r33,sr18  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r35,%r32,0x00000080  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000080
        cmit2
        ;;
