; Decides whether CMS claims an I/O port, from three fixed ports and one it stores
;
; CMS 4.5.2, 0x0a0860-0x0a09a0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa0860-0xa09a0 --dialect listing --out vulnerabilities/port-claim.asm
;     python3 tools/cms-asm build vulnerabilities/port-claim.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The port arrives in the low 16 bits of `%r2`, and what leaves in `%r40` is -1 for a port this
; routine answers for and the port's number for one it does not. 0x64 leaves with -1 at
; `0x0a0870`, where the select next to the return takes the -1 beside it on an equal compare, and
; 0x60, 0x92 and the PCI configuration pair `0xcf8`-`0xcff` all leave with -1 through `0x0a08a0`.
; The 0 at `0x0a08f0` is the number of port 0, because the condition that branch reads is the
; `sub %sink,%r40,%zero` of the group above it and not the 0x60 compare beside it. Six of the
; seven callers test what came back against -1 and against nothing else, store it, and hand it to
; a second routine as the address of a selector-10 store, so 0 and a port travel one path and
; neither is a second status; the seventh tests it against nothing. Which port leaves by which
; exit is `[CONFIRMED]`, read off the condition each branch takes over the control-flow graph, and
; that -1 stands for a port CMS answers for itself is `[INFERRED]` on a selector-10 store being
; a write to the bus. Only a port matching none of the fixed tests reaches the cell at
; `0x002375e0`, which the configuration write at `0x0a40a0` sets from dword 0x78 of the north
; bridge's shadow and the shadow's initializer leaves at -1, so a relocation reaches a port only
; where those tests have already let it through. Everything that gets that far reaches the fourth
; return at `0x0a0990`, which decides between -1 and the port the same way the first does -- a
; `sel.c2` taking the -1 beside it. What narrows the candidate on the way there is a cascade over
; four further slots at selector 5 indices 218 to 221, each compared against the caller's size of
; 4 and folded in by a `sel.c3`: those four are guest-programmable port traps of their own,
; written from the north bridge's configuration dwords 0xd8, 0xe0, 0xe8 and 0xf0, so the
; relocatable port this section is about is one of five and not one.

.dialect listing
.org 0x0a0860
L_0a0860:
        ALU1  101000000 %r35,%r2,%zero  {op=0x140}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  ori %r34,%zero,-1
        ALU0  subi %sink,%r35,100
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r34,%r35
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r40,%zero
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_0a08b0 {t=5}
        cmit
        ;;
        ALU0  subi %sink,%r40,96
        BRU   br.eq L_0a08f0 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0a08f8 {t=5}
        ;;
L_0a08a0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r40,%zero,-1
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_0a08b0:
        ALU0  subil %sink,%r40,0x00000092  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000092
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0a08a0 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.b L_0a08f8 {t=5}
        ;;
        ALU0  subil %sink,%r40,0x00000cff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000cff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_0a08f8 {t=5}
        ;;
        ALU0  subil %sink,%r40,0x00000cf7  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000cf7
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.be L_0a08f8 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br L_0a08a0 {t=4}
        ;;
L_0a08f0:
        ALU0  or %r40,%zero,%zero
        BRU   br 0x000000 {t=0}                      ; ret
        ;;
L_0a08f8:
        ALU0  addil %r41,%zero,0x002375e0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002375e0
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r42,[%r41] ; sel=20
        ALU1  ori %r34,%zero,-1
        ;;
        LSU   ldi %r38,[sel5:218]
        ALU1  sub %sink,%r40,%r42
        ;;
        LSU   ldi %r37,[sel20:157]
        ALU1  sel.c2 %r60,%r34,%r40
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub_2 %r35,%r38,%r60
        ALU0  addil %r40,%r37,0x0000056a  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000056a
        ;;
        ALU1  subi %sink,%r35,4
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r59,[sel5:219]
        ALU1  sel.c3 %r44,%r34,%r60  {op=0x1b8}
        ;;
        ALU1  sub_2 %r58,%r59,%r44
        ALU0  nop  {op=0x148}
        ;;
        ALU1  subi %sink,%r58,4
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r43,[sel5:220]
        ALU1  sel.c3 %r41,%r34,%r44  {op=0x1b8}
        ;;
        ALU1  sub_2 %r42,%r43,%r41
        ALU0  nop  {op=0x148}
        ;;
        ALU1  subi %sink,%r42,4
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r39,[sel5:221]
        ALU1  sel.c3 %r37,%r34,%r41  {op=0x1b8}
        ;;
        ALU1  sub_2 %r38,%r39,%r37
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.h %r40,[%r40] ; sel=4  {op=0x050}
        ALU1  subi %sink,%r38,4
        ;;
        ALU1  sel.c3 %r35,%r34,%r37  {op=0x1b8}
        ALU0  101000000 %r36,%r40,%zero  {op=0x140}
        ;;
        ALU1  sub %sink,%r36,%r35
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r34,%r35
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
