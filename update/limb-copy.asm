; Copies the declared number of guest words into the block the allocator returned
;
; CMS 4.5.2, 0x0ae990-0x0aea70.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ae990-0x0aea70 --dialect listing --out update/limb-copy.asm
;     python3 tools/cms-asm build update/limb-copy.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The two limb counts arrive in `%r18` and `%r19` and the two guest addresses in `%r14` and
; `%r16`, all four from outside this window; nothing here writes a count, and a guest address
; moves only where its copy steps it four bytes. The block the first copy fills arrives in `%r40`
; from an allocator call above this window, and the call below hands the second count to that same
; allocator and returns the block the second copy fills. The word each block keeps at +12 is the
; body address `allocator.asm` wrote there, sixteen bytes into the block, so a copy writes past the
; object header rather than over it. Nothing here reads the arena's cursor or its limit, and each
; loop's bound is the count stored at its block's +4, so one number sizes an allocation and sizes
; the write into it.

.dialect listing
.org 0x0ae990

; ---- the first block: the count at +4, the body address from +12 ----
        ALU1  or %r17,%r40,%zero                     ; the block an earlier allocator call returned
        ALU0  or %r13,%zero,%zero                    ; the pass counter, at zero
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r12,%r17,12
        ALU0  addi %r11,%r17,4
        cmit
        ;;
        ALU0  or %r40,%r19,%zero                     ; the second count, into the allocator's argument
        BRU   call 0x0ae628 {t=4}
        cmit
        ;;
        ALU1  ori %r1,%zero,1
        ALU0  addi %r2,%r17,8
        cmit
        ;;
        LSU   st [%r11],%r18 ; sel=28                ; the first count, into the block at +4; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r2],%r1 ; sel=28
        ALU1  sub_2.c %sink,%r13,%r18                ; the counter against that count
        cmit
        ;;
        LSU   ld %r12,[%r12] ; sel=20  {t=4}         ; the body address, out of +12
        ALU1  addi %r0,%r17,4
        ALU0  or %r15,%r40,%zero                     ; the block the call returned
        BRU   br.nb L_0ae9f0 {t=7}
        cmit
        cmit2
        ;;
L_0ae9d0:

; ---- the copy: one guest word a pass, four bytes a step ----
        LSU   ld_2 %r1,[%r14] ; sel=48               ; selector 48 is guest memory through the x86 TLB
        ALU1  addi %r13,%r13,1
        cmit
        ;;
        ALU1  sub_2.c %sink,%r13,%r18
        ALU0  addi %r14,%r14,4
        cmit
        ;;
        LSU   st [%r12],%r1 ; sel=28  {t=4}          ; and into the body, four bytes further on each pass
        ALU1  addi %r0,%r17,4
        ALU0  addi %r12,%r12,4
        BRU   br.b L_0ae9d0 {t=7}
        cmit
        cmit2
        ;;
L_0ae9f0:

; ---- the second block, the same shape ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r11,%r15,4
        ALU0  or %r40,%r17,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   ld %r41,[%r0] ; sel=20  {t=4}
        ALU1  or %r13,%zero,%zero
        ALU0  addi %r12,%r15,12
        BRU   call 0x0b2ce0 {t=4}                    ; the first block and the count read back from its +4, into this call's arguments
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r1,%zero,1
        ALU0  addi %r2,%r15,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r11],%r19 ; sel=28                ; the second count, into the second block at +4
        ALU1  sub_2.c %sink,%r13,%r19
        cmit
        ;;
        LSU   st [%r2],%r1 ; sel=28
        ALU1  addi %r0,%r15,4
        cmit
        ;;
        LSU   ld %r12,[%r12] ; sel=20  {t=4}         ; and its body address
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.nb 0x0aea70 {t=7}
        cmit
        cmit2
        ;;
L_0aea40:

; ---- and its copy ----
        LSU   ld_2 %r1,[%r16] ; sel=48  {t=4}
        ALU1  addi %r16,%r16,4
        ALU0  addi %r13,%r13,1
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r0,%r15,4
        ALU0  sub_2.c %sink,%r13,%r19
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r12],%r1 ; sel=28  {t=4}
        ALU1  addi %r12,%r12,4
        ALU0  nop  {op=0x148}
        BRU   br.b L_0aea40 {t=7}
        cmit
        cmit2
        ;;
