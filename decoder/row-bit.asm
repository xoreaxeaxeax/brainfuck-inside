; Sets the context register's dispatch bits from the CS and SS descriptor attribute words
;
; CMS 4.5.2, 0x090850-0x0908e0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x090850-0x0908e0 --dialect listing --out decoder/row-bit.asm
;     python3 tools/cms-asm build decoder/row-bit.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two descriptor attributes reach two bits of one context register, and bit 20 is the one the
; dispatcher selects a handler table row on. The clear that opens the window takes out bits 16
; through 29 before either bit is set, so both are rebuilt from the descriptors on every pass
; rather than left standing from the pass before.

.dialect listing
.org 0x090850
L_090850:
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group

; ---- the context register, cleared of both bits ----
        ALU1  rdsr %r39,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the context register the dispatcher reads
        ALU0  nop  {op=0x148}
        ;;

; ---- the CS attribute word, and bit 20 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr1 %r37,sr17  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; sr17 carries the CS descriptor's attributes
        ALU0  andil %r38,%r39,0xc000ffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 16 through 29 cleared
        imm32 0xc000ffff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr33,%r38  {w=3}  {t=2}
        ALU0  andil_2.c %sink,%r37,0x00004000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 14 of it, with only the condition kept
        imm32 0x00004000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr1 %r34,sr18  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; sr18 carries the SS descriptor's attributes
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0908e0 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r36,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andil_2.c %sink,%r34,0x00004000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00004000
        ;;
        ALU0  oril %r35,%r36,0x00100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20 set: the bit the row select tests
        imm32 0x00100000
        ;;
        ALU1  wrsr sr33,%r35  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        cmit
        ;;
L_0908c0:

; ---- the SS attribute word's block, and bit 23 ----
        ALU1  rdsr %r35,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  oril %r34,%r35,0x00800000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and bit 23 from that one
        imm32 0x00800000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr33,%r34  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
