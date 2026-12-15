; Moves one segment's base register into the register a guest access adds, once per override prefix
;
; CMS 4.5.2, 0x113330-0x113360, 0x113300-0x113330, 0x1132d8-0x113300, 0x112e28-0x112e58, 0x1132a8-0x1132d8, 0x113278-0x1132a8.
;     # one command a piece, joined in this order with the lines that name
;     # which prefix each one handles
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113330-0x113360 --dialect listing --out decoder/segment-override-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113300-0x113330 --dialect listing --out decoder/segment-override-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1132d8-0x113300 --dialect listing --out decoder/segment-override-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x112e28-0x112e58 --dialect listing --out decoder/segment-override-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1132a8-0x1132d8 --dialect listing --out decoder/segment-override-5.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x113278-0x1132a8 --dialect listing --out decoder/segment-override-6.asm
;     python3 tools/cms-asm build decoder/segment-override.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Six handlers of one shape, each reached through the handler table alone and never by a branch.
; A handler sets bits in %r29, stores its segment's index to on-die local data at index 59, and
; copies that segment's base register into %r25. The index is x86's three-bit segment encoding,
; 0 for ES through 5 for GS, and the base register is %r10 plus that index. The pieces are kept
; in that order, which reverses the image's: the five handlers other than DS are one run of code
; from 0x113278 to 0x113360, in the reverse of the order here. The DS handler sits apart,
; immediately above 0x112e58, so it reaches the dispatch by falling into it rather than by
; branching. What reads index 59, and what the constant each handler stores to index 138 selects,
; are both outside these windows.

.dialect listing
.org 0x113330

; ---- the ES prefix, 0x26 ----
        LSU   sti [sel29:59],%zero                   ; the segment index, 0 for ES; sel= names the address space this access touches
        ALU1  ori %r44,%zero,13
        ALU0  andi %r35,%r29,63                      ; %r29 records which prefixes this instruction has carried
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU0  oril %r29,%r35,0x00000088  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bits 3 and 7 set back into that record
        imm32 0x00000088
        ;;
        LSU   sti [sel13:138],%r44
        ALU1  nop  {op=0x148}
        ;;
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        ALU0  or %r25,%r10,%zero                     ; the ES base, into the register a guest data access adds to its offset
        ;;
        ALU0  or %r26,%zero,%zero                    ; the index again, where the dispatch loop leaves 3 for DS
        BRU   br 0x112e58 {t=4}                      ; the second dispatch point
        ;;

.org 0x113300

; ---- the CS prefix, 0x2e ----
        ALU1  ori %r44,%zero,13
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r35,%r29,63
        ALU0  ori %r43,%zero,1
        ;;
        LSU   sti [sel13:138],%r44
        ALU1  or %r26,%r43,%zero
        ALU0  oril %r29,%r35,0x00000088  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000088
        ;;
        LSU   sti [sel29:59],%r43
        ALU1  or %r25,%r11,%zero
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br 0x112e58 {t=4}
        ;;

.org 0x1132d8

; ---- the SS prefix, 0x36 ----
        ALU1  ori %r43,%zero,12                      ; 12 here, where the other five handlers store 13
        ALU0  ori %r45,%zero,2
        ;;
        ALU1  or %r26,%r45,%zero
        ALU0  andi %r35,%r29,63
        ;;
        LSU   sti [sel13:138],%r43
        ALU1  ori %r29,%r35,72                       ; bits 3 and 6, where the other five set bits 3 and 7
        ;;
        LSU   sti [sel29:59],%r45
        ALU1  or %r25,%r12,%zero
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br 0x112e58 {t=4}
        ;;

.org 0x112e28

; ---- the DS prefix, 0x3e, which falls into the dispatch ----
        ALU1  ori %r45,%zero,13
        ALU0  nop  {op=0x148}
        ;;
        ALU1  ori %r44,%zero,3
        ALU0  nop  {op=0x148}
        ;;
        LSU   sti [sel13:138],%r45
        ALU1  andi %r35,%r29,63
        ;;
        LSU   sti [sel29:59],%r44
        ALU1  or %r26,%r44,%zero
        ALU0  oril %r29,%r35,0x00000088  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000088
        ;;
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}
        ALU0  or %r25,%r13,%zero
        ;;

.org 0x1132a8

; ---- the FS prefix, 0x64 ----
        ALU1  ori %r43,%zero,13
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r35,%r29,63
        ALU0  ori %r45,%zero,4
        ;;
        LSU   sti [sel13:138],%r43
        ALU1  or %r26,%r45,%zero
        ;;
        LSU   sti [sel29:59],%r45
        ALU1  or %r25,%r14,%zero
        ALU0  oril %r29,%r35,0x00000088  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000088
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br 0x112e58 {t=4}
        ;;

.org 0x113278

; ---- the GS prefix, 0x65 ----
        ALU1  ori %r45,%zero,13
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r35,%r29,63
        ALU0  ori %r44,%zero,5
        ;;
        LSU   sti [sel13:138],%r45
        ALU1  or %r26,%r44,%zero
        ;;
        LSU   sti [sel29:59],%r44
        ALU1  or %r25,%r15,%zero
        ALU0  oril %r29,%r35,0x00000088  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000088
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br 0x112e58 {t=4}
        ;;
