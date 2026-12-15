; Sums one flash range and branches from its verdict into the next range's loop
;
; Boot ROM bank 0, in place at 0x3ff0000; the windows are 0x3ff11c0-0x3ff1200, 0x3ff12f0-0x3ff1308.
;     # the assembler reads an address range only for a CMS image, so cut each window;
;     # one command a piece, joined in this order with the line that names what is left out
;     dd if=rom.bin of=w1.bin bs=1 skip=$((0x711c0)) count=$((0x40))
;     python3 tools/cms-asm emit w1.bin --base 0x3ff11c0 --dialect listing --out flash/selfcheck-chain-1.asm
;     dd if=rom.bin of=w2.bin bs=1 skip=$((0x712f0)) count=$((0x18))
;     python3 tools/cms-asm emit w2.bin --base 0x3ff12f0 --dialect listing --out flash/selfcheck-chain-2.asm
;     python3 tools/cms-asm build flash/selfcheck-chain.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Both bounds are long immediates, so the range this block covers is fixed in the code and not
; read from a table. On a 2 MB part the chapter's map takes 0xffffec00 to flash offset 0x7ec00,
; which is 0xec00 into the loader's own 64 KiB window: the 3.7 KB block in the chapter's range
; table. The two ways out of the loop both leave for 0x3ff12f0, so the code left out between the
; kept pieces is not on the path from one to the other, and the accumulator and the walking
; pointer reach the verdict in the registers the loop leaves them in. The equal branch leads to
; 0x3ff1ad0, where `selfcheck-sum.asm`'s window opens, so one range's check hands on to a further
; block rather than coming round as another pass of one loop. That the equal branch is the one
; that carries on is what `selfcheck-verdict.asm` says of the same operation at 0x3ff1ef0.

.dialect listing
.org 0x3ff11c0

; ---- the range, and the accumulator ----
        ALU0  addil %r45,%zero,0xffffec00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the range's start
        imm32 0xffffec00
        ;;                                           ; end of the group
        ALU0  addil %r43,%zero,0xfffffaa0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and its end
        imm32 0xfffffaa0
        ;;
        ALU1  sub %sink,%r45,%r43                    ; start against end
        ALU0  or %r44,%zero,%zero                    ; the accumulator, at zero
        ;;
        ALU0  or_f1 %r41,%zero,{lo8=0xff}
        BRU   br.nb 0x3ff12f0 {t=5}
        ;;
L_3ff11e0:

; ---- one word a pass ----
        LSU   ld_2 %r40,[%r45] ; sel=1               ; four bytes of flash
        ALU1  addi %r45,%r45,4
        ;;
        ALU1  sub %sink,%r45,%r43                    ; the walking pointer against the end
        ALU0  add %r44,%r44,%r40
        ;;
        ALU0  or_f1 %r41,%zero,{lo8=0xff}
        BRU   br.b L_3ff11e0 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x3ff12f0 {t=4}
        ;;

; ---- 0x3ff1200-0x3ff12f0 omitted: flash words read into on-die local cells, reached from elsewhere ----
.org 0x3ff12f0

; ---- the verdict, and the next range ----
        LSU   ld_2 %r46,[%r45] ; sel=1               ; the stored sum, where the walking pointer stopped
        ALU1  nop  {op=0x148}
        ;;
        ALU1  sub %sink,%r44,%r46                    ; against the accumulated one
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x3ff1ad0 {t=5}                  ; equal -> carry on, at the next range's loop
        ;;
