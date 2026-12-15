; Masks the word at the address it is handed down to 24 bits and compares it against a second magic
;
; CMS 4.5.2, 0x0f6a20-0x0f6a70.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f6a20-0x0f6a70 --dialect listing --out ptt/masked-magic.asm
;     python3 tools/cms-asm build ptt/masked-magic.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The magic is a field inside a word and not the whole of it: the mask drops the word's top byte
; before the compare, so that byte takes no part in the test. The word is the one at the address
; handed in with no offset added, where the routine at 0x0f6958 adds 4 before loading the word it
; tests. The destination of the last operation is not resolved by the disassembler, so where a
; difference goes is not read here. Which objects reach this routine is not shown either: the only
; call to it the disassembler resolves is at 0x0f67d0, outside the window, and the matching path
; runs past the end.

.dialect listing
.org 0x0f6a20
L_0f6a20:

; ---- the address in, and the word at its start ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r0,%r40,%zero                      ; the address handed in, kept for the add below
        ALU0  or %r1,%r40,%zero
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld %r2,[%r40] ; sel=20  {t=4}          ; the word that address starts with; sel= names the address space this access touches
        ALU1  rdsr %r5,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  or %r40,%zero,%zero                    ; the register it arrived in, cleared in the same group as that load
        imm32 0x00000000
        cmit2
        ;;

; ---- the mask, then the magic ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr58,%r5  {w=3}  {t=2}
        ALU0  andil %r3,%r2,0x00ffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the low 24 bits of that word
        imm32 0x00ffffff
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r4,%r41,%zero
        ALU0  subil_2.c %sink,%r3,0x00aceace  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; the magic
        imm32 0x00aceace
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r41,%r0,12                       ; twelve into the object
        ALU0  ori %r59,%zero,4
        BRU   op         {word=0xea80004c}           ; br.7.ne %r38  ; this word has no spelling in the listing dialect, so it carries its raw value
        cmit
        cmit2
        ;;
