; Reads one byte from an IR node and indexes the name table's pointer array with it
;
; CMS 4.1.7, 0x147f20-0x147f38, 0x147fa0-0x147fb8, 0x147fd0-0x148010.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.1.7.image 0x147f20-0x147f38 --dialect listing --out data/index-routine-1.asm
;     python3 tools/cms-asm emit cms-4.1.7.image 0x147fa0-0x147fb8 --dialect listing --out data/index-routine-2.asm
;     python3 tools/cms-asm emit cms-4.1.7.image 0x147fd0-0x148010 --dialect listing --out data/index-routine-3.asm
;     python3 tools/cms-asm build data/index-routine.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Exactly two branches reach the load, and the kept pieces hold both: one leaves `%r7` a copy of
; `%r8` and the other leaves it `%r11` plus 18, so the byte read is at offset 18 of a structure
; on one path and wherever `%r8` points on the other, and nothing in any piece sets either of
; those two registers. The mask to eight bits is why `native-isa.json` is keyed on an operation
; code from an IR node rather than on the nine-bit hardware opcode: a nine-bit value would not
; survive the and, so the two instruction tables do not join on their indexes. 0x001806c0 is
; that file's `pointer_table` metadata field, and the 0x0017f31c loaded beside it is neither
; that field nor its `string_pool`, which is 0x180aa4; nothing here reads it. This is CMS 4.1.7,
; the build the file's `source` field names, and the same address in CMS 4.5.2 holds unrelated
; code.

.dialect listing
.org 0x147f20

; ---- one path to the load ----
        ALU0  or %r7,%r8,%zero                       ; the load's pointer on this path
        BRU   br.eq 0x147f60 {t=7}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  sub_f1.c %sink,%r60,{lo8=0x1c}         ; the node's byte against 0x1c
        BRU   br.nbe 0x147fa0 {t=7}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x147fd0 {t=7}
        cmit
        ;;

; ---- 0x147f38-0x147fa0 omitted: the stores on the other paths out of these tests, and the exit they share ----
.org 0x147fa0
L_147fa0:

; ---- and the other ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r7,%r11,18                       ; and on the other path, offset 18 of a structure
        ALU0  sub_f1.c %sink,%r60,{lo8=0xaf}         ; and that byte against 0xaf
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x147fd0 {t=7}
        cmit
        ;;

; ---- 0x147fb8-0x147fd0 omitted: the stores on the path the branch does not take ----
.org 0x147fd0
L_147fd0:

; ---- the node's byte, scaled onto the pointer table ----
        LSU   ld.b %r59,[%r7] ; sel=20  {op=0x050}  {t=4}  ; one byte of an IR node; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  andil %r2,%r59,0x000000ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; masked to eight bits, so nine would not fit
        imm32 0x000000ff
        cmit
        ;;
        ALU1  shli %r1,%r2,2                         ; four bytes to an entry
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  addil %r0,%r1,0x001806c0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the pointer table this file's metadata names
        imm32 0x001806c0
        cmit
        ;;
        ALU0  addil %r40,%zero,0x0017f31c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0017f31c
        cmit
        ;;
        LSU   ld %r41,[%r0] ; sel=20  {t=4}          ; and the pointer it holds
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x124580 {t=4}
        cmit
        cmit2
        ;;
