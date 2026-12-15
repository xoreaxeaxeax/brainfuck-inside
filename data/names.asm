; Issues one opcode twice in a single group, as a load in one slot and an index computation in the other
;
; CMS 4.5.2, 0x08f2b8-0x08f2c0, 0x09f8d8-0x09f8e0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08f2b8-0x08f2c0 --dialect listing --out data/names-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x09f8d8-0x09f8e0 --dialect listing --out data/names-2.asm
;     python3 tools/cms-asm build data/names.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One opcode's meaning is a property of the slot, and both groups here put one opcode in two
; slots that issue together, so both meanings are live in the same cycle and the table is keyed
; on the (opcode, slot) pair rather than on the opcode. 126 of the 512 opcodes carry more than
; one slot record in `isa-opcodes.json`.

.dialect listing
.org 0x08f2b8

; ---- opcode 0x050, both slots of one group ----
        LSU   ld %r42,[%r40] ; sel=4                 ; 0x050 in the load/store slot is a load; sel= names the address space this access touches
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}  ; 0x050 in the second arithmetic slot computes a scaled index
        ;;                                           ; end of the group

; ---- 0x08f2c0-0x09f8d8 omitted: code between the two groups ----
.org 0x09f8d8
L_09f8d8:

; ---- and opcode 0x053, the immediate form of the same split ----
        LSU   ldi %r37,[sel21:48]                    ; 0x053 in the load/store slot is a load at a fixed index
        ALU1  scaled_indexi %r35,%r40,112            ; and 0x053 in the arithmetic slot scales an immediate
        ;;
