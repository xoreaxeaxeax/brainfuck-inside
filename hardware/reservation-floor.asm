; Reads a floor out of the OEM table and selects between it and eight megabytes
;
; CMS 4.5.2, 0x0a3730-0x0a3780.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa3730-0xa3780 --dialect listing --out hardware/reservation-floor.asm
;     python3 tools/cms-asm build hardware/reservation-floor.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A guest's write to the reservation field reaches this block, which is entered from one site. The
; word 0x608 past the table base in `%r31` is read out of CMS's own space and tested against zero,
; and the select in the group below answers that test with either that word or 0x00800000. Its
; operand order and its constant match the same construct in CMS 4.4.0#3, whose direction this
; project records as taking the constant where the word is zero, which makes the floor the table's
; own word on a part whose table carries one; no measurement on this image separates the two
; directions. The branch beside the test does
; not read it: the condition it reads is the low two bits of `%r28`, masked four groups above, and
; a branch cannot read a condition produced in its own group. What the 0x608 word holds on any part
; is outside this window, and so is everything the selected floor is then compared against.

.dialect listing
.org 0x0a3730
L_0a3730:

; ---- the table base, and the two masks ----
        LSU   ldi %r31,[sel20:157]                   ; cell 157, from on-die local data
        ALU1  andi_2.c %sink,%r28,3                  ; the condition the branch below reads
        ALU0  andil %r46,%r26,0x0000ffc0  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000ffc0
        ;;                                           ; end of the group
        ALU0  addil %r30,%r31,0x00000608  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the only site in this image carrying 0x608
        imm32 0x00000608
        ;;
        ALU1  and %r45,%r27,%r46
        ALU0  100010000 %r44,%r25,%r46  {op=0x110}    ; nine opcode bits where a name would be: this encoding has none
        ;;

; ---- the read, and the constant beside it ----
        LSU   ld %r59,[%r30] ; sel=4                 ; sel= names the address space this access touches
        ALU1  or %r43,%r44,%r45
        ALU0  oril %r58,%zero,0x00800000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; eight megabytes
        imm32 0x00800000
        ;;

; ---- the test, and the select that answers it ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r42,%r43,16
        ALU0  sub %sink,%r59,%zero                   ; the word against zero
        BRU   br.eq 0x0a2d50 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r34,%r58,%r59                  ; one of those two, on the test in the group above
        ALU0  andil %r28,%r25,0xffff0000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffff0000
        ;;
