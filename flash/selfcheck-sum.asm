; Sums a range of flash at a four-byte stride and compares it against the sum stored at its end
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff1ad0-0x3ff1b10.
;     # the assembler reads an address range only for a CMS image, so cut the window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x71ad0)) count=$((0x40))
;     python3 tools/cms-asm emit w.bin --base 0x3ff1ad0 --dialect listing --out flash/selfcheck-sum.asm
;     python3 tools/cms-asm build flash/selfcheck-sum.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Both bounds are long immediates, so the range this pass covers is fixed here and not passed
; in. On a 2 MB part the chapter's map takes 0xffffe000 to flash offset 0x7e000, which is 0xe000
; into the loader's own 64 KiB window, and 0x60 bytes at a four-byte stride is 24 words: the
; chapter's second literal pool, one of the six ranges the self-check covers. The comparison
; against the stored word is `selfcheck-verdict.asm`'s window, at the 0x3ff1ee0 both the loop's
; exit and the branch that skips it leave to.

.dialect listing
.org 0x3ff1ad0

; ---- the range, and the accumulator ----
        ALU0  addil %r45,%zero,0xffffe000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the range's start
        imm32 0xffffe000
        ;;                                           ; end of the group
        ALU0  addil %r43,%zero,0xffffe060  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and its end
        imm32 0xffffe060
        ;;
        ALU1  sub %sink,%r45,%r43                    ; start against end
        ALU0  or %r44,%zero,%zero                    ; the accumulator, at zero
        ;;
        ALU0  or_f1 %r41,%zero,{lo8=0xff}
        BRU   br.nb 0x3ff1ee0 {t=5}
        ;;
L_3ff1af0:
        LSU   ld_2 %r40,[%r45] ; sel=1               ; four bytes of flash
        ALU1  addi %r45,%r45,4
        ;;
        ALU1  sub %sink,%r45,%r43                    ; start against end
        ALU0  add %r44,%r44,%r40
        ;;
        ALU0  or_f1 %r41,%zero,{lo8=0xff}
        BRU   br.b L_3ff1af0 {t=5}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x3ff1ee0 {t=4}
        ;;
