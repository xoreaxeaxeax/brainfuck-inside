; Branches to a different handler from each of ten consecutive slots on CMS 4.4.0#3
;
; CMS 4.4.0#3, 0x17deb0-0x17df50.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x17deb0-0x17df50 --dialect listing --out paging/module-0-slots-4403.asm
;     python3 tools/cms-asm build paging/module-0-slots-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Module 0 starts at 0x17deb0 on this build, where `dma/event-vectors.asm` finds the same run of
; sixteen-byte slots at 0x1863a0 on 4.5.2, so the module-space slot address 0x04000098 that
; `vector-select-4403.asm` forms reaches the branch word at 0x17df48 and the module-relative branch
; in the third slot resolves against this base. Six slots read a special register or a device cell
; into %r48 through %r51 before leaving. Slot 9's branch goes to 0x11c970, the paging-off handler
; the same routine selects between, so the shipped image sends this vector there until the patch
; rewrites the word.

.dialect listing
.org 0x17deb0

; ---- slot 0 ----
        ALU0  nop  {op=0x148}
        BRU   br 0x121710 {t=4}
        ;;                                           ; end of the group
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- slot 1 ----
        ALU0  nop  {op=0x148}
        BRU   br 0x122200 {t=4}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- slot 2 ----
        LSU   nop.lsu  {op=0x02c}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x808001c4}           ; br.m module=0,slot=452, which is 0x17ecd0 from this base
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- slot 3 ----
        ALU1  001000000.w0 %r0,%r0,%r0  {op=0x040}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x121b80 {t=4}
        ;;

; ---- slot 4 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr1 %r48,sr3  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  ori %r49,%zero,4
        BRU   br 0x120fc0 {t=4}
        cmit
        ;;

; ---- slot 5 ----
        ALU1  rdsr1 %r49,sr49  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x120f00 {t=4}
        ;;

; ---- slot 6 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x121910 {t=4}
        cmit
        ;;

; ---- slot 7 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x1186d0 {t=4}
        cmit
        ;;

; ---- slot 8 ----
        LSU   ldi_2 %r51,[sel6:34]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x1225a0 {t=4}
        ;;

; ---- slot 9, whose branch word the vector patch rewrites ----
        LSU   ldi_2 %r50,[sel6:8]
        ALU1  rdsr %r48,sr1  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU0  ori %r49,%zero,33
        BRU   br 0x11c970 {t=4}                      ; 0x17df48: the word read, masked and stored back
        ;;
