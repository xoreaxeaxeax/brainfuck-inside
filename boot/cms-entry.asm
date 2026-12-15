; Zeroes two cells, sets two pointers and the stack pointer, and makes CMS's first call
;
; CMS 4.5.2, 0x125330-0x125398.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x125330-0x125398 --dialect listing --out boot/cms-entry.asm
;     python3 tools/cms-asm build boot/cms-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The address the loader's last hand-off reaches, and the only reference to it in the image is
; from `0x0a5a00`. The call that follows is the first one CMS makes. Nothing here reads a word
; that a boot payload wrote, so a payload that wants to run before this must take the branch
; that arrives rather than anything this code tests. Nothing in the window writes `%r34` either,
; so the address the last word returns to is set outside it.

.dialect listing
.org 0x125330
L_125330:

; ---- the entry, and the first call out of it ----
        ALU1  011101011 %r0,%r49,0  {op=0x0eb}  {t=2}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  xor %zero,%zero,%zero                  ; %zero against itself
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  oril %r48,%zero,0x001863a0  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; two pointers
        imm32 0x001863a0
        cmit
        ;;
        LSU   sti [sel29:22],%zero  {t=4}            ; a cell zeroed; selector 29 stores to on-die local data
        ALU1  nop  {op=0x148}
        ALU0  oril %r49,%zero,0x00188340  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00188340
        cmit2
        ;;
        LSU   sti [sel29:23],%zero  {t=4}            ; and the one beside it
        ALU1  nop  {op=0x148}
        ALU0  oril %sp,%zero,0x001e0ae0  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and the stack pointer
        imm32 0x001e0ae0
        cmit2
        ;;
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   call 0x125c00 {t=4}
        cmit
        cmit2
        ;;

; ---- the exit: a branch, then a return through a register ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  110011000 %r0,%r0,%r0  {op=0x198}  {t=3}
        ALU0  oril %r43,%zero,0x0026e29c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; read nowhere in this window
        imm32 0x0026e29c
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  100010011 %r0,%r0,0  {op=0x113}  {t=1}
        ALU0  nop  {op=0x148}
        BRU   br 0x11f1e0 {t=4}
        cmit
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x80800045}           ; ret %r34,b0  ; this word has no spelling in the listing dialect, so it carries its raw value
        ;;
