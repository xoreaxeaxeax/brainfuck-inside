; Writes a new EFLAGS word and returns unless one of two bits is set in it or one of two others differs from the installed copy
;
; CMS 4.5.2, 0x186570-0x1865b8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x186570-0x1865b8 --dialect listing --out decoder/flags-change-test.asm
;     python3 tools/cms-asm build decoder/flags-change-test.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The word about to be installed arrives in %r40 and sr0 holds the one it replaces, which
; ../hardware/README.md gives as the working EFLAGS copy. Clearing two of the four tested bits out
; of the installed word before the exclusive-or makes the difference read as the new word's own bit
; for those two and as a change for the other two, and one test over all four shares one exit, so a
; reader of that exit learns that one of the four fired and not which. Bit 10 is tested on its own
; and reaches index 32 as 1 or 255. Which architectural flag sits at each bit is not shown here,
; nor is whether a guest `POPF` reaches this write or the other site at 0x114650.

.dialect listing
.org 0x186570

; ---- the old word, with the two bits that read from the new one cleared ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r41,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the installed word
        ALU0  andil_2.c %sink,%r40,0x00000400  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 10, read by the select two groups below
        imm32 0x00000400
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r22,%zero,1
        ALU0  andil %r41,%r41,0xfffefeff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 8 and 16 out of the old word
        imm32 0xfffefeff
        ;;

; ---- the difference, and the four bits the test covers ----
        ALU1  sel.c2 %r22,%r22,255                   ; 1 where bit 10 is clear, 255 where it is set
        ALU0  xor %r41,%r41,%r40
        ;;
        ALU0  andil_2.c %sink,%r41,0x00070100  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 8, 16, 17 and 18
        imm32 0x00070100
        ;;

; ---- the write, and the two exits ----
        LSU   sti [sel29:32],%r22                    ; selector 29 stores to on-die local data, at fixed index 32
        ALU1  wrsr sr0,%r40  {w=3}  {t=2}            ; the new word, installed whichever exit is taken
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq  ; where none of the four moved
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x090a50 {t=4}                      ; otherwise on to 0x090a50
        ;;
