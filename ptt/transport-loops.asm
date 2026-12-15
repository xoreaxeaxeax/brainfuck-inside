; Copies one word per pass between guest memory and CMS's own memory, one routine each direction
;
; CMS 4.5.2, 0x0ff130-0x0ff1c0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff130-0x0ff1c0 --dialect listing --out ptt/transport-loops.asm
;     python3 tools/cms-asm build ptt/transport-loops.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The first routine is called from 0x0ffdf0 and the second from 0x100648, each from that one site.
; Both take the guest-side address in `%r40`, the CMS-side address in `%r41` and the word count in
; `%r42`, all three from the caller, so what sets a routine's direction is its pair of selectors
; and not its registers: 48 and 56 are guest memory through the x86 TLB, 20 and 28 are CMS's own,
; and the load and the store of one space lie eight apart, which is the convention
; `../isa/selectors.asm` is about.
; Each routine's only compare is that word count against zero, and each has one conditional
; branch: a return the first reaches before any load, and a branch into the body at the top of the
; second's loop. Which condition pole either branch answers is not established here.

.dialect listing
.org 0x0ff130
L_0ff130:

; ---- guest memory to CMS memory: the count, and the return before the first load ----
        ALU1  or %r1,%r42,%zero                      ; a second copy of the count, for the compare below
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  or %r0,%r40,%zero
        ALU0  sub_2.c %sink,%r1,%zero                ; the count against zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r42,%r42,-1
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=3}                   ; ret.eq
        cmit
        cmit2
        ;;
L_0ff150:

; ---- one word a pass ----
        LSU   ld_2 %r1,[%r0] ; sel=48                ; sel= names the address space this access touches
        ALU1  addi %r40,%r40,4
        cmit
        ;;
        ALU1  or %r0,%r40,%zero
        ALU0  or.c %sink,%r42,%zero                  ; the count again, this time into a condition
        cmit
        ;;
        LSU   st [%r41],%r1 ; sel=28  {t=4}
        ALU1  addi %r41,%r41,4
        ALU0  addi %r42,%r42,-1
        BRU   br.ne L_0ff150 {t=7}
        cmit
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_0ff178:

; ---- CMS memory to guest memory: the test stands at the top of the loop ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
L_0ff180:
        ALU1  or.c %sink,%r42,%zero                  ; the same count, read before the body runs at all
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  addi %r42,%r42,-1
        BRU   br.ne L_0ff1a0 {t=7}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
L_0ff1a0:

; ---- and one word a pass the other way ----
        LSU   ld %r0,[%r41] ; sel=20
        ALU1  or %r1,%r40,%zero
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r1],%r0 ; sel=56  {t=4}
        ALU1  addi %r40,%r40,4
        ALU0  addi %r41,%r41,4
        BRU   br L_0ff180 {t=4}                      ; back to the test
        cmit
        cmit2
        ;;
