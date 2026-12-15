; Zeroes the descriptor's four magic words when one flag bit is set, on the path a full magic match takes
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff21c0-0x3ff2228.
;     # the assembler reads an address range only for a CMS image, so cut the window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x721c0)) count=$((0x68))
;     python3 tools/cms-asm emit w.bin --base 0x3ff21c0 --dialect listing --out reset/magic-erase.asm
;     python3 tools/cms-asm build reset/magic-erase.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two entries arrive here and only one of them reaches the stores. A mismatch on magic word 0, 1
; or 2 enters at the top with `%r45` at zero, and the first branch sends it to the cold-boot path
; before the flags word is read. All four words matching enters two groups lower, at 0x3ff21e0,
; where the fourth compare's own branch sends it. The flags word at 0x410 is the only load in the
; window, and bit 0 of it is the whole condition on the erase: a descriptor accepted with that bit
; set loses the magic that gated it, and the reset after it is cold. The stores go through
; selector 28, the store side of the space the flags word is read from at 20.

.dialect listing
.org 0x3ff21c0

; ---- which entry this is ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r45,%zero                   ; zero for a mismatch on magic words 0 to 2, the only arrivals here
        ALU0  oril %r41,%zero,0x00000410  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the flags word's address
        imm32 0x00000410
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r40,%r41,-16                     ; and sixteen below it, magic word 0
        ALU0  or %r46,%zero,%zero
        BRU   br.eq 0x3ff20f0 {t=5}                  ; all three mismatch arrivals leave here, past the stores below
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the flags word, and bit 0 ----
        LSU   ld %r46,[%r41] ; sel=20                ; the flags word; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi_2.c %sink,%r46,1                  ; bit 0 of it, with only the condition kept
        ALU0  addil %r42,%r53,0x00000426  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000426
        ;;
        ALU0  addi %r44,%r40,4
        BRU   br.eq 0x3ff2370 {t=5}                  ; clear: the stores below are not reached
        ;;

; ---- the four magic words, zeroed ----
        LSU   st [%r40],%zero ; sel=28               ; magic word 0 zeroed
        ALU1  addi %r41,%r44,4
        ;;
        LSU   st [%r44],%zero ; sel=28               ; word 1
        ALU1  addi %r40,%r41,4                       ; and word 3's address, which the last store below takes
        ;;
        LSU   st [%r41],%zero ; sel=28               ; word 2
        ALU1  nop  {op=0x148}
        ;;
        LSU   st [%r40],%zero ; sel=28
        ALU1  nop  {op=0x148}
        ;;
