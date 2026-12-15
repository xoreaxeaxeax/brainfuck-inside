; Recomputes both halves of the reservation-size configuration dword from three internal words before returning it
;
; CMS 4.5.2, 0x0a46c0-0x0a4780.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa46c0-0xa4780 --dialect listing --out hardware/reservation-readback.asm
;     python3 tools/cms-asm build hardware/reservation-readback.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Three words are read out of CMS's own memory: the reservation's size at 0x002375d4, the memory
; boundary at 0x002375c8, and a third at 0x002375d8. The size shifted down sixteen into 64 KiB
; units is the halfword stored at offset 0x4c of the shadow at 0x002371b8. The halfword at 0x4e is
; a ceiling: the smaller of 0x04100000 and the third word, lowered again to a megabyte under the
; boundary plus the size where those two are equal, with its low twenty-two bits cleared and
; supplied from the size word, which leaves the field's low six bits the size's. Each select
; answers the compare one group above it and the branch answers the one above that, so no select
; reads the compare beside it. Class 1's exact condition is not separated from `be` and `lt.s`, so
; an equal pair or a value with its top bit set could go either way at both of its sites. What
; writes the three words, and what reaches this path, are outside this window.

.dialect listing
.org 0x0a46c0
L_0a46c0:

; ---- the three internal words ----
        ALU0  addil %r42,%zero,0x002371b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the device's configuration shadow
        imm32 0x002371b8
        ;;                                           ; end of the group
        ALU0  addil %r44,%r42,0x00000420  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x002375d8
        imm32 0x00000420
        ;;
        ALU1  addi %r43,%r44,-16                     ; 0x002375c8, the memory boundary
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r45,[%r44] ; sel=20                ; sel= names the address space this access touches
        ALU1  addi %r41,%r44,-4                      ; 0x002375d4, the reservation's size
        ;;
        LSU   ld %r60,[%r43] ; sel=20
        ALU1  nop  {op=0x148}
        ALU0  oril %r59,%zero,0x04100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x04100000
        ;;

; ---- the ceiling ----
        LSU   ld %r58,[%r41] ; sel=20
        ALU1  sub %sink,%r59,%r45                    ; %sink discards the result and keeps the condition it sets
        ;;
        ALU1  sel.c3 %r43,%r59,%r45  {op=0x1b8}      ; the smaller of the constant and the third word
        ALU0  add %r44,%r60,%r58                     ; the boundary plus the size
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r44,%r45
        ALU0  addil %r41,%r44,0xfff00000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a megabyte under that sum
        imm32 0xfff00000
        ;;
        ALU0  sub %sink,%r43,%r41
        BRU   br.ne L_0a4720 {t=5}                   ; a sum unequal to the third word leaves the ceiling as it stands
        ;;
        ALU1  sel.c1 %r43,%r43,%r41  {op=0x198}      ; the lower of the ceiling and that megabyte
        ALU0  nop  {op=0x148}
        ;;

; ---- the low twenty-two bits, and the borrow they take ----
L_0a4720:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r44,%r58,16                      ; the size in 64 KiB units
        ALU0  oril %r45,%zero,0x003fffff  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x003fffff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and %r59,%r58,%r45
        ALU0  and %r60,%r43,%r45
        imm32 0x00000000
        ;;
        ALU1  sub_2 %r41,%r43,%r45                   ; the ceiling with one taken off its top field
        ALU0  sub %sink,%r60,%r59
        ;;
        ALU1  sel.c1 %r60,%r41,%r43  {op=0x198}      ; that borrow, where the ceiling's low bits are under the size's
        ALU0  addi %r45,%r42,76                      ; offset 0x4c of the shadow
        ;;
        ALU0  andil %r58,%r60,0xffc00000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the top ten bits kept
        imm32 0xffc00000
        ;;

; ---- both halves stored ----
        ALU1  or %r42,%r58,%r59
        ALU0  addi %r43,%r42,78                      ; offset 0x4e, from the base the or beside it overwrites
        ;;
        ALU1  shri %r41,%r42,16
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.h [%r45],%r44 ; sel=28  {op=0x044}  ; the size's halfword
        ALU1  nop  {op=0x148}
        ;;
        LSU   st.h [%r43],%r41 ; sel=28  {op=0x044}  ; the ceiling's
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0a48d8 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

