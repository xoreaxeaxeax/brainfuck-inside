; Counts a register down to zero in two bundles, which is the pace the loader spaces its writes with
;
; Boot ROM bank 0, stage 2, which runs from 0x0500a8 after the loader copies it from flash +0x2ea0; the windows are 0x0501c0-0x0501f8, 0x050228-0x050250.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window;
;     # one command a piece, joined in this order with the line that names what is left out
;     dd if=rom.bin of=w1.bin bs=1 skip=$((0x72fbc)) count=$((0x38))
;     python3 tools/cms-asm emit w1.bin --base 0x0501c0 --dialect listing --out serial/delay-loop-1.asm
;     dd if=rom.bin of=w2.bin bs=1 skip=$((0x73024)) count=$((0x28))
;     python3 tools/cms-asm emit w2.bin --base 0x050228 --dialect listing --out serial/delay-loop-2.asm
;     python3 tools/cms-asm build serial/delay-loop.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The stage's entry fixes these bases. Declared eight bytes low, the back-branch's target 0x0501d8
; lands on the group holding only a nop and the branch itself, leaving a loop with no decrement in
; it.
;
; The condition the count is selected on is set above the first piece, and `%r43` and `%r44`
; arrive from there. Putting this loop in front of every port write carried the full 25-write
; string through a boot, where unpaced writes stopped the machine after about thirteen.

.dialect listing
.org 0x0501c0

; ---- the cell the writes go to, and the count that paces them ----
        LSU   sti [sel14:127],%r43                   ; selector 14 is the store side of the device cells
        ALU1  sel.c2 %r50,%r43,%r44
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  shli %r51,%r50,3                       ; eight times that count
        ALU0  sub %sink,%r50,%zero
        cmit
        ;;
        ALU0  or %r52,%r50,%zero                     ; the count, into the register the loop decrements
        BRU   br.eq L_0501e8 {t=5}
        cmit
        ;;

; ---- the two bundles an iteration is ----
L_0501d8:
        ALU1  subi %r52,%r52,1                       ; one off the counter
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0501d8 {t=5}
        cmit
        ;;
L_0501e8:
        ALU1  ori %r41,%zero,2
        ALU0  sub %sink,%zero,%r51
        cmit
        ;;
        ALU0  or %r52,%zero,%zero
        BRU   br.gt.s 0x050228 {t=5}                 ; the second piece's first address, which is past the poll
        cmit
        ;;

; ---- 0x0501f8-0x050228 omitted: a poll of the same cell, which %r51 bounds ----
.org 0x050228

; ---- a second write to that cell, paced the same way ----
        LSU   sti [sel14:127],%r41                   ; the same cell, taking the 2 that 0x0501e8 put in %r41
        ALU1  sub %sink,%r50,%zero
        cmit
        ;;
        ALU0  or %r52,%r50,%zero
        BRU   br.eq 0x050258 {t=5}
        cmit
        ;;
L_050238:
        ALU1  subi %r52,%r52,1
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_050238 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x050258 {t=4}
        cmit
        ;;
