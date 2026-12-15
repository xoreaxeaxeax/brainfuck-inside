; Tests the guest-written resume address for zero and branches to it without checking anything else
;
; Boot ROM bank 0, copied to 0x050000 from flash +0x2cfc and run there; the window is 0x050000-0x0500a0.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x72cfc)) count=$((0xa0))
;     python3 tools/cms-asm emit w.bin --base 0x050000 --dialect listing --out reset/trampoline.asm
;     python3 tools/cms-asm build reset/trampoline.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The word tested for zero arrives in `%r40` from outside, and nothing above the test writes it;
; the copy below the test loads into the same register. The zero outcome copies out of the
; loader's own 64 KiB window, which sits at x86 0xffff0000 and holds this routine's own bytes at
; offset 0x2cfc. That copy reads at selector 1, which ../isa/README.md's table gives as the ROM
; and flash read space.

.dialect listing
.org 0x050000

; ---- the entry, and the two words below it ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br L_050020 {t=4}                      ; over the two words below
        ;;
        .bytes 00000000 00000000
L_050020:

; ---- the only test on the resume address ----
        ALU1  sub %sink,%r40,%zero                   ; is the address zero
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_050040 {t=5}                   ; zero leaves for the copy below
        cmit
        ;;

; ---- nonzero: the link register and the branch ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr58,%r40  {w=3}  {t=2}           ; the guest-written word into the link register
        ALU0  nop  {op=0x148}
        BRU   br 0x057270 {t=4}                      ; -> the resume target
        cmit
        cmit2
        ;;
L_050040:

; ---- zero: a copy out of the ROM window ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r55,%zero,0xffff2ea0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the source, loader offset 0x2ea0
        imm32 0xffff2ea0
        cmit2
        ;;
        ALU0  addil %r53,%zero,0xffff46cc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and its end, offset 0x46cc
        imm32 0xffff46cc
        cmit
        ;;
        ALU0  addil %r54,%zero,0x000500a4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the destination, just past this routine
        imm32 0x000500a4
        cmit
        ;;
L_050060:
        LSU   ld_2 %r40,[%r55] ; sel=1               ; sel= names the address space this access touches
        ALU1  addi %r55,%r55,4
        cmit
        ;;
        ALU1  sub %sink,%r55,%r53                    ; the source against the end
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r54],%r40 ; sel=28  {t=4}         ; into CMS's own memory
        ALU1  addi %r54,%r54,4
        ALU0  nop  {op=0x148}
        BRU   br.b L_050060 {t=5}                    ; still below the end: another word
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  add %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x148}
        BRU   br 0x0506f0 {t=4}                      ; into the range the loop just copied
        cmit
        cmit2
        ;;
