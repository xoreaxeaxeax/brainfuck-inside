; Rebuilds one cell of on-die local data with its bit 1 taken from the trap flag of the flags word read on entry
;
; CMS 4.5.2, 0x09f540-0x09f570, 0x09f628-0x09f650, 0x09f6f0-0x09f700.
;     # one command a piece, in this order
;     python3 tools/cms-asm emit cms-4.5.2.image 0x9f540-0x9f570 --dialect listing --out decoder/pending-bit-rebuild-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x9f628-0x9f650 --dialect listing --out decoder/pending-bit-rebuild-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x9f6f0-0x9f700 --dialect listing --out decoder/pending-bit-rebuild-3.asm
;     python3 tools/cms-asm build decoder/pending-bit-rebuild.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The routine `pending-handoff.asm` calls reads index 49 at selector 21 on entry and writes it back
; at selector 29 at the return, so the word that routine's gate tests is one this one has just put
; there. `sr0` is read in the same group as the cell, and the select takes bit 8 of that read,
; x86's trap-flag position in this copy, between the word with bit 1 set and the word without it.
; One of the omitted routes zeroes the register the select writes, so the word stored is not always
; the cell that was loaded.

.dialect listing
.org 0x09f540

; ---- the cell and the flags word, read in one group ----
L_09f540:
        LSU   ldi %r39,[sel21:46]
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  sub %sink,%r39,%zero
        ALU0  or %r45,%r40,%zero
        ;;
        LSU   ldi %r40,[sel21:49]                    ; selector 21 reads on-die local data, at fixed index 49
        ALU1  rdsr %r59,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the flags word, read in the same group as that cell
        ALU0  sub %sink,%r45,%zero
        BRU   br.eq 0x09f5f0 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   sti [sel29:46],%zero
        ALU1  andi %r36,%r40,-2                      ; the cell with bit 0 out of it
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x09f600 {t=5}
        cmit
        ;;

; ---- 0x09f570-0x09f628 omitted: two tests of the flags word, and the route that reaches the select below ----

; ---- bit 1 from the trap flag ----
.org 0x09f628
L_09f628:
        ALU0  andil %r38,%r23,0xfffffbff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffffbff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r41,%r36,2                        ; the same word with bit 1 set
        ALU0  andil_2.c %sink,%r59,0x00000100  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 8 of the flags word above, x86's trap-flag position
        imm32 0x00000100
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r36,%r36,%r41                  ; one of those two words, on the test beside it
        ALU0  andil %r37,%r38,0xfffff3ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff3ff
        ;;

; ---- 0x09f650-0x09f6f0 omitted: a second select, the walk over the guest's debug registers, and the tail below it ----

; ---- the cell back, and the return ----
.org 0x09f6f0
L_09f6f0:
        LSU   sti [sel29:49],%r36                    ; selector 29 is the store side of selector 21
        ALU1  andi %r40,%r40,1                       ; bit 0 is what the caller tests
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
