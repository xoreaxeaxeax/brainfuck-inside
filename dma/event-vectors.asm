; Branches to a different handler from each of fourteen consecutive slots
;
; CMS 4.5.2, 0x1863a0-0x186490.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1863a0-0x186490 --dialect listing --out dma/event-vectors.asm
;     python3 tools/cms-asm build dma/event-vectors.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A slot is sixteen bytes and ends in one branch, which puts slot 2's branch at 0x1863c0. Slot 12
; holds no branch, and the sixteen bytes after slot 13 hold a store and no branch, which is where
; the run stops. Nine slots read a special register or a device cell into `%r48` through `%r51`
; before leaving. What selects a slot is not shown: nothing in the window computes a slot number,
; and none of the thirteen branches reaches another slot.

.dialect listing
.org 0x1863a0

; ---- slot 0 ----
        ALU0  nop  {op=0x148}
        BRU   br 0x124b10 {t=4}                      ; the first of fourteen slots, each sixteen bytes
        ;;                                           ; end of the group
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- slot 1 ----
        ALU0  nop  {op=0x148}
        BRU   br 0x125600 {t=4}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- slot 2 ----
        LSU   nop.lsu  {op=0x02c}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x80800188}           ; br.m module=0,slot=392  ; a module-relative branch counts eight bytes to a slot, not the sixteen a slot of this table takes
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- slot 3 ----
        ALU1  001000000.w0 %r0,%r0,%r0  {op=0x040}  {t=2}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x124f80 {t=4}
        ;;

; ---- slots 4 to 11, each with an argument ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr1 %r48,sr3  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  ori %r49,%zero,4
        BRU   br 0x124300 {t=4}
        cmit
        ;;
        ALU1  rdsr1 %r49,sr49  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x124240 {t=4}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x124d10 {t=4}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x11bad0 {t=4}
        cmit
        ;;
        LSU   ldi_2 %r51,[sel6:34]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x1259a0 {t=4}
        ;;
        LSU   ldi_2 %r50,[sel6:8]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  ori %r49,%zero,33
        BRU   br 0x11fe10 {t=4}
        ;;
        LSU   ldi_2 %r49,[sel6:34]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  subi %sink,%r49,4                      ; the cell against 4, a condition the branch beside it does not read
        BRU   br 0x125570 {t=4}
        ;;
        LSU   ldi_2 %r50,[sel6:8]
        ALU1  rdsr1 %r49,sr56  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x1253d0 {t=4}
        ;;

; ---- slot 12, which holds no branch ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;

; ---- slot 13 ----
        LSU   ldi_2 %r49,[sel6:34]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x1251c0 {t=4}
        cmit
        ;;

; ---- past the last slot ----
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   sti [sel13:134],%zero                  ; a store, and no branch in these sixteen bytes
        ALU1  nop  {op=0x148}
        ;;

