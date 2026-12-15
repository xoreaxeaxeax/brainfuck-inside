; Calls or branches to the read dispatch and the extended-CPUID dispatcher from the four sites that reach them
;
; CMS 4.4.0#3, 0x0a7c00-0x0a7c10, 0x100158-0x100168, 0x160f70-0x160f80, 0x1612b0-0x1612c0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7c00-0x0a7c10 --dialect listing --out msr/handler-entries-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x100158-0x100168 --dialect listing --out msr/handler-entries-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x160f70-0x160f80 --dialect listing --out msr/handler-entries-3.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x1612b0-0x1612c0 --dialect listing --out msr/handler-entries-4.asm
;     python3 tools/cms-asm build msr/handler-entries.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two sites reach the read dispatch at 0x0a7590 and two the extended-CPUID dispatcher at 0x0a6798,
; and the image holds no third of either, which is the shape `write-entry-flag.asm` shows for the
; write dispatch. The branch kept first is itself called, from 0x101910, so the dispatch it enters
; returns past that call and not to this group. The two pieces in the 0x1001xx range sit in a strip
; of one-group stubs, each calling a handler and leaving to 0x10f7f0, and no bundle in the image
; takes 0x100158 as a direct branch or call target, so what selects a stub is not a direct branch.

.dialect listing
.org 0x0a7c00
L_0a7c00:

; ---- the branch into the read dispatch, under a call of its own ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a7590 {t=4}                      ; the dispatch runs on the link register 0x101910's call left
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- 0x0a7c10-0x100158 omitted: no site between them enters either dispatcher ----
.org 0x100158

; ---- the stub that calls the extended-CPUID dispatcher ----
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0a6798 {t=4}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x10f7f0 {t=4}                      ; the exit the neighboring stubs leave to as well
        ;;

; ---- 0x100168-0x160f70 omitted: the rest of the stub strip and the code between ----
.org 0x160f70

; ---- the second call, which loads the leaf the dispatcher reads ----
        LSU   ld_hi %r0,[%r34] ; sel=4  {t=4}        ; `%r0` is the guest's EAX, which this dispatcher selects on
        ALU1  or %r30,%r2,%zero                      ; the guest's EDX, kept across the call
        ALU0  or %r28,%r3,%zero
        BRU   call 0x0a6798 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x160f80-0x1612b0 omitted: the rest of that routine ----
.org 0x1612b0

; ---- the call into the read dispatch ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}  ; the opening the write entry at 0x0a7568 carries too
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0a7590 {t=4}
        cmit
        cmit2
        ;;
