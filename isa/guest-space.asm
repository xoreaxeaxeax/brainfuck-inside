; Reads one device cell, tests its low bit, and stores the same guest halfword through space 1 or space 0
;
; CMS 4.4.0#3, 0x11a2a0-0x11a2f0, 0x11a338-0x11a360.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11a2a0-0x11a2f0 --dialect listing --out isa/guest-space-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11a338-0x11a360 --dialect listing --out isa/guest-space-2.asm
;     python3 tools/cms-asm build isa/guest-space.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Selectors 56 and 57 differ in the space field alone: both set bit 3 for a store, bit 4 for the
; gated store buffer and bit 5 for the x86 TLB, so the two blocks are one set of stores issued
; into either guest space, and bit 0 of device cell 48 is what picks between them. Nothing here
; writes that cell; thirteen sites in this build read it by index and none writes it by index.
; `%r49`, the address both blocks store through, and `%r48`, which the second branch's compare
; reads, are set outside this window, and `%r0`, half the data stored, is one of the guest's
; eight x86 general registers.

.dialect listing
.org 0x11a2a0

; ---- the cell, and the test of its bit 0 ----
        LSU   ldi_2 %r52,[sel6:48]                   ; device cell 48, read by its index
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU1  andi_2.c %sink,%r52,1                  ; bit 0 of it, with only the condition kept
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ldi %r41,[sel5:138]                    ; a word of on-die local data, which two of the stores write
        ALU1  subi %sink,%r48,1
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x11a320 {t=5}                   ; bit clear: to the block that stores through space 0
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r51,%r49,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x11a360 {t=5}                   ; a second test, reaching a block this file does not hold
        cmit
        ;;

; ---- four stores through space 1 ----
        LSU   011010100.h [%r49],%r0 ; sel=57  {op=0x0d4}  ; nine opcode bits where a name would be: this encoding has none
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   011011100.h [%r51],%r0 ; sel=57  {op=0x0dc}  ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st_2.h [%r49],%r41 ; sel=57  {op=0x054}  ; a guest halfword store through space 1
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   001011100.h [%r51],%r41 ; sel=57  {op=0x05c}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- 0x11a2f0-0x11a338 omitted: the groups between the two blocks ----
.org 0x11a338

; ---- and the same four through space 0 ----
        LSU   011010100.h [%r49],%r0 ; sel=56  {op=0x0d4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   011011100.h [%r51],%r0 ; sel=56  {op=0x0dc}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st_2.h [%r49],%r41 ; sel=56  {op=0x054}  ; the same store through space 0
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   001011100.h [%r51],%r41 ; sel=56  {op=0x05c}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x11a2f0 {t=4}                      ; where both blocks join again
        cmit
        ;;
