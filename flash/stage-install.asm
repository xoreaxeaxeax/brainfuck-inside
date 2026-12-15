; Streams a flash region into the module loader's register pair eight bytes at a time, summing as it goes
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff0680-0x3ff0720.
;     # the assembler reads an address range only for a CMS image, so cut the window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x70680)) count=$((0xa0))
;     python3 tools/cms-asm emit w.bin --base 0x3ff0680 --dialect listing --out flash/stage-install.asm
;     python3 tools/cms-asm build flash/stage-install.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The source pointer and the range's end arrive in %r41 and %r42, and the first pass reads both
; before anything here writes them. `../hardware/README.md` records bank-1 `sr60` and `sr61` as
; the pair the module loader streams eight-byte records into and `sr51` as its index, with no
; bank-1 write shown to take effect. The window holds no store, so those three registers are the
; only way a word leaves it. The sum compared against the word at the range's end is the shape
; the chapter's six flash self-checks take.

.dialect listing
.org 0x3ff0680

; ---- what the loop starts from ----
        ALU0  oril %r49,%zero,0x00011000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the index every module load starts at
        imm32 0x00011000
        ;;                                           ; end of the group
        ALU1  addi %r43,%r41,4                       ; the address of the second word a pass reads
        ALU0  or %r45,%zero,%zero                    ; the running sum, at zero
        ;;
L_3ff0690:

; ---- two words a pass, into the special registers ----
        LSU   ld_2 %r41,[%r41] ; sel=1               ; four bytes of flash
        ALU1  or %r48,%r43,%zero                     ; the address kept while %r41 holds the word
        ;;
        ALU1  wrsr1 sr60,%r41  {op=0x0e8}  {w=3}  {t=2}  ; the first half of an eight-byte record
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld_2 %r43,[%r43] ; sel=1               ; sel= names the address space this access touches
        ALU1  addi %r41,%r48,4                       ; eight bytes on, for the next pass
        ALU0  add %r44,%r45,%r41                     ; the word, not the address the slot above computes
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr1 sr61,%r43  {op=0x0e8}  {w=3}  {t=2}  ; and the second half
        ALU0  add %r45,%r44,%r43                     ; and the second word
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr1 sr51,%r49  {op=0x0e8}  {w=3}  {t=2}  ; the index for the record just written
        ALU0  sub %sink,%r41,%r42                    ; the next address against the end
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r43,%r41,4
        ALU0  addi %r49,%r49,1                       ; one per eight-byte record, not one per byte
        BRU   br.b L_3ff0690 {t=5}                   ; still below the end: another record
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the sum against the word at the end ----
        LSU   ld_2 %r42,[%r41] ; sel=1               ; the word at the address the loop stopped on
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r45,%r42                    ; the sum against it
        ALU0  addil %r41,%r40,0x00000565  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000565
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq  ; the sum matched
        cmit
        ;;
