; Compares a count held in CMS memory against a 4101-word limit and seeds the copy's guest-side cursor
;
; CMS 4.5.2, 0x0ffca0-0x0ffcd8, 0x0ffdc0-0x0ffe30.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ffca0-0x0ffcd8 --dialect listing --out ptt/word-budget-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ffdc0-0x0ffe30 --dialect listing --out ptt/word-budget-2.asm
;     python3 tools/cms-asm build ptt/word-budget.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing in `ptt_db_load` initializes the count: the advance below adds one pass's chunk to the
; value already in the cell, and the writes that set it outright all sit in the routine at
; `0x0ffe50` -- a `1` at `0x100100`, a `0` at `0x100438` and a register at `0x1003b8` -- so the span
; the count covers is whatever runs between those, which is not shown here to be a boot. The `sub`
; and the `sub_2.c` of the first two groups are different operations rather than one with a suffix
; -- `sub` is base `0x170` and `sub_2` base `0x130` -- and the bit the two bases differ in, 6
; against 2, is the one-hot that names which of two condition poles an atom writes. Which pole a
; branch answers is unestablished: there is no verified compare-to-branch pairing model, and the
; same two subtracts recur at `0x0ffe30`-`0x0ffe38` with a second branch at `0x0ffe40` beside them,
; so whether the first exit here leaves on an empty copy or on the count reaching the limit is
; open, and the same goes for which input the select takes. No signature check sits on this path,
; and the length that sizes the copy is the guest's own, clamped at `0x0ff8d0`.

.dialect listing
.org 0x0ffca0

; ---- read the count, and build the limit ----
        LSU   ld %r42,[%r14] ; sel=20  {t=4}         ; [0x001dd6fc], which 0x0ffc80 put in %r14; sel= names the address space this access touches
        ALU1  sub %sink,%r13,%zero                   ; %r13 is the copy's remaining word count, from the shift at 0x0ff8e0
        ALU0  oril %r18,%zero,0x00001005  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 4101 words, one short of the 0x1006-word staging buffer the count indexes
        imm32 0x00001005
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- the compare, and the exit it sits beside ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r42,%r18                ; %sink keeps none of the difference, and the .c is bit 2 of the opcode
        ALU0  or %r15,%r17,%zero                     ; %r15 becomes the guest-side cursor the loop steps at 0x0ffe20
        BRU   br.eq 0x0ffba0 {t=5}                   ; 0x0ffba0 is the routine's own exit block, not the error path at 0x0ff990
        cmit
        cmit2
        ;;

; ---- the limit plus one ----
        ALU0  addil %r20,%zero,0x001af784  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001af784
        cmit
        ;;
        ALU0  addil %r19,%zero,0x0021f4a4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021f4a4
        cmit
        ;;
        ALU0  addi %r21,%r18,1                       ; 4102, one past the limit
        BRU   br.be 0x0ffdc0 {t=7}
        cmit
        ;;

; ---- 0x0ffcd8-0x0ffdc0 omitted: the head of the loop, its calls, and the gates that leave the routine ----
.org 0x0ffdc0
L_0ffdc0:

; ---- this pass's chunk: the running total against the limit, and the headroom ----
        ALU1  add %r6,%r13,%r42                      ; what is left to copy, plus what the cell already counts
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub_2 %r5,%r21,%r42                    ; 4102 less the cell's count
        ALU0  sub_2.c %sink,%r6,%r18                 ; and that sum against 4101
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c3 %r11,%r13,%r5                 ; one of the two becomes this pass's chunk
        ALU0  addil %r41,%zero,0x001d96d0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the staging buffer's base
        imm32 0x001d96d0
        cmit2
        ;;

; ---- the copy, into the staging buffer ----
        ALU1  sub_2 %r13,%r13,%r11                   ; the chunk taken off what is left
        ALU0  or %r40,%r15,%zero
        cmit
        ;;
        LSU   ld %r1,[%r14] ; sel=20                 ; the cell again, for the address below
        ALU1  sel_2.c3 %r12,%zero,1
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r41,%r1,%r41             ; the base plus four times that count
        ALU0  or %r42,%r11,%zero                     ; the chunk, into the word count the copy takes
        BRU   call 0x0ff130 {t=4}
        cmit
        cmit2
        ;;

; ---- the count advanced, and the cursor stepped ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r1,[%r14] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  add %r0,%r11,%r1                       ; the chunk added to what the cell holds now
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub_2.c %sink,%r12,%zero
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r14],%r0 ; sel=28  {t=4}          ; and the sum back into the cell
        ALU1  scaled_index %r15,%r11,%r15            ; the guest-side cursor, on by four times the chunk
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0ffcd8 {t=7}
        cmit
        cmit2
        ;;
