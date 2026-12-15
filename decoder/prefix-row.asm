; Moves the handler-table base one or two rows for a size prefix, once per prefix
;
; CMS 4.5.2, 0x113228-0x113270, 0x1135b0-0x1135d8, 0x113818-0x113840, 0x114300-0x114310.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113228-0x113270 --dialect listing --out decoder/prefix-row-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1135b0-0x1135d8 --dialect listing --out decoder/prefix-row-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113818-0x113840 --dialect listing --out decoder/prefix-row-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x114300-0x114310 --dialect listing --out decoder/prefix-row-4.asm
;     python3 tools/cms-asm build decoder/prefix-row.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Four handlers of the same shape, two off row 3 and two off row 0. Each tests one bit of
; `%r29`, branches to 0x114300 when it is already set, and otherwise sets it and adds a signed
; offset to the table base in `%r36` before branching back to the dispatch at 0x112e58. Bit 5 is
; the address-size prefix and moves the base by one row, 0x400; bit 4 is the operand-size prefix
; and moves it by two, 0x800. Row 3 subtracts both and row 0 adds both, so each prefix toggles
; rather than steps, and a second prefix of the same kind reaches 0x114300, which adjusts nothing
; and re-enters the dispatch with `%r36` as it stands.

.dialect listing
.org 0x113228

; ---- row 3: the address-size prefix, then the operand-size one ----
        ALU1  andi_2.c %sink,%r29,32                 ; bit 5: has an address-size prefix been seen already
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x114300 {t=5}                   ; already seen: to the block that adjusts nothing
        ;;
        ALU0  addil %r36,%r36,0xfffffc00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; one row down, 0x400 at 256 four-byte entries a row
        imm32 0xfffffc00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        ALU0  ori %r29,%r29,32                       ; the address-size prefix recorded, so a second one moves nothing
        BRU   br 0x112e58 {t=4}                      ; back to the dispatch, which indexes this base
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU1  andi_2.c %sink,%r29,16                 ; bit 4: and an operand-size one
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x114300 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r29,%r29,16                       ; and the operand-size prefix likewise
        ALU0  addil %r36,%r36,0xfffff800  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and two rows down for the other prefix
        imm32 0xfffff800
        ;;

; ---- 0x113270-0x1135b0 omitted: the handlers between row 3's pair and row 0's address-size handler below ----
.org 0x1135b0
        ALU1  andi_2.c %sink,%r29,32
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x114300 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r29,%r29,32
        ALU0  addil %r36,%r36,0x00000400  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; one row up from row 0
        imm32 0x00000400
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br 0x112e58 {t=4}
        ;;

; ---- 0x1135d8-0x113818 omitted: the handlers between row 0's two handlers ----
.org 0x113818
        ALU1  andi_2.c %sink,%r29,16
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x114300 {t=5}
        ;;
        ALU0  addil %r36,%r36,0x00000800  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and two rows up
        imm32 0x00000800
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}
        ALU0  ori %r29,%r29,16
        BRU   br 0x112e58 {t=4}
        cmit
        ;;

; ---- 0x113840-0x114300 omitted: the handlers between the last handler and the block a repeated prefix reaches ----
.org 0x114300
L_114300:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}
        ALU0  nop  {op=0x148}
        BRU   br 0x112e58 {t=4}
        cmit
        ;;
