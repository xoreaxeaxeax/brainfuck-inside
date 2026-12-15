; Clears a pending bit and branches away with two constants where a cell's bit 1 and a call's return are both nonzero
;
; CMS 4.5.2, 0x100fe0-0x100fe8, 0x0b9120-0x0b9200.
;     # one command a piece, in this order
;     python3 tools/cms-asm emit cms-4.5.2.image 0x100fe0-0x100fe8 --dialect listing --out decoder/pending-handoff-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0xb9120-0xb9200 --dialect listing --out decoder/pending-handoff-2.asm
;     python3 tools/cms-asm build decoder/pending-handoff.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `pending-check.asm` leaves the dispatch loop for the trampoline at 0x100fe0 that reaches the code
; below it. Two cells of on-die local data are read, index 49 through selector 21 and index 170
; through selector 5, and `flags-pending-set.asm` sets one bit of each: bit 1 of the first is what
; the test here reads and bit 0 of the second is what the clear here removes. The call between them
; is handed 1 and returns a word whose own test decides the same exit, and that word is bit 0 of a
; value the routine derives rather than the bit tested here, so both tests have to pass and either
; zero leaves for 0x0b9190 without reaching the clear and the branch below. The routine also stores
; index 170 with bit 0 set, at 0x09f760, and writes index 49 back at one of its two returns, so the
; clear below can be removing a bit the call just set and the bit tested above can be one an
; earlier call wrote. `exception-entry.asm` is where the two constants are read; what the rest of
; either cell holds is not shown here.

.dialect listing
.org 0x100fe0
L_100fe0:

; ---- the trampoline out of the dispatch loop ----
        ALU0  nop  {op=0x148}
        BRU   br 0x0b9120 {t=4}
        ;;                                           ; end of the group

.org 0x0b9120
L_0b9120:

; ---- the bit, beside an unrelated write of sr55 ----
        LSU   ldi_2 %r25,[sel21:49]                  ; selector 21 reads on-die local data, at fixed index 49
        ALU1  rdsr3 %r26,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r27,%zero,0x00001078  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bits 3 to 6 and bit 12
        imm32 0x00001078
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  100010000 %r26,%r26,%r27  {op=0x110}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        ALU1  wrsr3 sr55,%r26  {op=0x1e8}  {w=3}  {t=2}
        ALU0  andi_2.c %sink,%r25,2                  ; bit 1 of the cell loaded two groups above
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0b9190 {t=5}                   ; past everything below where the bit is clear
        ;;

; ---- the recheck ----
        ALU0  ori %r40,%zero,1
        BRU   call 0x09f540 {t=4}                    ; handed 1, and its return decides the same exit
        ;;
        ALU1  subi %sink,%r40,0
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0b9190 {t=5}                   ; the same exit where the return is zero
        cmit
        ;;

; ---- the pending bit, cleared before the branch away ----
        LSU   ldi_2 %r25,[sel5:170]                  ; selector 5 reads the same space, at fixed index 170
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  andil %r25,%r25,0xfffffffe  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 0 out of it
        imm32 0xfffffffe
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   sti [sel13:170],%r25                   ; selector 13 is the store side of selector 5
        ALU1  ori %r40,%zero,1
        cmit
        ;;
        LSU   nop.lsu  {op=0x02c}
        ALU1  ori %r41,%zero,0
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0912a0 {t=4}                      ; carrying the two constants set above
        cmit
        ;;

; ---- the exit both tests take, where the clear above has not run ----
L_0b9190:
        LSU   ldi_2 %r25,[sel5:45]                   ; index 45, stored at 0x09f6c8 and 0x09f738 inside the call above
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ldi_2 %r25,[sel5:170]
        ALU1  andi_2.c %sink,%r25,15                 ; the low four bits of index 45, from the group above
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel.c2 %r26,%zero,1                    ; 1 where those four bits are nonzero
        ALU0  andil %r27,%r25,0xffffffe4  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 0, 1, 3 and 4 out of index 170
        imm32 0xffffffe4
        cmit2
        ;;
        ALU1  nop  {op=0x148}
        ALU0  or %r26,%r27,%r26
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   sti [sel13:170],%r26  {t=4}            ; index 170 back, bits 1, 3 and 4 clear and bit 0 from the test
        ALU1  rdsr %r26,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        ALU1  rdsr %r26,sr25  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi_2.c %sink,%r26,8
        cmit
        ;;
        ALU0  000110000 %r13,%r26,%r8  {op=0x030}    ; nine opcode bits where a name would be: this encoding has none
        BRU   br.ne 0x114650 {t=5}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index8.w0 %r0,%r0,%r0  {op=0x058}  {t=2}
        ALU0  andil_2.c %r40,%r25,0x0000000a  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 1 and 3 of what index 170 held
        imm32 0x0000000a
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0ba360 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0ba530 {t=4}                      ; the pending-bit service, where neither of those two bits is set
        cmit
        ;;
