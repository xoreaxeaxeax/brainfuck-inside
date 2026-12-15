; Clamps the reservation size a guest writes up to a floor and down to a maximum, and takes the field's low six bits from the word already stored
;
; CMS 4.5.2, 0x0a3780-0x0a3818.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa3780-0xa3818 --dialect listing --out hardware/reservation-clamp.asm
;     python3 tools/cms-asm build hardware/reservation-clamp.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r42` arrives as the merged configuration word shifted up by sixteen, `%r34` as the floor and
; `%r28` as the configuration dword's high halfword, the last two written in the group directly
; above this window and `%r42` in the one before that, both inside `reservation-floor.asm`. Each of the four selects answers the compare in the group
; directly above it, and nothing in between writes that condition again. Which operand a select
; writes on which answer is the polarity established for these classes, so the two compares against
; the floor raise a value that is under it and the two against the maximum lower one that is over
; it. Class 1's exact condition is not separated from `be` and `lt.s`, so a value equal to the
; floor, or one with its top bit set, could go either way. The mask clears the low twenty-two bits
; and the load beside it supplies them again, which leaves the low six bits of `%r30` that word's
; and the ten above them the clamped value's. `%r29`, the base the first of the two loads is
; addressed from, arrives from outside this window.

.dialect listing
.org 0x0a3780
L_0a3780:

; ---- the floor, then the maximum ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r42,%r34
        ALU0  addil %r39,%r29,0x0000041c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the offset the reservation's size is kept at
        imm32 0x0000041c
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c1 %r41,%r34,%r42  {op=0x198}      ; one of those two, on the compare in the group above
        ALU0  oril %r26,%zero,0xffc00000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; four megabytes
        imm32 0xffc00000
        ;;
        LSU   ld %r38,[%r39] ; sel=20                ; sel= names the address space this access touches
        ALU1  sub %sink,%r41,%r28
        ALU0  addil %r33,%zero,0x002371b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the device's configuration shadow
        imm32 0x002371b8
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c3 %r40,%r41,%r28  {op=0x1b8}
        ALU0  andil %r37,%r38,0x003fffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the twenty-two bits the mask above clears
        imm32 0x003fffff
        ;;

; ---- the low six bits kept from the stored word ----
        ALU1  and %r35,%r40,%r26
        ALU0  nop  {op=0x148}
        ;;
        ALU1  or %r29,%r35,%r37
        ALU0  nop  {op=0x148}
        ;;

; ---- four megabytes added below the floor ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r29,%r34
        ALU0  addil %r27,%r29,0x00400000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; four megabytes up
        imm32 0x00400000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c1 %r36,%r27,%r29  {op=0x198}
        ALU0  addil %r32,%r33,0x0000041c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the same offset, off the shadow base formed here
        imm32 0x0000041c
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r30,%r36,16                      ; back to the 64 KiB units the field counts
        ALU0  addi %r31,%r33,76                      ; offset 0x4c in the shadow
        BRU   br.b 0x0a3818 {t=5}                    ; taken on the compare two groups above
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- four megabytes taken off above the maximum ----
        ALU1  add %r25,%r36,%r26                     ; the mask again, as minus four megabytes
        ALU0  sub %sink,%r36,%r28
        ;;
        ALU1  sel.c3 %r36,%r36,%r25  {op=0x1b8}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r30,%r36,16
        ALU0  nop  {op=0x148}
        ;;
