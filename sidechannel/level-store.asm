; Masks the requested performance level to 31 bits and stores a register through a loaded pointer
;
; CMS 4.5.2, 0x0a9c60-0x0a9ce0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a9c60-0x0a9ce0 --dialect listing --out sidechannel/level-store.asm
;     python3 tools/cms-asm build sidechannel/level-store.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The level in `%r0` is the guest's EAX at `WRMSR 0x8086_8018` and `%r2` is its EDX, and nothing
; in this window writes either register. The pointer both stores add to is loaded through `%r34`,
; and the only operation here that writes that register is the mask, which reuses it after the
; load, so which cells the two stores reach is not decidable from this window. Bit 0 of the
; loaded word is what the branch out reads, so the store of the selected value is conditional
; and the store of `%r0` is not. Selector 12 stores to and selector 4 loads from the same space,
; CMS's private memory, and neither carries the gated-store-buffer bit, so a trap does not
; discard the stored word. Whether the value in `%r0` was masked before this block is not
; visible here.

.dialect listing
.org 0x0a9c60
L_0a9c60:

; ---- the pointer, and the bit that gates the second store ----
        LSU   ld %r35,[%r34] ; sel=4                 ; the pointer both stores add to; sel= names the address space this access touches
        ALU1  or %r43,%r35,%zero
        ;;                                           ; end of the group
        ALU1  addi %r26,%r43,8
        ALU0  andi_2.c %sink,%r35,1                  ; bit 0 of that same word
        ;;

; ---- the level against 7, and the store it feeds ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  subi %sink,%r2,7                       ; the guest's EDX against 7
        ALU0  addi %r25,%r43,4
        BRU   br.eq L_0a9ca8 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU1  sel.c3 %r27,%r2,7  {op=0x1bb}          ; one of EDX and 7, chosen by that comparison
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r26],%r27 ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
L_0a9ca8:

; ---- the mask, and what reads its result ----
        ALU0  andil %r34,%r0,0x7fffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the level masked to 31 bits, into %r34
        imm32 0x7fffffff
        ;;
        LSU   ld %r27,[%r26] ; sel=4                 ; the pointer plus eight, read back
        ALU1  nop  {op=0x148}
        ALU0  oril %r26,%zero,0x80000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80000000
        ;;

; ---- the store, and the branch out ----
        LSU   st [%r25],%r0 ; sel=12                 ; %r0 stored, not %r34
        ALU1  000101000 %r13,%r0,%r26  {op=0x028}    ; nine opcode bits where a name would be: this encoding has none
        ALU0  000110000 %r13,%r27,%r34  {op=0x030}   ; the one operation that reads the masked value
        imm32 0x00000000
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a8ab0 {t=4}
        ;;
