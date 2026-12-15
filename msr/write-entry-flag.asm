; Sets a flag at each entry to the write dispatch, and raises at the leaf that finds it set
;
; CMS 4.4.0#3, 0x0a7548-0x0a7590.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7548-0x0a7590 --dialect listing --out msr/write-entry-flag.asm
;     python3 tools/cms-asm build msr/write-entry-flag.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two sites reach the write dispatch at 0x0a6c68 and the image holds no third, and they differ in
; one register: 0x0a7560 branches with `%r40` holding 1, and the group at 0x0a7570 calls with it
; holding zero and `sr59` cleared. The leaf kept above them is 0x8086_8042's write, and the
; operation issuing with its call is base 0o04 with 13 in its destination field, which traps when
; its two sources differ and leaves the register alone when they agree, measured on a part in the
; ALU0 slot. So that leaf raises `#GP` on a non-zero `%r40` and reaches 0x0f2220 on a zero one, and
; `%r40` is read as a flag and not as an argument. Four other leaves carry the same operation over
; the same register, at 0x0a7440, 0x0a7480, 0x0a74b8 and 0x0a74e8, which between them serve the
; update block and the command port.

.dialect listing
.org 0x0a7548

; ---- 0x8086_8042's write, which reads the flag ----
L_0a7548:
        ALU0  000100000 %r13,%r40,%zero  {op=0x020}  ; traps when the flag is non-zero; 13 is x86's #GP vector
        BRU   call 0x0f2220 {t=4}                    ; the data port's write routine
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x02c}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the entry that sets it ----
L_0a7560:
        ALU0  ori %r40,%zero,1                       ; the flag set, and a branch where the other entry calls
        BRU   br 0x0a6c68 {t=4}
        ;;

; ---- the entry that clears it ----
L_0a7568:
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}  ; %r0 from itself and itself, as the read entry at 0x1612b0 also opens
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   nop.lsu  {op=0x02c}
        ALU1  wrsr sr59,%zero  {w=3}  {t=2}          ; cleared here and left alone by the other entry
        ALU0  or %r40,%zero,%zero                    ; the flag cleared
        BRU   call 0x0a6c68 {t=4}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0b57a0 {t=4}
        cmit
        ;;
