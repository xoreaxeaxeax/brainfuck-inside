; x86's DIV worker on 4.4.0#3, whose 149 slots hold 56 divide steps
;
; CMS 4.4.0#3, 0x0985a0-0x098800.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0985a0-0x098800 --dialect listing --out emulator/divide-worker-4403.asm
;     python3 tools/cms-asm build emulator/divide-worker-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The window is the whole routine. `cms-dis --xrefs 0x0985a0` reports one `call`, and
; `cms-dis --func 0x0985a0` reports `routine 0x985a0-0x987f0, 72 bundles, 1 entry` -- where that end
; is the address of the last bundle and not the byte after it, since the next entry label is
; `loc_098800`. Taking the span as `0x0985a0-0x0987f0` drops that last bundle and yields 145 slots;
; `0x0985a0-0x098800` yields 149, which is the figure the pi chapter states.
;
; Of those 149, the divide step holds 56: `divstep` 32, `divstep.h` 16 and `divstep.b` 8. The
; shift that shares each step's bundle appears 54 times -- `shl1s.c` 31, `shl1s_f2.c` 15,
; `shl1s_f1.c` 7 and `shli.c` 1 -- and the remaining slots are 14 `nop`, 4 `nop.lsu`, 3 `wrsr`,
; 3 `br`, 2 `br.nbe`, 2 `subil` and 1 `sub`.
;
; Three `divstep` widths in one routine is the part the 4.5.2 chain does not show: `divide-chain.asm`
; spans `0x0984f0-0x0985a0` and `0x0986a0-0x0986c0` on 4.5.2 and stops where this window starts.
; Whether the `.h` and `.b` runs serve the 16- and 8-bit forms of `DIV` is UNKNOWN from this window
; alone; the entry's one caller would settle which operand widths reach it.

.dialect listing
.org 0x0985a0
L_0985a0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r60,%r0,%r40
        ALU0  sub %sink,%r2,%zero
        imm32 0x14b00000
        ;;
        ALU1  rdsr %r59,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  000101000 %r0,%r40,%zero  {op=0x028}
        ;;
        ALU0  000111000 %r0,%r40,%r2  {op=0x038}
        BRU   br.ne L_098630 {t=5}
        ;;
        ALU0  subil %sink,%r60,0x000000ff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000ff
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nbe L_098750 {t=5}
        ;;
        ALU1  shl_f1.c %r36,%r0,{lo8=0x01}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  divstep.b %r34,%r2,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r35,%r36,{lo8=0x01}
        ;;
        ALU1  divstep.b %r45,%r34,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r60,%r35,{lo8=0x01}
        ;;
        ALU1  divstep.b %r43,%r45,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r44,%r60,{lo8=0x01}
        ;;
        ALU1  divstep.b %r41,%r43,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r42,%r44,{lo8=0x01}
        ;;
        ALU1  divstep.b %r38,%r41,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r39,%r42,{lo8=0x01}
        ;;
        ALU1  divstep.b %r36,%r38,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r37,%r39,{lo8=0x01}
        ;;
        ALU1  divstep.b %r34,%r36,%r40  {op=0x068}
        ALU0  shl1s_f1.c %r35,%r37,{lo8=0x01}
        ;;
        ALU1  divstep.b %r2,%r34,%r40  {op=0x068}
        ALU0  shl1s_f1 %r0,%r35,{lo8=0x01}
        ;;
        ALU1  wrsr sr0,%r59  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_098630:
        ALU1  shli.c %r41,%r0,1
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  divstep %r38,%r2,%r40
        ALU0  shl1s.c %r39,%r41,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;
        ALU1  divstep %r2,%r34,%r40
        ALU0  shl1s.c %r0,%r35,1
        ;;
        ALU1  divstep %r45,%r2,%r40
        ALU0  shl1s.c %r58,%r0,1
        ;;
        ALU1  divstep %r43,%r45,%r40
        ALU0  shl1s.c %r44,%r58,1
        ;;
        ALU1  divstep %r41,%r43,%r40
        ALU0  shl1s.c %r42,%r44,1
        ;;
        ALU1  divstep %r38,%r41,%r40
        ALU0  shl1s.c %r39,%r42,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;
        ALU1  divstep %r2,%r34,%r40
        ALU0  shl1s.c %r0,%r35,1
        ;;
        ALU1  divstep %r45,%r2,%r40
        ALU0  shl1s.c %r58,%r0,1
        ;;
        ALU1  divstep %r43,%r45,%r40
        ALU0  shl1s.c %r44,%r58,1
        ;;
        ALU1  divstep %r41,%r43,%r40
        ALU0  shl1s.c %r42,%r44,1
        ;;
        ALU1  divstep %r38,%r41,%r40
        ALU0  shl1s.c %r39,%r42,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;
        ALU1  divstep %r2,%r34,%r40
        ALU0  shl1s.c %r0,%r35,1
        ;;
        ALU1  divstep %r45,%r2,%r40
        ALU0  shl1s.c %r58,%r0,1
        ;;
        ALU1  divstep %r43,%r45,%r40
        ALU0  shl1s.c %r44,%r58,1
        ;;
        ALU1  divstep %r41,%r43,%r40
        ALU0  shl1s.c %r42,%r44,1
        ;;
        ALU1  divstep %r38,%r41,%r40
        ALU0  shl1s.c %r39,%r42,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;
        ALU1  divstep %r2,%r34,%r40
        ALU0  shl1s.c %r0,%r35,1
        ;;
        ALU1  divstep %r45,%r2,%r40
        ALU0  shl1s.c %r58,%r0,1
        ;;
        ALU1  divstep %r43,%r45,%r40
        ALU0  shl1s.c %r44,%r58,1
        ;;
        ALU1  divstep %r41,%r43,%r40
        ALU0  shl1s.c %r42,%r44,1
        ;;
        ALU1  divstep %r38,%r41,%r40
        ALU0  shl1s.c %r39,%r42,1
        ;;
        ALU1  divstep %r36,%r38,%r40
        ALU0  shl1s.c %r37,%r39,1
        ;;
        ALU1  divstep %r34,%r36,%r40
        ALU0  shl1s.c %r35,%r37,1
        ;;
        ALU1  divstep %r2,%r34,%r40
        ALU0  shl1s %r0,%r35,1
        ;;
        ALU1  wrsr sr0,%r59  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_098750:
        ALU0  subil %sink,%r60,0x0000ffff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0000ffff
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nbe L_098630 {t=5}
        ;;
        ALU1  shl_f2.c %r41,%r0,{lo8=0x01}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  divstep.h %r38,%r2,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r39,%r41,{lo8=0x01}
        ;;
        ALU1  divstep.h %r36,%r38,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r37,%r39,{lo8=0x01}
        ;;
        ALU1  divstep.h %r34,%r36,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r35,%r37,{lo8=0x01}
        ;;
        ALU1  divstep.h %r45,%r34,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r60,%r35,{lo8=0x01}
        ;;
        ALU1  divstep.h %r43,%r45,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r44,%r60,{lo8=0x01}
        ;;
        ALU1  divstep.h %r41,%r43,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r42,%r44,{lo8=0x01}
        ;;
        ALU1  divstep.h %r38,%r41,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r39,%r42,{lo8=0x01}
        ;;
        ALU1  divstep.h %r36,%r38,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r37,%r39,{lo8=0x01}
        ;;
        ALU1  divstep.h %r34,%r36,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r35,%r37,{lo8=0x01}
        ;;
        ALU1  divstep.h %r45,%r34,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r60,%r35,{lo8=0x01}
        ;;
        ALU1  divstep.h %r43,%r45,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r44,%r60,{lo8=0x01}
        ;;
        ALU1  divstep.h %r41,%r43,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r42,%r44,{lo8=0x01}
        ;;
        ALU1  divstep.h %r38,%r41,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r39,%r42,{lo8=0x01}
        ;;
        ALU1  divstep.h %r36,%r38,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r37,%r39,{lo8=0x01}
        ;;
        ALU1  divstep.h %r34,%r36,%r40  {op=0x068}
        ALU0  shl1s_f2.c %r35,%r37,{lo8=0x01}
        ;;
        ALU1  divstep.h %r2,%r34,%r40  {op=0x068}
        ALU0  shl1s_f2 %r0,%r35,{lo8=0x01}
        ;;
        ALU1  wrsr sr0,%r59  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
