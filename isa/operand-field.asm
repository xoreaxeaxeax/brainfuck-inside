; Issues one opcode in both arithmetic slots of a single group, each slot reading its operand from a different source field
;
; CMS 4.5.2, 0x1473d0-0x1473f8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1473d0-0x1473f8 --dialect listing --out isa/operand-field.asm
;     python3 tools/cms-asm build isa/operand-field.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One opcode in both arithmetic slots of one group, with a load above for each slot's operand. The
; ALU1 slot's rb is %r0, so what that slot reads is its ra; in the ALU0 slot both source fields
; are %r44, so which of the two it reads is not separated here. Both results are consumed below,
; the ALU1 slot's destination added into %r3 and the ALU0 slot's into %r2. What the ALU1 form
; computes is not established.

.dialect listing
.org 0x1473d0
        LSU   ld.h %r8,[%r8] ; sel=20  {op=0x050}    ; the ALU1 slot's operand; sel= names the address space this access touches
        ALU1  scaled_index %r24,%r35,%r10
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld.b %r44,[%r44] ; sel=20  {op=0x050}  ; and the ALU0 slot's
        ALU1  sel_2.c2 %r7,%r10,%r24
        cmit
        ;;
        ALU1  011001000 %r6,%r8,%r0  {op=0x0c8}      ; nine opcode bits where a name would be: this encoding has none
        ALU0  zxtb %r5,%r44,%r44                     ; zxtb is opcode 0x0c8, the same as the slot beside it
        cmit
        ;;
        LSU   ld %r45,[%r4] ; sel=20
        ALU1  add %r3,%r6,%r7
        cmit
        ;;
        ALU1  or %r40,%zero,%zero
        ALU0  add %r2,%r3,%r5
        cmit
        ;;
