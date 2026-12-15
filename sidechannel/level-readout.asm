; Hands back the stored performance level and the stored maximum as the two registers a read returns
;
; CMS 4.5.2, 0x0aab00-0x0aab40.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0aab00-0x0aab40 --dialect listing --out sidechannel/level-readout.asm
;     python3 tools/cms-asm build sidechannel/level-readout.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r0` and `%r2` are the registers a guest reads as EAX and EDX. The register's documented fields
; put the selected level in bits 0 through 31 and the maximum in 32 through 63, so the cell four
; bytes above the base is the level and the cell eight bytes above it is the maximum. The base is
; a constant in this window, while the store path reaches its two cells through a loaded pointer,
; and neither window shows that the two bases are the same. Bit 0 of a byte read through the OEM
; table's pointer is taken and then read by an encoding this project has not named, and the branch
; out is unconditional either way.

.dialect listing
.org 0x0aab00
L_0aab00:

; ---- the base, and a field of the OEM table ----
        LSU   ldi %r58,[sel20:157]                   ; the OEM table's pointer
        ALU1  nop  {op=0x148}
        ALU0  addil %r43,%zero,0x00236c10  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the base the two cells sit above
        imm32 0x00236c10
        ;;                                           ; end of the group
        ALU0  addil %r44,%r58,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a field of that table
        imm32 0x00000578
        ;;
        ALU1  addi %r59,%r43,8                       ; the maximum's cell
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r27,[%r44] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  addi %r25,%r43,4                       ; and the level's
        ;;

; ---- the two cells, into the registers a read returns ----
        LSU   ld %r2,[%r59] ; sel=4                  ; the maximum, into EDX
        ALU1  and_f1 %r26,%r27,{lo8=0x01}            ; bit 0 of that byte
        ;;
        LSU   ld %r0,[%r25] ; sel=4                  ; the level, into EAX
        ALU1  000101000.b %r13,%r26,%zero  {op=0x028}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        BRU   br 0x0aa178 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
