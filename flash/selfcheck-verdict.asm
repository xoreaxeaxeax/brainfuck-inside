; Compares the accumulated sum against the stored one and takes one of two exits
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff1ee0-0x3ff1f10.
;     # the assembler reads an address range only for a CMS image, so cut the window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x71ee0)) count=$((0x30))
;     python3 tools/cms-asm emit w.bin --base 0x3ff1ee0 --dialect listing --out flash/selfcheck-verdict.asm
;     python3 tools/cms-asm build flash/selfcheck-verdict.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The stored sum is read at selector 1, the space ROM and flash reads take, so the verdict is
; taken against the word in flash and not against a copy of it. The two exits part at the equal
; branch: a match leaves for 0x3ff0da0, and the groups a mismatch falls into store a word, put a 1
; in %r40 and branch to 0x3ff29a0. Neither the address that store writes through nor the word it
; writes is set here: they arrive in %r0 and %r41 from outside the window.

.dialect listing
.org 0x3ff1ee0

; ---- the comparison, and the exit a match takes ----
        LSU   ld_2 %r46,[%r45] ; sel=1               ; the stored sum
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  sub %sink,%r44,%r46                    ; against the accumulated one
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x3ff0da0 {t=5}                  ; equal -> carry on
        ;;

; ---- and the one a mismatch takes ----
        LSU   001000101.w0 [%r0],%r41 ; sel=13  {op=0x045}  ; a store form the disassembler does not name
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  ori %r40,%zero,1
        BRU   br 0x3ff29a0 {t=4}
        ;;
