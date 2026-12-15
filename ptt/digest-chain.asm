; Hands each block of both digests to one SHA-1 block function with its word count in a register
;
; CMS 4.5.2, 0x0ff3c0-0x0ff480.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff3c0-0x0ff480 --dialect listing --out ptt/digest-chain.asm
;     python3 tools/cms-asm build ptt/digest-chain.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One block function at 0x0fe5f0 takes every block of both digests, with the digest state in
; `%r40`, the source address in `%r41` and the word count in `%r42`. The 44-byte block at
; 0x001d9628 is a platform-identity record, whose device-register fields the update path's
; status oracle returns to a ring-0 caller. The 20-byte block at `%r13` is the previous call's
; own second digest, so the value one call produces is the value the next call hashes.

.dialect listing
.org 0x0ff3c0

; ---- the first digest: initialize, then two blocks ----
        LSU   st [%r1],%r0 ; sel=28  {t=4}           ; sel= names the address space this access touches
        ALU1  or %r17,%r13,%zero                     ; %r13 kept for the loop at 0x0ff480
        ALU0  or %r16,%r11,%zero                     ; and %r11, which that loop walks in eights
        BRU   call 0x0fe5c8 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%sp,%zero                      ; the first digest's state, on the stack
        ALU0  or %r41,%r12,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r12,%zero,2                       ; a trip count for the loop at 0x0ff480
        ALU0  ori %r42,%zero,16                      ; 16 words, which is 64 bytes
        BRU   call 0x0fe5f0 {t=4}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%sp,%zero
        ALU0  addil %r41,%zero,0x001d96d0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the staging buffer
        imm32 0x001d96d0
        cmit2
        ;;
        ALU0  or %r42,%r14,%zero                     ; a count from a register rather than an immediate
        BRU   call 0x0fe5f0 {t=4}
        cmit
        ;;

; ---- the first digest closed ----
        ALU0  addil %r41,%zero,0x001dd708  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the same address closes the second digest
        imm32 0x001dd708
        cmit
        ;;
        LSU   ld %r42,[%r15] ; sel=20  {t=4}         ; a count from the cell both closing calls read
        ALU1  or %r40,%sp,%zero
        ALU0  nop  {op=0x148}
        BRU   call 0x0b2550 {t=4}                    ; the call that closes a digest
        cmit
        cmit2
        ;;

; ---- the second digest: initialize, then three blocks ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r11,%zero                     ; the second digest's state is %r11, not %sp
        ALU0  nop  {op=0x148}
        BRU   call 0x0fe5c8 {t=4}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r11,%zero
        ALU0  addil %r41,%zero,0x001d9628  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the source of the 11-word block
        imm32 0x001d9628
        cmit2
        ;;
        ALU0  ori %r42,%zero,11                      ; 11 words, which is 44 bytes
        BRU   call 0x0fe5f0 {t=4}
        cmit
        ;;
        ALU1  or %r41,%r13,%zero
        ALU0  or %r40,%r11,%zero
        cmit
        ;;
        ALU0  ori %r42,%zero,5                       ; 5 words, which is 20 bytes
        BRU   call 0x0fe5f0 {t=4}
        cmit
        ;;
        ALU1  or %r41,%sp,%zero                      ; the first digest's 20 bytes, read back as this block
        ALU0  or %r40,%r11,%zero
        cmit
        ;;
        ALU0  ori %r42,%zero,5
        BRU   call 0x0fe5f0 {t=4}
        cmit
        ;;

; ---- the second digest closed ----
        ALU0  addil %r41,%zero,0x001dd708  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001dd708
        cmit
        ;;
        LSU   ld %r42,[%r15] ; sel=20  {t=4}
        ALU1  or %r40,%r11,%zero
        ALU0  nop  {op=0x148}
        BRU   call 0x0b2550 {t=4}
        cmit
        cmit2
        ;;
