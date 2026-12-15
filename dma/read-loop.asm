; Reads words of a transfer out of guest-physical memory and writes each into a special register
;
; CMS 4.5.2, 0x1863c0-0x1863d0, 0x187260-0x1872c0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1863c0-0x1863d0 --dialect listing --out dma/read-loop-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x187260-0x1872c0 --dialect listing --out dma/read-loop-2.asm
;     python3 tools/cms-asm build dma/read-loop.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The vector table at 0x1863a0 holds eight bytes a slot, so slot 392 is 0x186fe0 and the loop's
; own back branch to slot 480 is 0x1872a0. The second piece is one path below the handler, and
; no store occurs anywhere in it: every word the loop takes out of guest-physical memory leaves
; through a special register instead.

.dialect listing
.org 0x1863c0

; ---- the vector slot ----
        LSU   nop.lsu  {op=0x02c}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x80800188}           ; br.m module=0,slot=392  ; slot 392 is 0x186fe0, eight bytes a slot from the table at 0x1863a0
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- 0x1863d0-0x187260 omitted: the handler's entry and the groups between the vector and this path ----
.org 0x187260

; ---- the path, and the address it walks ----
        ALU1  wrsr1 sr49,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  or %r49,%r48,%zero
        ;;
        ALU1  wrsr1 sr13,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  wrsr1 sr13,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r48,sr11  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the transfer's address, out of bank-1 sr11
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r57,sr13  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  011101011 %r0,%r49,2  {op=0x0eb}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r50,%r48,-32                     ; that address with its low five bits cleared
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r56,%r50,28                      ; and 28 above it, the limit the loop stops at
        ALU0  or %r55,%zero,%zero
        ;;

; ---- the loop: a word read, and where it goes ----
        LSU   ld_2 %r57,[%r48] ; sel=16              ; a word of the transfer; selector 16 is guest-physical memory
        ALU1  addi %r48,%r48,4                       ; one word on
        ALU0  sub %sink,%r56,%r48                    ; the address against the limit
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr1 sr15,%r57  {op=0x0e8}  {w=3}  {t=2}  ; the word just read, into bank-1 sr15
        ALU0  addi %r55,%r55,4
        BRU   op         {word=0xaa8001e0}           ; br.ne.m module=0,slot=480  ; slot 480 is 0x1872a0, the group above: this loop's back edge
        cmit
        ;;
