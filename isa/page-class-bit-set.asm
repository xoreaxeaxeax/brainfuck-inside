; Forces a page's class byte to bit 5 set, where the three sites beside it clear that bit alone
;
; CMS 4.4.0#3, 0x0b2828-0x0b2860.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0xb2828-0xb2860 --dialect listing --out isa/page-class-bit-set.asm
;     python3 tools/cms-asm build isa/page-class-bit-set.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The map byte's address arrives in `%r25`, formed the same way the three clearing sites form
; theirs. The byte is loaded, `andil 0x000000df` takes bit 5 out of it, and `ori %r60,%r26,32` puts
; that bit straight back before the store, so the pair leaves the byte with bit 5 SET whatever it
; held. The three sites `page-class-write.asm` covers run the same load and the same mask and store
; the result, which is what "the three sites that clear the high bit alone" means and why this
; fourth one is not among them. This window ends on a branch rather than the call those three make.

.dialect listing
.org 0x0b2828
        LSU   ldi %r27,[sel21:96]
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld.b %r27,[%r25] ; sel=20  {op=0x050}
        ALU1  000111000 %r31,%r27,%r28  {op=0x038}
        cmit
        ;;
        ALU0  andil %r26,%r27,0x000000df  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000df
        cmit
        ;;
        ALU1  ori %r60,%r26,32
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st.b [%r25],%r60 ; sel=28  {op=0x044}  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0b29d0 {t=4}
        cmit
        cmit2
        ;;
