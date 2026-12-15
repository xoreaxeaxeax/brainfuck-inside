; Reads the guest's payload words at selector 48 and stages each one in CMS memory before compressing
;
; CMS 4.4.0#3, 0x0ab3a0-0x0ab3c0, 0x0ab450-0x0ab4c0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab3a0-0x0ab3c0 --dialect listing --out vulnerabilities/hash-read-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab450-0x0ab4c0 --dialect listing --out vulnerabilities/hash-read-2.asm
;     python3 tools/cms-asm build vulnerabilities/hash-read.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The stack cursor is set back to `%sp` after each block, so no more than the sixteen words being
; compressed are staged in CMS memory at a time, and the payload exists whole only at selector 48,
; guest memory through the x86 TLB. The copy loops sit inside `sha1_hash_buffer` at 0x0ab360,
; which runs before the DSA check, and the routine that programs flash reads the payload from that
; selector again afterward, which is the second end of the gap. Whether the range it reads is the
; range hashed here is not settled in this window.

.dialect listing
.org 0x0ab3a0

; ---- the arguments: the buffer, the state, the count ----
        LSU   st [%r3],%r13 ; sel=28                 ; sel= names the address space this access touches
        ALU1  shri %r13,%r42,4                       ; the word count in sixteens, the number of blocks
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   st [%r2],%r12 ; sel=28
        ALU1  or %r12,%zero,%zero
        cmit
        ;;
        LSU   st [%r0],%r11 ; sel=28  {t=4}
        ALU1  or %r14,%r40,%zero                     ; and the digest state, the first
        ALU0  or %r11,%r41,%zero                     ; the caller's buffer address, the second argument
        BRU   call 0x0af020 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0ab3c0-0x0ab450 omitted: the branch that chooses between the two loops ----
.org 0x0ab450
L_0ab450:

; ---- the first copy loop, and the call below it ----
        LSU   ld_2 %r0,[%r11] ; sel=48  {t=4}        ; a word of the caller's buffer; selector 48 is guest memory through the x86 TLB
        ALU1  addi %r11,%r11,4                       ; one word on
        ALU0  addi %r58,%r58,1                       ; and one of sixteen counted
        imm32 0x14b00000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r14,%zero                     ; the digest state, into the register the call below reads it from
        ALU0  subi_2.c %sink,%r58,15                 ; the count against 15
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r59],%r0 ; sel=28  {t=4}          ; the same word, into CMS's own stack
        ALU1  or %r41,%sp,%zero                      ; which takes the stack address, not the guest's
        ALU0  addi %r59,%r59,4
        BRU   br.be L_0ab450 {t=7}                   ; under sixteen: another word of this block
        cmit
        cmit2
        ;;
        ALU0  addi %r12,%r12,1
        BRU   call 0x0aedb0 {t=4}                    ; sixteen: the block function, over CMS's copy
        cmit
        ;;
        ALU1  or %r58,%zero,%zero
        ALU0  sub_2.c %sink,%r12,%r13                ; blocks done against blocks wanted
        cmit
        ;;
        ALU0  or %r59,%sp,%zero
        BRU   br.b L_0ab450 {t=7}                    ; and another block if any is left
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0ab3d8 {t=4}
        cmit
        ;;
L_0ab4a0:

; ---- the second loop, for the tail ----
        LSU   ld_2 %r0,[%r11] ; sel=48
        ALU1  addi %r12,%r12,1
        cmit
        ;;
        ALU1  sub_2.c %sink,%r12,%r58                ; the tail's count
        ALU0  addi %r11,%r11,4
        cmit
        ;;
        LSU   st [%r59],%r0 ; sel=28  {t=4}
        ALU1  addi %r59,%r59,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.b L_0ab4a0 {t=7}                    ; the tail loop's back edge
        cmit
        cmit2
        ;;
