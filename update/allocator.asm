; Hands out a block of the arena and advances the cursor past it
;
; CMS 4.5.2, 0x0ae628-0x0ae6d0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ae628-0x0ae6d0 --dialect listing --out update/allocator.asm
;     python3 tools/cms-asm build update/allocator.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The cursor and the limit are loaded from the two words the setup routine wrote. The request
; is added to the cursor and the sum compared against the limit, and on failure zero is
; returned. On success the cursor is advanced by four times the request plus sixteen, which is
; not the quantity the comparison tested, and the block's address is returned.

.dialect listing
.org 0x0ae628
L_0ae628:

; ---- save the caller's registers ----
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r39,%sp,8
        ALU0  addi %r41,%sp,4
        cmit
        ;;
        LSU   st [%sp],%r14 ; sel=28                 ; sel= names the address space this access touches
        ALU1  addi %r38,%sp,12
        cmit
        ;;

; ---- the cursor and the limit ----
        LSU   st [%r41],%r13 ; sel=28  {t=4}
        ALU1  rdsr %r14,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addil %r13,%zero,0x001cc9ec  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cursor's word
        imm32 0x001cc9ec
        cmit2
        ;;
        LSU   st [%r39],%r12 ; sel=28
        ALU1  addi %r37,%r13,4                       ; the limit's word
        cmit
        ;;

; ---- the request, two ways ----
        LSU   ld %r36,[%r13] ; sel=20                ; the cursor
        ALU1  scaled_indexi %r12,%r40,16             ; four times the request, plus sixteen
        cmit
        ;;
        LSU   ld %r35,[%r37] ; sel=20                ; the limit
        ALU1  add %r34,%r40,%r36                     ; the request added to the cursor, unscaled
        cmit
        ;;
        LSU   st [%r38],%r11 ; sel=28
        ALU1  sub_2.c %sink,%r34,%r35                ; and that sum against the limit
        cmit
        ;;
        ALU0  or %r11,%r40,%zero
        BRU   br.be L_0ae680 {t=7}
        cmit
        ;;
        ALU0  or %r40,%zero,%zero                    ; over the limit -> return zero
        BRU   call 0x0ae600 {t=4}
        cmit
        ;;
L_0ae680:

; ---- the block, and the cursor past it ----
        ALU1  wrsr sr58,%r14  {op=0x068}  {w=3}  {imm=0x3b}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r3,[%r13] ; sel=20
        ALU1  addi %r1,%sp,8
        cmit
        ;;
        LSU   ld %r14,[%sp] ; sel=20
        ALU1  add %r6,%r12,%r3                       ; the cursor plus the scaled request
        cmit
        ;;
        LSU   ld %r12,[%r1] ; sel=20
        ALU1  addi %r2,%sp,4
        cmit
        ;;
        LSU   st [%r13],%r6 ; sel=28                 ; the advanced cursor
        ALU1  addi %r4,%r3,16
        cmit
        ;;
        LSU   ld %r13,[%r2] ; sel=20
        ALU1  addi %r5,%r3,12
        cmit
        ;;
        LSU   st [%r3],%r11 ; sel=28
        ALU1  addi %r0,%sp,12
        cmit
        ;;
        LSU   st [%r5],%r4 ; sel=28
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r11,[%r0] ; sel=20  {t=4}
        ALU1  addi %sp,%sp,16
        ALU0  or %r40,%r3,%zero                      ; return the block's address
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
