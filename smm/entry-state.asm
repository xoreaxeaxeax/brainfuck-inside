; Writes the segment state a system-management interrupt enters with, the code base from the SMBASE cell
;
; CMS 4.5.2, 0x0abee0-0x0ac000.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0abee0-0x0ac000 --dialect listing --out smm/entry-state.asm
;     python3 tools/cms-asm build smm/entry-state.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Cell 39 is the SMBASE register, which the `RSM` path writes under a 32 KB alignment test alone,
; so the base the handler's first fetch adds its instruction pointer to follows whatever SMBASE the
; save-state area carried. The value 0x93 goes into all six attribute words of the special-register
; file's second bank and 0x9b into one cell of on-die local data; which descriptor either value
; ends up in front of is not settled here, so neither is read as an operand size. The two masks
; over %r23 clear bits 11 and 17, and nothing below them reads that register.

.dialect listing
.org 0x0abee0

; ---- the code selector, and the attribute words beside it ----
        LSU   sti [sel29:38],%zero  {t=4}            ; selector 29 stores to on-die local data
        ALU1  nop  {op=0x148}
        ALU0  011001011 %r25,%zero,0x93  {op=0x0cb}  ; nine opcode bits where a name would be: this encoding has none
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr1 sr16,%r25  {op=0x0e8}  {w=3}  {t=2}  ; the ES attribute word, in the second bank of the special-register file
        ALU0  011001011 %r26,%zero,0x9b  {op=0x0cb}
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr1 sr17,%r25  {op=0x0e8}  {w=3}  {t=2}
        ALU0  andil %r29,%r23,0xfffff7ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff7ff
        cmit2
        ;;
        LSU   sti [sel29:84],%r26  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  oril %r27,%zero,0x00003000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the CS selector
        imm32 0x00003000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr17,%r27  {w=3}  {t=2}
        ALU0  andil %r23,%r29,0xfffdf7ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffdf7ff
        cmit2
        ;;

; ---- the attribute words for the four remaining segments ----
        ALU1  wrsr1 sr18,%r25  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr1 sr19,%r25  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr1 sr20,%r25  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr1 sr21,%r25  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the selectors that take zero ----
        ALU1  wrsr sr16,%zero  {w=3}  {t=2}          ; the ES selector; sr18 through sr21 take the same
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr18,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr19,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr20,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr21,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   call 0x090910 {t=4}
        cmit
        cmit2
        ;;

; ---- the segment bases, and the instruction pointer ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr58,%r28  {w=3}  {t=2}
        ALU0  oril %r25,%zero,0x001fffff  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001fffff
        cmit2
        ;;
        LSU   ldi %r11,[sel21:39]  {t=4}             ; the CS base, out of cell 39
        ALU1  wrsr sr34,%r25  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r25,-1  {t=2}
        ALU0  or %r10,%zero,%zero                    ; the ES base; %r12 through %r15 are zeroed in the groups below
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r24,-1  {t=2}
        ALU0  or %r13,%zero,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r27,-1  {t=2}
        ALU0  or %r12,%zero,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r26,-1  {t=2}
        ALU0  or %r15,%zero,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r29,-1  {t=2}
        ALU0  oril %r8,%zero,0x00008000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the guest instruction pointer
        imm32 0x00008000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r28,-1  {t=2}
        ALU0  or %r14,%zero,%zero
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
