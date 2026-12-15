; Runs a Brainfuck program over a tape and an output buffer the guest's registers point at
;
; The project's own code, planted at 0x1b2f00-0x1b3348, returning into CMS 4.5.2's interpreter.
;     # `emit` writes the listing and none of the comments in this block
;     python3 tools/cms-asm emit bf/handler.bin --base 0x1b2f00 --out bf/handler.asm
;     python3 tools/cms-asm build bf/handler.asm --expect bf/handler.bin
;
; One line per slot, with every operand field explicit, which is what `cms-asm` reads and writes
; with no image open; the native instruction set is described in ../isa/README.md. A `{t=N}` group
; states the branch type, which the disassembler does not print, so that the line rebuilds to one
; word. A load or a store is not written here as a disassembly writes it: the brackets hold the
; selector number on a load, and on a store they hold the stored value while the second operand
; holds the selector number. `; sel=` is this dialect's dump of `(rb << 3) | width`, whose `rb` is
; the address register. Every access below is one byte at the address in `%r41`, at selector 48 for
; a load and 56 for a store, which is guest memory as the x86 TLB maps it.
;
; The guest hands over a program pointer in ESI, a tape in EBX, an output buffer in EDI and a step
; budget in ECX, and gets the number of commands executed back in EAX. Each tape access adds the
; active segment's base and the one output store adds the ES base, so the three pointers agree only
; where the guest has DS equal to ES. A command that does work counts a step, and spends one unit
; of the budget whenever ECX arrived nonzero.

.org 0x1b2f00

; ---- the guest's registers, and the budget flag ----
        ALU1  or         %r43,%r6,%zero              ; ESI, the program pointer
        ALU0  nop.2      %r0,%r0,%r0
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  or         %r35,%r3,%zero              ; EBX, the tape
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r44,%r7,%zero              ; EDI, the output buffer
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r45,%r1,%zero              ; ECX, the step budget
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r38,%zero,%zero            ; the step count the exit returns in EAX
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r46,%zero,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %sink,%r1,%zero             ; ECX itself, not the copy in %r45
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b2f48 {t=5}                   ; ECX zero: into the loop with no budget
        cmit
        ;;
        ALU1  ori        %r46,%zero,1                ; %r46 marks a live budget
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
L_1b2f48:

; ---- the loop head: the budget ----
        ALU1  sub        %sink,%r46,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b2f68 {t=5}                   ; no budget: on to the next byte
        cmit
        ;;
        ALU1  sub        %sink,%r45,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3340 {t=5}                   ; the budget is spent: done
        cmit
        ;;
L_1b2f68:

; ---- the next program byte, and the dispatch ----
        ALU1  add        %r41,%r43,%r25              ; %r25 holds the active segment's base
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0                 ; nothing but fillers, one group before each access and one after each load
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r40,[%r48]  ; sel=329      ; sel= holds (rb << 3) | width in this dialect, not a selector number
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r39,%zero,%r40             ; zxtb reads its source from the third operand
        cmit
        ;;
        ALU1  sub        %sink,%r39,%zero            ; the NUL terminator?
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3340 {t=5}                   ; the program ended
        cmit
        ;;
        ALU1  addi       %r43,%r43,1                 ; past this byte, before any handler runs
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  subi       %sink,%r39,43               ; '+'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3030 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,45               ; '-'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3080 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,62               ; '>'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b30d0 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,60               ; '<'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b30e0 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,46               ; '.'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b30f0 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,44               ; ','
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3140 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,91               ; '['
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3168 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,93               ; ']'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3238 {t=5}
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b2f48 {t=4}                      ; any other byte, and no step counted
        ;;
L_1b3030:

; ---- '+' adds one to the cell ----
        ALU1  add        %r41,%r35,%r25              ; the current cell's address
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r39,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r40,%zero,%r39
        cmit
        ;;
        ALU1  addi       %r40,%r40,1                 ; the byte store below is what makes the cell wrap
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r41,%r35,%r25              ; the same address again
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r40],%r56  ; sel=329      ; the brackets hold the data, not the address
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}                      ; on to the step count
        ;;
L_1b3080:

; ---- '-' takes one off the cell ----
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r39,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r40,%zero,%r39
        cmit
        ;;
        ALU1  addi       %r40,%r40,-1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r40],%r56  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b30d0:

; ---- '>' moves the cell pointer right ----
        ALU1  addi       %r35,%r35,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b30e0:

; ---- '<' moves the cell pointer left ----
        ALU1  addi       %r35,%r35,-1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b30f0:

; ---- '.' writes the cell to the output ----
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r39,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r40,%zero,%r39
        cmit
        ;;
        ALU1  add        %r41,%r44,%r10              ; %r10 holds the ES base
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r40],%r56  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  addi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b3140:

; ---- ',' stores a zero ----
        ALU1  or         %r40,%zero,%zero            ; a zero, for want of an input stream
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r40],%r56  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b3168:

; ---- '[' tests the cell ----
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r39,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r40,%zero,%r39
        cmit
        ;;
        ALU1  sub        %sink,%r40,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_1b3318 {t=5}                   ; nonzero: into the loop body
        cmit
        ;;
        ALU1  ori        %r31,%zero,1                ; %r31 carries the bracket depth
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
L_1b31a8:

; ---- the forward scan for the matching ']' ----
        ALU1  add        %r41,%r43,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r40,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r39,%zero,%r40
        cmit
        ;;
        ALU1  sub        %sink,%r39,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3340 {t=5}                   ; a NUL here leaves the '[' unmatched
        cmit
        ;;
        ALU1  addi       %r43,%r43,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  subi       %sink,%r39,91               ; another '['
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3228 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,93               ; a ']'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_1b31a8 {t=5}                   ; neither: scan on
        cmit
        ;;
        ALU1  addi       %r31,%r31,-1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %sink,%r31,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3318 {t=5}                   ; depth zero: this ']' is the partner
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b31a8 {t=4}                      ; still inside a nested pair
        ;;
L_1b3228:

; ---- a nested '[' deepens the scan ----
        ALU1  addi       %r31,%r31,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b31a8 {t=4}
        ;;
L_1b3238:

; ---- ']' tests the cell ----
        ALU1  add        %r41,%r35,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r39,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r40,%zero,%r39
        cmit
        ;;
        ALU1  sub        %sink,%r40,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3318 {t=5}                   ; zero: out of the loop
        cmit
        ;;
        ALU1  ori        %r31,%zero,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  addi       %r43,%r43,-1                ; back onto the ']' the fetch stepped over
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
L_1b3280:

; ---- the backward scan for the matching '[' ----
        ALU1  sub        %sink,%r43,%r6              ; ESI, the program's first byte
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3340 {t=5}                   ; off the front: the ']' has no partner
        cmit
        ;;
        ALU1  addi       %r43,%r43,-1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r41,%r43,%r25
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   ld_2       %r40,[%r48]  ; sel=329
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  zxtb       %r39,%zero,%r40
        cmit
        ;;
        ALU1  subi       %sink,%r39,93               ; another ']'
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b3308 {t=5}
        cmit
        ;;
        ALU1  subi       %sink,%r39,91               ; a '['
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_1b3280 {t=5}                   ; neither: keep scanning back
        cmit
        ;;
        ALU1  addi       %r31,%r31,-1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %sink,%r31,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_1b3280 {t=5}                   ; still inside a nested pair
        cmit
        ;;
        ALU1  addi       %r43,%r43,1                 ; onto the byte after the matching '['
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3318 {t=4}
        ;;
L_1b3308:

; ---- a nested ']' deepens the scan ----
        ALU1  addi       %r31,%r31,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b3280 {t=4}
        ;;
L_1b3318:

; ---- the step count, and the budget ----
        ALU1  addi       %r38,%r38,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %sink,%r46,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.eq L_1b2f48 {t=5}                   ; no budget to spend
        cmit
        ;;
        ALU1  addi       %r45,%r45,-1                ; one unit of ECX's budget
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br L_1b2f48 {t=4}
        ;;
L_1b3340:

; ---- the return ----
        ALU0  or         %r0,%r38,%zero              ; the count into %r0, the guest's EAX
        BRU   br 0x114700 {t=4}                      ; back to the interpreter's dispatch loop
        ;;
