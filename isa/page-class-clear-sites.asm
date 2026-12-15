; Clears bit 5 of a page's class byte at the two sites `page-class-write.asm` names as omitted
;
; CMS 4.4.0#3, 0x090760-0x090790, 0x0ce930-0x0ce960.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x90760-0x90790 --dialect listing --out isa/page-class-clear-sites-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0xce930-0xce960 --dialect listing --out isa/page-class-clear-sites-2.asm
;     python3 tools/cms-asm build isa/page-class-clear-sites.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Both pieces load the map byte, mask bit 5 out of it with `andil 0x000000df`, store the result and
; call `0x130550`, the walk `page-class-write.asm`'s second piece covers. The two differ in the
; space each touches: the first loads at selector 4 and stores at selector 12, the second loads at
; selector 20 and stores at 28, and the chapter's own selector table pairs a store selector with
; its load selector plus eight. Neither puts the bit back, which is what separates these two and
; the site at `0x0f4218` from `page-class-bit-set.asm`'s fourth.

.dialect listing
.org 0x090760
L_090760:
        LSU   ld.b %r45,[%r44] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  andil %r37,%r45,0x000000df  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000df
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st.b [%r44],%r37 ; sel=12  {op=0x044}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x130550 {t=4}
        ;;

; ---- and the second site, through selector 20 and 28 ----
.org 0x0ce930
        LSU   ldi %r36,[sel21:96]
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=20  {op=0x050}
        ALU1  000111000 %r31,%r36,%r40  {op=0x038}
        cmit
        ;;
        ALU0  andil %r34,%r36,0x000000df  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000df
        cmit
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st.b [%r35],%r34 ; sel=28  {op=0x044}  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x130550 {t=4}
        cmit
        cmit2
        ;;
