; Tests the address the loading path advanced and exits to a group above both transfer loops
;
; CMS 4.5.2, 0x1872c0-0x187348.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1872c0-0x187348 --dialect listing --out dma/read-exit.asm
;     python3 tools/cms-asm build dma/read-exit.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing here writes `%r48`, the address the loop above this window advances by four a word.
; A branch reads its condition from before its own group, so each of the two exits answers the
; compare one group above it and not the one beside it. The three selects write `%r49` from `%r49`
; and `%zero`, so the word that reaches bank-2 `sr11` is either zero or a value formed above this
; window, and which of the two it is cannot be read here.

.dialect listing
.org 0x1872c0

; ---- the address against a 4 KiB boundary ----
        ALU0  andil_2.c %sink,%r48,0x00000fff  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000fff
        ;;                                           ; end of the group

; ---- the selects, and the two special registers they end at ----
        ALU1  rdsr1 %r53,sr49  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; a status word, out of bank-1 sr49
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r51,[sel5:217]                    ; on-die local data at index 217
        ALU1  sel.c2 %r52,%zero,%r49
        ALU0  andil_2.c %sink,%r53,0x00000408  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 3 and 10 of that status word
        imm32 0x00000408
        ;;
        ALU1  sel.c2 %r50,%r52,%zero
        ALU0  sub %sink,%r51,%zero
        ;;
        ALU1  sel.c2 %r49,%r50,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr2 sr11,%r49  {op=0x168}  {w=3}  {t=2}
        ALU0  sub %sink,%r49,%zero
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr2 sr8,%zero  {op=0x168}  {w=3}  {imm=0xff}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa88001ac}           ; br.eq.m module=0,slot=428  ; slot 428 is 0x187100, above both paths that move words
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- a second status test, and the branch that ends the path ----
        LSU   ld_2 %r57,[%r48] ; sel=16              ; selector 16 is guest-physical memory
        ALU1  nop  {op=0x148}
        ;;
        ALU1  rdsr %r49,sr8  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; bank-0 sr8, which the firmware names %pci_status
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andil_2.c %sink,%r49,0x00000400  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 10 of it
        imm32 0x00000400
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xaa8001bf}           ; br.ne.m module=0,slot=447,b0  ; slot 447 is 0x187198, a group of filler above both paths
        ;;
        LSU   sti [sel13:206],%r48                   ; the address, into on-die local data at index 206
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x808001ac}           ; br.m module=0,slot=428  ; unconditional, so this path never reaches the storing one
        ;;
