; Stores the guest word into one special-register slot and reads the same slot back
;
; CMS 4.4.0#3, 0x12aa60-0x12aaa0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x12aa60-0x12aaa0 --dialect listing --out msr/mode-cell-port.asm
;     python3 tools/cms-asm build msr/mode-cell-port.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; These are the two routines 0x8086_8012's handlers reach, and each is one operation and a return.
; The store carries selector 13 and the load selector 5 at the same slot number, and a store
; selector is its load selector plus eight (`../isa/README.md`), so the two name one space. `%r40`
; carries the word both ways: the write path at 0x0a7388 copies the register the guest reads as EAX
; into it before branching here, and `longrun-read-gate.asm` moves the load's result back into that
; register. Neither routine reads a cell of CMS's private memory, computes an address or tests
; anything, so what this register number holds is the slot and nothing in front of it.

.dialect listing
.org 0x12aa60

; ---- the store ----
L_12aa60:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;                                           ; end of the group
        LSU   sti [sel13:221],%r40                   ; slot 221, through the store selector
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the load ----
L_12aa90:
        LSU   ldi %r40,[sel5:221]                    ; the same slot, through the load selector eight below it
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
