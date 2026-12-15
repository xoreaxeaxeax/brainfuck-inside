; Issues one opcode in one slot twice, as a divide step and as a special-register write
;
; CMS 4.5.2, 0x0974b0-0x0974d0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0974b0-0x0974d0 --dialect listing --out data/field-split.asm
;     python3 tools/cms-asm build data/field-split.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The field that chooses between the two meanings is the operation word's type, which the second
; line carries as `{t=2}` and the first does not. `isa-opcodes.json` keys this opcode's record on
; the slot and holds the second name in an `alt` entry beside the first, naming the field and the
; value that selects it, so these two lines are that record's two names. The divide step is the
; last of a chain that runs the same two operations in the groups above this window.

.dialect listing
.org 0x0974b0

; ---- one opcode in one slot, twice ----
        ALU1  divstep.h %r2,%r35,%r40  {op=0x068}    ; 0x068 in the second arithmetic slot is a divide step
        ALU0  shl1s_f2 %r0,%r36,{lo8=0x01}           ; the chain's last shift
        ;;                                           ; end of the group
        ALU1  wrsr sr0,%r34  {w=3}  {t=2}            ; opcode 0x068 again, which no tail on this line states
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
