; Reads the page-present bitmap's words back and tests each one's bits from bit 0 upward on CMS 4.4.0#3
;
; CMS 4.4.0#3, 0x0a1630-0x0a1690.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a1630-0x0a1690 --dialect listing --out paging/present-bitmap-sweep-4403.asm
;     python3 tools/cms-asm build paging/present-bitmap-sweep-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The sweep `present-bitmap-sweep.asm` opens at 0x0a16f0 on 4.5.2, here at 0x0a1630. The base it
; sets is 0x0022f338, which is the first of the eight words `refill-sites-4403.asm` writes a bit
; into, and 0x134 above the word that file reads at 0x0022f204; the pair on 4.5.2 is 0x002376f4 and
; 0x002375c0, the same 0x134 apart. The table base and a word counter are set from %zero, each word
; is read through selector 20, and 0x1000 runs beside the bit the inner loop tests.

.dialect listing
.org 0x0a1630
L_0a1630:

; ---- the table base, and the address its first bit stands for ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r59,%r60,%zero                     ; the address bit 0 of the first word stands for
        ALU0  addil %r25,%zero,0x0022f338  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the bitmap's first word
        imm32 0x0022f338
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r26,%zero,%zero                    ; the word counter
        ALU0  oril %r29,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 4 KiB, one page
        imm32 0x00001000
        cmit2
        ;;
L_0a1650:

; ---- one word, and whether it holds any bit at all ----
        LSU   ld %r40,[%r25] ; sel=20  {t=4}         ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r28,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the same page step again, for the inner loop
        imm32 0x00001000
        cmit2
        ;;
        ALU1  add %r42,%r59,%r29                     ; one page past the first page this word covers
        ALU0  sub %sink,%r40,%zero                   ; the condition the branch in the group below takes
        cmit
        ;;
        ALU0  or %r41,%r59,%zero                     ; the page bit 0 stands for
        BRU   br.eq 0x0a1768 {t=5}                   ; no bit set anywhere in the word: on to the next word
        cmit
        ;;
L_0a1670:

; ---- bit 0 of the word, and the page it stands for ----
        ALU1  or %r44,%r41,%zero
        ALU0  andi_2.c %sink,%r40,1                  ; bit 0, discarded to %sink for its condition alone
        cmit
        ;;
        ALU0  sub %sink,%r41,%r42                    ; the condition the branch in the group below takes
        BRU   br.eq 0x0a1790 {t=5}                   ; bit 0 clear: nothing to do for this page
        cmit
        ;;
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  addi %r32,%r41,32
        ALU0  or %r43,%r42,%zero
        BRU   br.nb 0x0a17b8 {t=5}
        cmit
        cmit2
        ;;
