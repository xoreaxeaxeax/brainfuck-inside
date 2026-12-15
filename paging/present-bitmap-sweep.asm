; Reads the page-present bitmap's eight words and tests each word's bits from bit 0 upward, a page to a bit
;
; CMS 4.5.2, 0x0a16f0-0x0a1750, 0x0a1818-0x0a1868.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a16f0-0x0a1750 --dialect listing --out paging/present-bitmap-sweep-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a1818-0x0a1868 --dialect listing --out paging/present-bitmap-sweep-2.asm
;     python3 tools/cms-asm build paging/present-bitmap-sweep.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The eight words at 0x002376f4 are the page-present bitmap, and `refill-walk.asm` holds the
; selector-28 write that sets a bit in them. This reads them back: the table base and a word
; counter are set from %zero, each word is read through selector 20, and the counter stops the
; outer loop after eight words. An address runs beside the bit the inner loop tests, 0x1000 to a
; bit and 0x20000 to a word, so bit n of word w stands for the page at index 32w + n. 0x0a16f0 is
; reached from 0x0a1628 inside the routine entered at 0x0a14f0, so the window opens inside that
; routine rather than at an entry of its own, and both of the loop's exits leave it for that
; routine's tail at 0x0a18f0.

.dialect listing

.org 0x0a16f0
L_0a16f0:

; ---- the table base, and the address its first bit stands for ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r59,%r60,%zero                     ; the address bit 0 of the first word stands for
        ALU0  addil %r25,%zero,0x002376f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the bitmap's first word
        imm32 0x002376f4
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r26,%zero,%zero                    ; the word counter
        ALU0  oril %r29,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 4 KiB, one page
        imm32 0x00001000
        cmit2
        ;;
L_0a1710:

; ---- one word, and whether it holds any bit at all ----
        LSU   ld %r40,[%r25] ; sel=20  {t=4}         ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  oril %r28,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the same page step again, for the inner loop
        imm32 0x00001000
        cmit2
        ;;
        ALU1  add %r42,%r59,%r29                     ; one page past the first page this word covers
        ALU0  sub %sink,%r40,%zero                   ; the condition the branch in the group below takes
        cmit
        ;;
        ALU0  or %r41,%r59,%zero                     ; the page bit 0 stands for
        BRU   br.eq 0x0a1818 {t=5}                   ; no bit set anywhere in the word: on to the next word
        cmit
        ;;
L_0a1730:

; ---- bit 0 of the word, and the page it stands for ----
        ALU1  or %r44,%r41,%zero                     ; the page address the omitted block below takes
        ALU0  andi_2.c %sink,%r40,1                  ; bit 0, discarded to %sink for its condition alone
        cmit
        ;;
        ALU0  sub %sink,%r41,%r42                    ; the condition the branch in the group below takes
        BRU   br.eq 0x0a1840 {t=5}                   ; bit 0 clear: nothing to do for this page
        cmit
        ;;
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  addi %r32,%r41,32
        ALU0  or %r43,%r42,%zero
        BRU   br.nb 0x0a1868 {t=5}                   ; past this word's last page
        cmit
        cmit2
        ;;

; ---- 0x0a1750-0x0a1818 omitted: the selector-8 stores a set bit reaches, and a block entered from above the sweep ----

.org 0x0a1818
L_0a1818:

; ---- the next word, and the region it covers ----
        ALU1  addi %r26,%r26,1                       ; the word counter
        ALU0  addi %r25,%r25,4                       ; four bytes to a word
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  subi %sink,%r26,7                      ; the eighth word is the last
        ALU0  addil %r59,%r59,0x00020000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x20000 to a word, 32 pages of 4 KiB
        imm32 0x00020000
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.be 0x0a1710 {t=5}                   ; at or below seven: read the next word
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a18f0 {t=4}                      ; past the eighth: out of the sweep
        cmit
        ;;
L_0a1840:

; ---- the next bit, and the next page with it ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  shri %r40,%r40,1                       ; the next bit, down to bit 0
        ALU0  addil %r41,%r41,0x00001000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and the next page with it
        imm32 0x00001000
        cmit2
        ;;
        ALU1  sub %sink,%r40,%zero                   ; the condition the branch in the group below takes
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  add %r42,%r42,%r28                     ; this word's page range, advanced with it
        BRU   br.ne 0x0a1730 {t=5}                   ; a bit still set above: test the next one
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br L_0a1818 {t=4}                      ; the word is exhausted
        cmit
        ;;
