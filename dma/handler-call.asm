; Bumps a guarded counter from the PCI/DMA vector's own target, and calls the handler proper from outside its module
;
; CMS 4.5.2, 0x186fe0-0x187070, 0x124630-0x124638.
;     # one command a piece, joined in this order with the lines that name
;     # what each piece is
;     python3 tools/cms-asm emit cms-4.5.2.image 0x186fe0-0x187070 --dialect listing --out dma/handler-call-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x124630-0x124638 --dialect listing --out dma/handler-call-2.asm
;     python3 tools/cms-asm build dma/handler-call.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; THE VECTOR DOES NOT REACH THE HANDLER DIRECTLY. Slot 2 of the table at 0x1863a0 branches to
; module 0 slot 392, which is 0x186fe0 at eight bytes a slot, and the first piece is what sits
; there: cell 207 of selector 5 is loaded into %r51, incremented into %r48, and stored back
; through selector 13, which is selector 5's store form. Four conditional branches stand between
; the load and the store. Two of them leave to slot 408, 0x187060, whose `br 0x1245b0` is the only
; transfer out of this window; one returns to slot 394, 0x186ff0, which re-reads the cell; and the
; group that falls through all four stores %r48 and returns.
;
; The second piece sits 0x80 bytes into the routine that exit reaches: the `call.m` to module 0
; slot 410, 0x187070, which is the handler proper. The call is module-relative, so the handler's
; address is nowhere in the word. This word occurs once in the image's code segment, and no bundle
; anywhere in the image takes 0x187070 as a direct branch or call target. Neither piece writes
; bank-1 `sr9`, the register the handler reads to choose a path, so that is set outside both.

.dialect listing
.org 0x186fe0

; ---- the vector's own target, module 0 slot 392 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r50,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; bank 0, kept in %r50 and put back before the return
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;                                           ; end of the group

; ---- slot 394, which the fourth branch returns to ----
        LSU   ldi %r51,[sel5:207]                    ; the cell this routine counts in
        ALU1  rdsr2 %r52,sr12  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  andil_2.c %sink,%r52,0x0000110f  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000110f
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r49,sr8  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r48,%r51,1                       ; the incremented cell, which only the store below writes back
        BRU   op         {word=0xaa800198}           ; br.ne.m module=0,slot=408  ; slot 408 is 0x187060, the first of two exits
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ldi %r53,[sel5:216]
        ALU1  ori %r52,%zero,8
        ALU0  andil_2.c %sink,%r49,0x00004000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00004000
        ;;
        ALU0  rdsr2 %sink,sr48  {op=0x160}  {rb=53}  {w=3}  {imm=0xd7}
        BRU   op         {word=0xa8800198}           ; br.eq.m module=0,slot=408  ; the second exit, on the other pole
        ;;
        ALU1  sel.c2 %r51,%r52,2
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr2 %sink,sr49  {op=0x160}  {rb=51}  {w=3}  {imm=0xcf}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa880018a}           ; br.eq.m module=0,slot=394  ; slot 394 is 0x186ff0, the load above
        ;;
        LSU   sti [sel13:207],%r48                   ; the one store, reached past all four branches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  wrsr sr1,%r50  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x04800000}           ; ret.c2  ; the fall-through group's own return
        cmit
        ;;

; ---- slot 408, the exit both of the first two branches take ----
        LSU   ldi %r48,[sel5:208]                    ; the next cell, taken on the way out
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x1245b0 {t=4}                      ; the only transfer that leaves this window
        cmit
        ;;

; ---- the call that reaches the handler proper, module 0 slot 410 ----
.org 0x124630
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x8280019a}           ; call.m module=0,slot=410  ; slot 410 is 0x187070, the handler proper
        ;;                                           ; end of the group
