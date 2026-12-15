; Masks a record index inside the probe loop and leaves it unmasked on the insert path
;
; CMS 4.5.2, 0x0f4410-0x0f4480.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f4410-0x0f4480 --dialect listing --out vulnerabilities/overrun-a.asm
;     python3 tools/cms-asm build vulnerabilities/overrun-a.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The loop masks the index to the low six bits on entry and again on each increment, turns it
; into a record address, and reads one byte of that record. When the count reaches 63 it leaves
; for the insert path, which reads the same register with no mask applied. The index reaches a
; stride of seventy-six bytes at an offset of eight into the structure.

.dialect listing
.org 0x0f4410
L_0f4410:

; ---- the probe loop, and the mask it applies ----
        ALU1  andi %r60,%r44,63                      ; the index, masked to 0-63
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  scaled_index %r36,%r60,%r60            ; five times the index
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shli %r59,%r36,2                       ; twenty times it
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sub_2 %r43,%r59,%r60                   ; less the index: nineteen times it
        ALU0  nop  {op=0x148}
        ;;
        ALU1  scaled_index %r42,%r43,%r39            ; scaled again and added to the base
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r41,%r42,8                       ; eight bytes into the structure
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- one byte of the record, and the loop's count ----
        LSU   ld.b %r37,[%r41] ; sel=4  {op=0x050}   ; one byte of this record
        ALU1  addi %r45,%r58,1
        ;;
        ALU1  add %r36,%r44,{lo8=0x01}  {op=0x102}   ; the next index
        ALU0  sub.b %sink,%r37,%zero  {op=0x170}     ; test it
        ;;
        ALU0  subi %sink,%r45,63                     ; the count against 63
        BRU   br.eq L_0f4470 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and_f2 %r44,%r36,{lo8=0x3f}            ; masked again for the next pass
        ALU0  or %r58,%r45,%zero
        BRU   br.le.s L_0f4410 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_0f4470:

; ---- the insert path, with no mask ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  101000000 %r60,%r44,%zero  {op=0x140}  ; the same index, unmasked
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
