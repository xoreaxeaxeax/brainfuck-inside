; Reads the resume descriptor and matches the magic that gates it
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff2060-0x3ff20f0.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x72060)) count=$((0x90))
;     python3 tools/cms-asm emit w.bin --base 0x3ff2060 --dialect listing --out reset/resume-check.asm
;     python3 tools/cms-asm build reset/resume-check.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The descriptor sits at offset 0x400 of the loader's region. Its first words are read and
; compared against a fixed magic, and the resume address is taken from it only once they match.

.dialect listing
.org 0x3ff2060

; ---- the descriptor, and its first three magic words ----
        ALU0  oril %r48,%zero,0x00000400  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the descriptor, at 0x400
        imm32 0x00000400
        ;;                                           ; end of the group
        ALU1  addi %r42,%r48,4                       ; the address of word 1
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r44,[%r48] ; sel=20                ; sel= names the address space this access touches
        ALU1  addi %r41,%r48,8                       ; the address of word 2
        ;;
        ALU0  subil %sink,%r44,0xce4907ed  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; word 0 against the first magic, with only the condition kept
        imm32 0xce4907ed
        ;;
        LSU   ld %r46,[%r42] ; sel=20                ; word 1
        ALU1  or %r45,%zero,%zero                    ; zero in %r45, which the erase entry at 0x3ff21c0 tests
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x3ff21c0 {t=5}                  ; a mismatch here leaves for that entry
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ld %r40,[%r41] ; sel=20                ; word 2
        ALU1  nop  {op=0x148}
        ALU0  subil %sink,%r46,0x4f3eca44  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; word 1 against the second magic
        imm32 0x4f3eca44
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x3ff21c0 {t=5}
        ;;
        ALU0  subil %sink,%r40,0x6d446f31  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; word 2 against the third magic
        imm32 0x6d446f31
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x3ff21c0 {t=5}
        ;;

; ---- the fourth word, and the flags word's address ----
        ALU1  addi %r45,%r48,12                      ; word 3's address
        ALU0  nop  {op=0x148}
        ;;
        ALU0  oril %r41,%zero,0x00000410  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the flags word's address, read past this window
        imm32 0x00000410
        ;;
        LSU   ld %r48,[%r45] ; sel=20                ; word 3
        ALU1  ori %r44,%zero,1                       ; the 1 the select takes on one answer
        ;;
        ALU0  subil %sink,%r48,0x12eb5b6d  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; word 3 against the fourth magic
        imm32 0x12eb5b6d
        ;;

; ---- the fourth compare's answer as a register value ----
        ALU1  sel.c2 %r42,%r44,%zero                 ; 1 on a match, which is what the branch below tests
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r40,%r41,-16                     ; and sixteen below it, magic word 0
        ALU0  sub %sink,%r42,%zero
        ;;
        ALU0  or %r46,%zero,%zero
        BRU   br.ne 0x3ff21e0 {t=5}                  ; all four words matching leaves here, which no mismatch reaches
        ;;
