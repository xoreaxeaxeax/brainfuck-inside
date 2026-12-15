; Shifts a value left one bit at a time, counting the shifts and testing its top bit on each pass
;
; CMS 4.5.2, 0x0b4418-0x0b4448.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b4418-0x0b4448 --dialect listing --out emulator/top-bit-shift.asm
;     python3 tools/cms-asm build emulator/top-bit-shift.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The count starts at zero in the group whose branch goes over the loop, so a value the first test
; sends that way is counted as no shifts at all. Which way the loop's branch reads the test is not
; settled here: `and.c` writes a condition pole, which flag a pole holds is unrecorded, and nothing
; in these operations says whether the back edge is taken while the top bit is clear. The first
; operation to read the count is in the group past the end of this window, a compare of it against
; zero.

.dialect listing
.org 0x0b4418
L_0b4418:

; ---- the mask, and the count ----
        ALU0  oril %r45,%zero,0x80000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the top bit alone, as a mask
        imm32 0x80000000
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  and.c %sink,%r14,%r45                  ; the value against that mask, written to a condition pole
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  or %r30,%zero,%zero                    ; the counter the loop increments
        BRU   br.ne 0x0b4448 {t=7}                   ; over the loop
        cmit
        ;;
L_0b4430:

; ---- one bit a pass ----
        ALU1  shli %r14,%r14,1
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  and.c %sink,%r14,%r45
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  addi %r30,%r30,1                       ; one more counted
        BRU   br.eq L_0b4430 {t=7}
        cmit
        ;;
