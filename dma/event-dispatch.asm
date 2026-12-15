; Compares the low four bits of a special register against seven values and branches on each
;
; CMS 4.5.2, 0x187070-0x187100.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x187070-0x187100 --dialect listing --out dma/event-dispatch.asm
;     python3 tools/cms-asm build dma/event-dispatch.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A branch reads its condition from before its own group, so each of the seven answers the compare
; one group above it and not the one beside it. The vector table at 0x1863a0 holds eight bytes a
; slot, which is what turns a branch's slot number into an address. Nothing here writes bank-1
; `sr9`, whose low four bits every compare reads, so the value that picks a path arrives from
; outside this window.

.dialect listing
.org 0x187070

; ---- the value the compares read ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r52,sr9  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; a flag word, out of bank-1 sr9
        ALU0  nop  {op=0x148}
        ;;
        ALU1  or %r48,%zero,%zero
        ALU0  andi %r49,%r52,15                      ; its low four bits
        ;;

; ---- seven compares, and the path each branch takes ----
        LSU   sti [sel13:210],%r52                   ; the same word into on-die local data at index 210
        ALU1  subi %sink,%r49,6
        ;;
        ALU0  addil %r51,%zero,0x00192094  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; an address in CMS's private memory, formed from %zero
        imm32 0x00192094
        ;;
        ALU0  subi %sink,%r49,12
        BRU   op         {word=0xa88001d8}           ; br.eq.m module=0,slot=472  ; on 6: slot 472 is 0x187260, the path that loads
        ;;
        LSU   ld %r48,[%r51] ; sel=4
        ALU1  subi %sink,%r49,14
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa88001d8}           ; br.eq.m module=0,slot=472  ; on 12
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ld %r48,[%r51] ; sel=4
        ALU1  subi %sink,%r49,7
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa88001d8}           ; br.eq.m module=0,slot=472  ; on 14
        cmit
        ;;
        LSU   ldi %r48,[sel5:206]                    ; on-die local data at index 206
        ALU1  subi %sink,%r49,15
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa88001f5}           ; br.eq.m module=0,slot=501,b0  ; on 7: slot 501 is 0x187348, the path that stores
        cmit
        ;;
        ALU0  sub %sink,%r49,%zero
        BRU   op         {word=0xa88001f5}           ; br.eq.m module=0,slot=501,b0  ; on 15
        ;;
        ALU0  subi %sink,%r49,2
        BRU   op         {word=0xa88001bf}           ; br.eq.m module=0,slot=447,b0  ; on 0: slot 447 is 0x187198, a group of filler
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xa880019a}           ; br.eq.m module=0,slot=410  ; on 2: slot 410 is 0x187070, this window's first address
        ;;
        ALU0  cmpacci %r31,%r49,3
        BRU   op         {word=0x8080019a}           ; br.m module=0,slot=410  ; a value none of the seven matched takes this one
        ;;
