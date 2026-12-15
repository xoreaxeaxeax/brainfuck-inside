; Loads one constant and copies it into the register the page-class map's base is rounded from
;
; CMS 4.4.0#3, 0x121f70-0x121f90, 0x11bd10-0x11bd20.
;     # one command a piece, joined in this order with the banner that names the second
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x121f70-0x121f90 --dialect listing --out isa/page-class-cursor-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11bd10-0x11bd20 --dialect listing --out isa/page-class-cursor-2.asm
;     python3 tools/cms-asm build isa/page-class-cursor.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x00265dcc goes into `%r43`, and the unconditional branch in the group below it is the only
; reference to 0x11bd10 the image records, so nothing between the two pieces writes that register.
; The second piece hands `%r40` through `%r43` on to `%r27` through `%r30`, and the copy at
; 0x11bd18 is the one that reaches `%r28`. What the constant addresses is not shown here, nor is
; what reads the three registers beside it: `page-class-base.asm` rounds `%r28` up to a 64-byte
; boundary and stores the result as the map's base.

.dialect listing
.org 0x121f70

; ---- the constant ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  110011000 %r0,%r0,%r0  {op=0x198}  {t=3}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  oril %r43,%zero,0x00265dcc  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00265dcc
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  100010011 %r0,%r0,0  {op=0x113}  {t=1}
        ALU0  nop  {op=0x148}
        BRU   br 0x11bd10 {t=4}
        cmit
        cmit2
        ;;

; ---- the registers it arrives in, at that branch's target ----
.org 0x11bd10
L_11bd10:
        ALU1  or %r30,%r41,%zero
        ALU0  or %r29,%r40,%zero
        cmit
        ;;
        ALU1  or %r28,%r43,%zero                     ; the cursor page-class-base.asm rounds
        ALU0  or %r27,%r42,%zero
        cmit
        ;;

