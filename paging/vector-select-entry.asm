; Rewrites two state cells, stores the remap flag, and branches to the paging-off block on a clear CR0.PG
;
; CMS 4.5.2, 0x126d60-0x126dc8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x126d60-0x126dc8 --dialect listing --out paging/vector-select-entry.asm
;     python3 tools/cms-asm build paging/vector-select-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x126d60 is the routine's only entry, and each of the eight sites that reach it masks a copy of
; CR0 with 0x80000000 into `%r41` first. The branch at the end takes its condition from the
; `sub %sink,%r41,%zero` three groups above, which reads `%r41` as it arrived because the `or`
; beside it takes effect only after that group, so a clear CR0.PG goes to 0x126eb0, the second of
; the two blocks `vector-select-a.asm` prints. Cell 149 of the space the refill handlers read at
; selector 5 is rewritten from its own prior value and 0x00100000, cell 152 takes that same value
; with its low twelve bits cleared, and the remap flag arrives in `%r44` and is stored at
; 0x0021f574. The value `%r42` arrives with, which the chapter names as CR3, is kept in `%r39` and
; reaches only the `and` the final branch sits beside.

.dialect listing

.org 0x126d60
L_126d60:

; ---- the cell's new value, from its prior value and bit 20 ----
        LSU   ldi %r60,[sel5:149]                    ; the cell's own prior value
        ALU1  sub %sink,%r40,%zero                   ; the condition the select below reads
        ALU0  oril %r58,%zero,0x00100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20
        imm32 0x00100000
        ;;                                           ; end of the group
        ALU1  sel.c2 %r42,%zero,%r58                 ; bit 20, or nothing
        ALU0  or %r39,%r42,%zero                     ; CR3, read before that select takes effect
        ;;
        ALU1  rdsr3 %r40,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  100010000 %r45,%r60,%r58  {op=0x110}   ; the prior value against bit 20
        ;;
        ALU1  or %r41,%r45,%r42                      ; the cell's new value
        ALU0  sub %sink,%r41,%zero                   ; CR0.PG as it arrived, which the last branch reads
        ;;

; ---- bit 12 of sr55, and the two cells ----
        ALU0  andil %r38,%r40,0x00001000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 12 of sr55
        imm32 0x00001000
        ;;
        LSU   sti [sel13:149],%r41                   ; selector 13 is 5's store side
        ALU1  000100000 %r31,%r38,%zero  {op=0x020}  ; traps where bit 12 is set
        ALU0  andil %r40,%r41,0xfffff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the new value, low twelve bits cleared
        imm32 0xfffff000
        ;;
        ALU0  addil %r59,%zero,0x0021f574  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; where the remap flag goes
        imm32 0x0021f574
        ;;
        LSU   sti [sel13:152],%r40
        ALU1  nop  {op=0x148}
        ;;

; ---- the remap flag ----
        LSU   st [%r59],%r44 ; sel=12                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- and the branch on CR0.PG ----
        ALU0  and %r38,%r39,%r40                     ; not the condition the branch beside it reads
        BRU   br.eq 0x126eb0 {t=5}                   ; CR0.PG clear: the paging-off block
        ;;
