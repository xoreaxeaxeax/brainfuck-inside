; Selects the handler table row the next opcode byte indexes
;
; CMS 4.5.2, 0x112c40-0x112cb0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x112c40-0x112cb0 --dialect listing --out decoder/row-select.asm
;     python3 tools/cms-asm build decoder/row-select.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The register the select writes is the one the dispatch loop adds four times the opcode byte
; to, and the prefix handlers move that same base again before any byte is looked up. A row is
; 256 four-byte entries, so the `0xc00` counts off three of them. The add of %r11 and %r8 is
; the linear address of the next x86 instruction, and %r34 is the register the loop fetches
; its opcode byte through, so this code hands the loop both the address to read and the row
; to index. The second chain of selects writes %r23, whose two further candidates are itself
; with 0x400 and with 0xc00 set, and what reads it is outside this window.

.dialect listing
.org 0x112c40
L_112c40:

; ---- the two candidate row bases ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  addil %r30,%zero,0x0018c8f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the handler table's base
        imm32 0x0018c8f4
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r42,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; sr33 carries the thread's context word
        ALU0  addil %r41,%r30,0x00000c00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and the row three rows above it
        imm32 0x00000c00
        ;;

; ---- the bit that chooses between them ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r46,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andil_2.c %sink,%r42,0x00100000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20; %sink discards the result and keeps the condition
        imm32 0x00100000
        ;;

; ---- the choice ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r30,%r30,%r41                  ; the base when bit 20 is clear, the higher row when it is set
        ALU0  oril %r40,%r23,0x00000400  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; one of the two candidates the second chain selects from
        imm32 0x00000400
        ;;

; ---- the fetch address, and a second chain on another bit ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  add %r34,%r11,%r8                      ; the CS base plus the guest instruction pointer
        ALU0  andil_2.c %sink,%r46,0x00000100  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 8 of sr0, read by the select below
        imm32 0x00000100
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r38,%r23,%r40
        ALU0  oril %r39,%r23,0x00000c00  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and the other
        imm32 0x00000c00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r23,%r38,%r39
        ALU0  or %r31,%zero,%zero
        BRU   br 0x114720 {t=4}                      ; into the dispatch loop, at its second entry
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
