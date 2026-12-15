; Branches from one loader stage to the next, one padded with a nop and one sharing its bundle with live operations
;
; Boot ROM bank 0, two stages at two copy deltas; the windows are 0x050c00-0x050c10, 0x0521a0-0x0521c0.
;     # `bootchain --list` gives each stage's flash offset and run address
;     dd if=rom.bin of=w1.bin bs=1 skip=$((0x739fc)) count=$((0x10))   # stage 2
;     python3 tools/cms-asm emit w1.bin --base 0x050c00 --dialect listing --out boot/stage-handoff-1.asm
;     dd if=rom.bin of=w2.bin bs=1 skip=$((0x753f0)) count=$((0x20))   # stage 3
;     python3 tools/cms-asm emit w2.bin --base 0x0521a0 --dialect listing --out boot/stage-handoff-2.asm
;     python3 tools/cms-asm build boot/stage-handoff.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two of the loader's four hand-off branches. Stage 3's branch word sits FIRST of the four words
; in memory, ahead of the header word and of the two operations the disassembler prints above it,
; so a store aimed there has to pick the right word and leave the neighbors standing. Each stage
; calls one routine at `0x0500b0` before it hands off, each with a different number in the first
; argument register, and that routine loads a word from `0x050c1c` and takes one of two paths on
; it.
;
; The two stages are copied at different deltas, 0x4d204 and 0x4cdb0, which is why one file needs
; two cut commands rather than one range.

.dialect listing
.org 0x050c00

; ---- the call each stage makes first ----
        ALU0  ori %r40,%zero,9                       ; 9 into the first argument register
        BRU   call 0x0500b0 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- stage 2's exit: a branch with a nop beside it ----
        ALU0  nop  {op=0x148}
        BRU   br 0x051900 {t=4}                      ; stage 3's entry; the only other slot in this bundle is a nop
        cmit
        ;;

; ---- the two branches sit in different stages, copied at different deltas ----
.org 0x0521a0

; ---- stage 3's call, with a different number ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r41,%zero,%zero
        ALU0  ori %r40,%zero,13                      ; 13 here, where stage 2 passes 9
        BRU   call 0x0500b0 {t=4}
        cmit
        cmit2
        ;;

; ---- stage 3's exit: a branch with two operations beside it ----
        LSU   ldi_2 %r40,[sel6:1]  {t=4}             ; a device cell, read into the first argument register
        ALU1  or %r41,%r0,%zero                      ; and a register moved into the second
        ALU0  nop  {op=0x148}
        BRU   br 0x052240 {t=4}                      ; stage 4's entry, sharing its bundle with the two above
        cmit
        cmit2
        ;;
