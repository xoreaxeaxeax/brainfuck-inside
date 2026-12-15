; Raises the invalid-opcode exception for the 101 two-byte opcodes the handler table leaves undefined
;
; CMS 4.5.2, 0x101228-0x101240.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x101228-0x101240 --dialect listing --out decoder/ud-handler.asm
;     python3 tools/cms-asm build decoder/ud-handler.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The whole handler is the one operation at 0x101228, whose opcode traps when its two source
; fields name the same register and writes nothing to its destination field when they differ, both
; measured on silicon in either arithmetic slot at this width. Executing any of the 101 opcodes
; whose row-7 entry is this address delivers x86 vector 6, the invalid-opcode exception, read off
; the guest's own trap frame at 303 of 303 trials on a TM5900 of this build's family. The same
; opcode in the same operand form, planted as that opcode's handler with 0 in the destination
; field instead of 6, raised SIGFPE where the group here raises SIGILL, so that field selects the
; exception and does not name a register. The group below commits the fetched byte count into %r8
; the way the dispatch loop's own entry at 0x114700 does, so a handler that fell through to it
; would retire the opcode rather than fault.

.dialect listing
.org 0x101228
L_101228:

; ---- the trap ----
        ALU1  000101000 %r6,%zero,%zero  {op=0x028}  ; equal sources, so this faults; %r6 is the vector 6 and not the guest ESI the register map gives %r6 elsewhere
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group

; ---- the dispatch loop's return, which the operation above does not reach ----
L_101230:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  100001011 %r0,%r0,1  {op=0x10b}  {t=3}
        ALU0  or %r8,%zero,%r24                      ; the byte count the loop commits at 0x114700
        BRU   br 0x114720 {t=4}                      ; one group past that entry, so the commit above is not done twice
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;
