; Shifts a multi-word value right one word at a time, carrying the bits that cross each boundary
;
; CMS 4.5.2, 0x0b2ee0-0x0b2f98.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b2ee0-0x0b2f98 --dialect listing --out emulator/multiword-shift.asm
;     python3 tools/cms-asm build emulator/multiword-shift.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One of the primitives the routine at 0x0b3f90 calls, and that routine is the one the chapter's
; sentence names. Each pass hands the bits that leave its word to the pass below it, which is
; what makes the result a shift of the whole value rather than of each word separately. `%r40`
; carries those bits, and it is zeroed before the first word is loaded. The groups above the loop
; shift one word of their own, four bytes above the address the loop starts from, and leave that
; word's departing bits in `%r40`, so the loop's first pass reads bits that are already there.

.dialect listing
.org 0x0b2ee0

; ---- one word above the loop ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r5,%r39,%r36             ; four times the word count, past the value's base
        ALU0  or %r40,%zero,%zero                    ; the crossing bits start at zero
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  sub_2 %r10,%r24,%r41
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        cmit
        ;;
        LSU   ld %r7,[%r5] ; sel=20                  ; that word; sel= names the address space this access touches
        ALU1  001111011 %r9,%r10,11  {op=0x07b}      ; nine opcode bits where a name would be: this encoding has none
        cmit
        ;;
        ALU1  shr %r6,%r7,%r8
        ALU0  ori %r0,%zero,1
        cmit
        ;;
        ALU1  sub %sink,%r39,%zero
        ALU0  sub_2.c %sink,%r6,%zero
        cmit
        ;;
        LSU   st [%r5],%r6 ; sel=28  {t=4}           ; written back over the word that was read
        ALU1  shl %r40,%r7,%r9                       ; and the bits that will cross into the word below
        ALU0  addi %r1,%r2,8
        BRU   br.ne 0x0b2f98 {t=7}
        cmit
        cmit2
        ;;
        LSU   st [%r3],%r39 ; sel=28  {t=4}
        ALU1  sub_2.c %sink,%r39,%zero
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0b2f98 {t=5}
        cmit
        cmit2
        ;;
        LSU   st [%r1],%r0 ; sel=28  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=3}                   ; ret.eq
        cmit
        cmit2
        ;;
L_0b2f40:

; ---- the end of the value, and 32 minus the count ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r59,%r39,%r36            ; four times the word count, past the value's base
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        ALU1  addi %r0,%r59,-4
        ALU0  ori %r1,%zero,32                       ; 32, for the complement below
        cmit
        ;;
        ALU1  sub_2 %r38,%r1,%r41                    ; 32 minus the shift count
        ALU0  nop  {op=0x148}
        cmit
        ;;
L_0b2f60:

; ---- one word an iteration, from the top down ----
        LSU   ld %r2,[%r0] ; sel=20                  ; this word
        ALU1  001111011 %r5,%r41,15  {op=0x07b}
        cmit
        ;;
        ALU1  shr %r4,%r2,%r5                        ; its own bits, shifted right by the count
        ALU0  addi.c %r39,%r39,-1                    ; one word done
        cmit
        ;;
        ALU1  001111011 %r3,%r38,11  {op=0x07b}
        ALU0  or %r1,%r40,%r4                        ; the previous iteration's crossing bits, or-ed in above these
        cmit
        ;;
        ALU1  shl %r40,%r2,%r3                       ; and the bits that will cross into the word below
        ALU0  or %r59,%r0,%zero
        cmit
        ;;
        LSU   st [%r0],%r1 ; sel=28                  ; written back over the word that was read
        ALU1  addi %r0,%r0,-4                        ; and down one word
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0b2f60 {t=7}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
