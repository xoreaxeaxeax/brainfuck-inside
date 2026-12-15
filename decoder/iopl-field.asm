; Takes the two bits at x86's IOPL position out of the working EFLAGS copy and compares them against 3 and against the guest's privilege level
;
; CMS 4.5.2, 0x103958-0x1039a0, 0x1039d0-0x103a10, 0x091090-0x0910c8, 0x08e2e0-0x08e328, 0x08e380-0x08e3d0.
;     # one command a piece, joined in this order with the lines that name
;     # which handler each one is on
;     python3 tools/cms-asm emit cms-4.5.2.image 0x103958-0x1039a0 --dialect listing --out decoder/iopl-field-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1039d0-0x103a10 --dialect listing --out decoder/iopl-field-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x091090-0x0910c8 --dialect listing --out decoder/iopl-field-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e2e0-0x08e328 --dialect listing --out decoder/iopl-field-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e380-0x08e3d0 --dialect listing --out decoder/iopl-field-5.asm
;     python3 tools/cms-asm build decoder/iopl-field.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Opcode `0x9d`'s entries in the handler table name 0x103958 for the rows with a 16-bit operand
; size and 0x1039d0 for the 32-bit rows, so the first two pieces are one POPF handler each. The
; third piece is a routine fifteen sites reach, each writing %r40 in the group that leaves for
; it, and it compares the field against sr33 shifted right 30, which ../hardware/README.md gives
; as the guest's privilege level. Neither POPF piece reads that level: what each tests before it
; reads sr0 is sr33's low two bits, and which field that is is not settled. Opcodes 0xfa and 0xfb
; name 0x103530 and 0x103540 in each of the four rows outside the 0f-escaped space, and each of
; those two addresses calls one of the last two pieces, so they are the CLI and STI handler
; bodies. Both compare the field against the same privilege level and write sr0 back with bit 9
; cleared or set, which the first three pieces do not do.

.dialect listing
.org 0x103958

; ---- POPF for the rows with a 16-bit operand size ----
        ALU1  nop  {op=0x148}                        ; the handler word for opcode 0x9d in those two rows
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        LSU   ldi %r45,[sel21:38]
        ALU1  rdsr %r46,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU1  andi %r45,%r46,3                       ; sr33's low two bits, not the privilege level at 30-31
        ALU0  andi %r44,%r45,1                       ; bit 0 of the CR4 word the group above loaded
        ;;
        ALU1  101111000 %sink,%r44,%r45  {op=0x178}  ; %sink discards the result and keeps the condition it sets
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x1039a0 {t=5}
        ;;

; ---- bits 12 and 13, against 3 ----
        ALU1  rdsr %r45,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the working EFLAGS copy
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r46,%r45,12
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r45,%r46,3
        ALU0  nop  {op=0x148}
        ;;
        ALU1  cmpacci %r13,%r45,3                    ; 13 is x86's #GP vector
        ALU0  nop  {op=0x148}
        ;;

; ---- 0x1039a0-0x1039d0 omitted: the rest of the 16-bit handler ----

; ---- POPF for the rows with a 32-bit operand size ----
.org 0x1039d0
        ALU1  nop  {op=0x148}                        ; the handler word for opcode 0x9d in the other two
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr %r45,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi_2.c %sink,%r45,3
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x103a10 {t=5}
        ;;

; ---- bits 12 and 13, against 3 ----
        ALU1  rdsr %r45,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r46,%r45,12
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r45,%r46,3
        ALU0  nop  {op=0x148}
        ;;
        ALU1  cmpacci %r13,%r45,3
        ALU0  nop  {op=0x148}
        ;;

; ---- bits 12 and 13, against the privilege level ----
.org 0x091090
        ALU1  rdsr %r39,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr %r42,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r37,%r39,12
        ALU0  andi_2.c %sink,%r42,3
        ;;
        ALU1  rdsr %r38,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi %r35,%r37,3
        ;;
        ALU1  shri %r34,%r38,30                      ; sr33 bits 30-31, the guest's privilege level
        ALU0  or %r36,%r40,%zero                     ; the argument each of the fifteen sites writes
        ;;
        ALU0  sub %sink,%r34,%r35
        BRU   br.eq 0x091100 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x091100 {t=5}                  ; unsigned above, to the same target as the group above
        ;;

; ---- CLI: bits 12 and 13, against the privilege level, and bit 9 cleared ----
.org 0x08e2e0
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr %r58,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r37,%r58,12
        ALU0  andil %r34,%r58,0xfffffdff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; every bit but 9, x86's interrupt flag
        imm32 0xfffffdff
        ;;
        ALU1  rdsr %r38,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r36,%r38,30
        ALU0  andi %r35,%r37,3
        ;;
        ALU1  wrsr sr0,%r34  {w=3}  {t=2}            ; issues with the comparison beside it, not after it
        ALU0  sub %sink,%r35,%r36
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.b 0x08e328 {t=5}                    ; taken where the field is under that level
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        ;;

; ---- STI: the same field and the same level, and bit 9 set ----
.org 0x08e380
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr %r58,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r37,%r58,12
        ALU0  oril %r34,%r58,0x00000200  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 9, x86's interrupt flag
        imm32 0x00000200
        ;;
        ALU1  rdsr %r38,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r36,%r38,30
        ALU0  andi %r35,%r37,3
        ;;
        ALU1  wrsr sr0,%r34  {w=3}  {t=2}
        ALU0  sub %sink,%r35,%r36
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.b 0x08e3d0 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit
        ;;
