; Multiplies an index by seven with a shift and a subtract, then takes a return address from an unbounded table
;
; CMS 4.4.0#3, 0x12afc0-0x12b030.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x12afc0-0x12b030 --dialect listing --out msr/record-arithmetic.asm
;     python3 tools/cms-asm build msr/record-arithmetic.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing bounds the index into the return-address table, so a register number outside the
; handled set still forms an address and whatever word sits there still reaches the link
; register. The multiply takes the index with its top bit cleared, while the select that picks
; between the record's two offsets tests the value with that bit still in it.

.dialect listing
.org 0x12afc0
L_12afc0:

; ---- seven times the index, as a shift and a subtract ----
        ALU0  andil %r42,%r40,0x7fffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the top bit cleared
        imm32 0x7fffffff
        ;;                                           ; end of the group
        ALU1  shli %r39,%r42,3                       ; eight times the index
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  rdsr %r35,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  sub_2 %r38,%r39,%r42                   ; less one times it, which is seven
        ;;
        ALU1  shli %r37,%r38,5                       ; and times 32, so one record sits 224 bytes from the next
        ALU0  sub %sink,%r40,%zero
        ;;
        ALU0  addil %r43,%r37,0x0022f3f0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the record base
        imm32 0x0022f3f0
        ;;
        ALU1  addi %r34,%r43,88
        ALU0  addi %r36,%r43,16
        ;;
        ALU1  sel.c6 %r44,%r34,%r36  {op=0x1e8}      ; one of two offsets into the record, 16 or 88
        ALU0  addi %sp,%sp,-32
        ;;

; ---- the register number, and the table it indexes ----
        ALU0  addil %r37,%r41,0x7f797fe7  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the register number, rebased
        imm32 0x7f797fe7
        ;;
        ALU0  addil %r34,%zero,0x00187650  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the table base
        imm32 0x00187650
        ;;
        ALU1  scaled_index %r34,%r37,%r34            ; that base plus four times the rebased number, with nothing tested against it
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r45,[%r34] ; sel=4                 ; the word stored there; sel= names the address space this access touches
        ALU1  ori %r38,%zero,30
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr58,%r45  {w=3}  {t=2}           ; into the link register
        ALU0  000110000 %r31,%r38,%r37  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        BRU   ret        {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
