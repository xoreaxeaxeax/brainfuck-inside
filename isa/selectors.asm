; Loads and stores one address space per piece, each pair eight apart in its selector
;
; CMS 4.5.2, 0x08e280-0x08e290, 0x099860-0x099870, 0x09a6e0-0x09a6f0, 0x09dc30-0x09dc40, 0x0a5898-0x0a58a8, 0x11d5a0-0x11d5c8.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e280-0x08e290 --dialect listing --out isa/selectors-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x099860-0x099870 --dialect listing --out isa/selectors-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x09a6e0-0x09a6f0 --dialect listing --out isa/selectors-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x09dc30-0x09dc40 --dialect listing --out isa/selectors-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a5898-0x0a58a8 --dialect listing --out isa/selectors-5.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x11d5a0-0x11d5c8 --dialect listing --out isa/selectors-6.asm
;     python3 tools/cms-asm build isa/selectors.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Space 2 is left out: its nearest load and store sit 46 KB apart, and spaces 3 and 7 occur
; nowhere in this build. The two accesses that differ in bit 4 are both loads, so what that bit
; does on a load is open: the measurement behind README.md's gated store buffer used a store.
; Bit 5 is set in the space 0 and space 1 pieces and clear in the other four, which is where the
; selector table confines it.

.dialect listing
.org 0x08e280

; ---- space 0, through the x86 TLB: selectors 56 and 48 ----
        LSU   011000100.h [%r40],%r0 ; sel=56  {op=0x0c4}  ; a store; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        LSU   ld_2.h %r58,[%r40] ; sel=48  {op=0x040}  ; and a load through the same register, eight lower
        ALU1  nop  {op=0x148}
        ;;

; ---- 0x08e290-0x099860 omitted: code unrelated to this field ----
.org 0x099860

; ---- space 5, on-die local data: selectors 5 and 13 ----
        LSU   010110001.h %r0,[%r3] ; sel=5  {op=0x0b1}
        ALU1  nop  {op=0x148}
        ;;
        LSU   010111101.h [%r3],%r0 ; sel=13  {op=0x0bd}  ; the store, eight higher through the same register
        ALU1  nop  {op=0x148}
        ;;

; ---- 0x099870-0x09a6e0 omitted: code unrelated to this field ----
.org 0x09a6e0

; ---- space 4, CMS's own memory: selectors 20 and 28 ----
        LSU   ld %r37,[%r39] ; sel=20
        ALU1  addi %r38,%r34,4
        ;;
        LSU   st [%r34],%r41 ; sel=28                ; eight higher than the load above
        ALU1  sub %sink,%r36,%zero
        ;;

; ---- 0x09a6f0-0x09dc30 omitted: code unrelated to this field ----
.org 0x09dc30

; ---- space 4 again, with bit 4 clear in the second load ----
        LSU   ld %r37,[%r17] ; sel=20
        ALU1  nop  {op=0x148}
        ;;
        LSU   ld %r30,[%r38] ; sel=4                 ; sixteen lower than the load above it
        ALU1  nop  {op=0x148}
        ;;

; ---- 0x09dc40-0x0a5898 omitted: code unrelated to this field ----
.org 0x0a5898

; ---- space 6, device cells: selectors 14 and 6 ----
        LSU   st [%r29],%r30 ; sel=14
        ALU1  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ld_2 %r28,[%r29] ; sel=6               ; eight lower, through the same register
        ALU1  nop  {op=0x148}
        cmit
        ;;

; ---- 0x0a58a8-0x11d5a0 omitted: code unrelated to this field ----
.org 0x11d5a0

; ---- space 1, the interpreter's own fetch: selectors 49 and 57 ----
        LSU   011011000 %r0,[%r48] ; sel=49  {op=0x0d8}  ; nine opcode bits where a name would be: this encoding has none
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x11d208 {t=4}
        cmit
        ;;
L_11d5b0:
        ALU1  addi %r51,%r49,4
        ALU0  nop  {op=0x148}
        ;;
        ALU1  andi %r50,%r51,-4
        ALU0  nop  {op=0x148}
        ;;
        LSU   011010100 [%r49],%r0 ; sel=57  {op=0x0d4}  ; eight higher than the load above
        ALU1  addi %r48,%r49,8
        ;;
