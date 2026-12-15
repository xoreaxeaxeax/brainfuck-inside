; Recomposes the ROM bank-select byte from a special register, by one of two compositions bit 7 of that byte selects
;
; CMS 4.5.2, 0x0a4620-0x0a4640, 0x0a4918-0x0a4980, 0x0a4b30-0x0a4b60.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a4620-0x0a4640 --dialect listing --out vulnerabilities/bank-select-read-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a4918-0x0a4980 --dialect listing --out vulnerabilities/bank-select-read-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a4b30-0x0a4b60 --dialect listing --out vulnerabilities/bank-select-read-3.asm
;     python3 tools/cms-asm build vulnerabilities/bank-select-read.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Reached from the configuration-read dispatcher with the requested offset in %r40, where 0xa0 is
; the dword `+0xA1` sits in. Both compositions read the register and store one byte into the same
; cell, and what decides which of them runs is a bit of that byte, so what a read composes depends
; on what the read before it wrote. Selector 20 and selector 28 are CMS's own memory, so the cell
; is a copy of the register and not the register. Both leave for 0x0a48d8, which
; `../hardware/boundary-readback.asm` shows loading the shadow dword at the requested offset and
; returning it. What sets bit 7, what writes the register, and how %r40 is formed are all outside
; these ranges.

.dialect listing
.org 0x0a4620
L_0a4620:

; ---- the offset, and the two addresses a composition reads ----
        ALU0  subil %sink,%r40,0x000000a0  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the dword that holds the bank-select byte
        imm32 0x000000a0
        ;;                                           ; end of the group
        ALU0  addil %r44,%zero,0x00237259  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the shadow cell for 0xa1
        imm32 0x00237259
        ;;
        ALU0  oril %r42,%zero,0x0000047c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the device word read below
        imm32 0x0000047c
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0a4918 {t=5}
        ;;

; ---- 0x0a4640-0x0a4918 omitted: the code the dispatcher's other offsets reach ----
.org 0x0a4918
L_0a4918:

; ---- which composition this read takes ----
        ALU1  or %r41,%r44,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r41,[%r44] ; sel=20  {op=0x050}  ; the byte a composition last left there; sel= names the address space this access touches
        ALU1  rdsr2 %r59,sr54  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the ROM-control register
        ;;
        ALU0  andil_2.c %sink,%r41,0x00000080  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 7 of that byte
        imm32 0x00000080
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0a4b30 {t=5}                   ; clear: the composition below
        ;;

; ---- bit 7 set: 0x80, three bits of the register, and one bit of the device word ----
        LSU   ld_2 %r60,[%r42] ; sel=6               ; the device word at 0x47c
        ALU1  andi %r45,%r59,7
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r58,%r60,9
        ALU0  oril %r44,%r45,0x00000080  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000080
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r43,%r58,32                      ; bit 5 of the byte being composed
        ALU0  addil %r42,%zero,0x00237259  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237259
        ;;
        ALU1  or %r41,%r43,%r44
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r42],%r41 ; sel=28  {op=0x044}  ; into the cell the test above read
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0a48d8 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- 0x0a4980-0x0a4b30 omitted: the code the offsets above 0xa0 reach ----
.org 0x0a4b30
L_0a4b30:

; ---- bit 7 clear: six bits of the register ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr2 %r43,sr54  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addil %r42,%zero,0x00237259  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237259
        ;;
        ALU1  andi %r41,%r43,63                      ; six bits, so bit 7 comes out clear
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r42],%r41 ; sel=28  {op=0x044}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0a48d8 {t=4}
        cmit
        ;;
