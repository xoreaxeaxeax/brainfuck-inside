; Reads the four registers of the GDTR's descriptor-cache entry and stores them as one record
;
; CMS 4.5.2, 0x0ea2c0-0x0ea310.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xea2c0-0xea310 --dialect listing --out hardware/gdtr-entry-save.asm
;     python3 tools/cms-asm build hardware/gdtr-entry-save.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The record's address arrives in `%r41`, which the window does not form. Selector 12 reaches CMS's
; own memory, so the record is not the x86 save-state area the segment selectors are stored into.
; Of the four registers the chapter's table names three; bank-1 `sr22` has no row, and its place in
; this record is all the window says about it. No special register is written here, so what any of
; the four held cannot be read from the window.

.dialect listing
.org 0x0ea2c0

; ---- the four reads, with the record's addresses formed beside them ----
        ALU1  addi %r43,%r41,4
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  rdsr1 %r42,sr30  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r39,%r41,8
        cmit
        ;;
        ALU1  rdsr %r37,sr30  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r36,%r41,12
        cmit
        ;;
        LSU   st [%r43],%r42 ; sel=12                ; 4 bytes into the record; sel= names the address space this access touches
        ALU1  rdsr1 %r35,sr22  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   st [%r39],%r37 ; sel=12                ; 8 bytes in
        ALU1  rdsr %r34,sr22  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;

; ---- the stores that follow the last read ----
        LSU   st [%r36],%r35 ; sel=12                ; 12 bytes in
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r41],%r34 ; sel=12                ; the record's own address
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%zero,%zero
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
