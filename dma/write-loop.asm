; Takes each word from a special register and stores it with the store-DMA operation
;
; CMS 4.5.2, 0x187348-0x1873c0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x187348-0x1873c0 --dialect listing --out dma/write-loop.asm
;     python3 tools/cms-asm build dma/write-loop.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A second path, entered at 0x187348, which the path that loads does not reach: the group at
; 0x187340 above it branches unconditionally to slot 428. The loop head is 0x187390, slot 510,
; which both of this window's branches name, and the store there is the image's only site for
; opcode 0x064 in the LSU slot.

.dialect listing
.org 0x187348

; ---- the path's entry, and the flag word it tests ----
        LSU   ldi %r52,[sel5:206]                    ; a word of on-die local data at index 206
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  or %r53,%r52,%zero
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r48,sr9  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; a flag word, out of bank-1 sr9
        ALU0  nop  {op=0x148}
        ;;
        ALU1  wrsr1 sr49,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  andi_2.c %sink,%r48,64                 ; bit 6 of that word
        ;;
        ALU0  or %r57,%zero,%zero
        BRU   op         {word=0xa88001fe}           ; br.eq.m module=0,slot=510  ; slot 510 is 0x187390 below: this branch enters the loop, the one at the end repeats it
        ;;
        ALU1  wrsr1 sr13,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  wrsr2 sr11,%zero  {op=0x168}  {w=3}  {imm=0xff}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r52,sr10  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the address the stores walk, out of bank-1 sr10
        ALU0  nop  {op=0x148}
        ;;
        ALU1  or %r53,%r52,%zero
        ALU0  nop  {op=0x148}
        ;;

; ---- the loop: the datum, the store, the step ----
        ALU1  011101011 %r0,%r13,0  {op=0x0eb}  {t=2}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r57,%r57,4                       ; overwritten by the read in the group below before any store sees it
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r57,sr13  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the datum, out of bank-1 sr13 and not out of a load
        ALU0  nop  {op=0x148}
        ;;
        ALU1  rdsr1 %r56,sr9  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the flag word again
        ALU0  nop  {op=0x148}
        ;;
        LSU   001100100 [%r52],%r57 ; sel=8  {op=0x064}  ; the store-DMA operation, the image's only LSU site for these nine bits
        ALU1  andi_2.c %sink,%r56,96                 ; two bits of it, which the branch below tests
        ;;
        ALU0  addi %r52,%r52,4                       ; one word on
        BRU   op         {word=0xa88001fe}           ; br.eq.m module=0,slot=510
        ;;
