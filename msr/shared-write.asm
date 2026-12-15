; Hands a guest register and two arguments to the signature check and stores the result as one bit of a status word
;
; CMS 4.4.0#3, 0x0a6920-0x0a69f0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6920-0x0a69f0 --dialect listing --out msr/shared-write.asm
;     python3 tools/cms-asm build msr/shared-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Five sites in the write dispatch enter here. The call at 0x0adb70 is the signature check the
; vulnerabilities chapter calls `dsa_verify_region`, the guest register it is handed is the one
; the guest reads as EAX, and that value arrives as its second argument with the register number
; third. What the calls at 0x0b5ef0 and 0x0b5df0 around it do is not established here. One word
; tells a caller both things: the register number above the check's result in bit 0, stored
; through the pointer the caller supplied.

.dialect listing
.org 0x0a6920
L_0a6920:

; ---- the prologue, and the register number ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;                                           ; end of the group
        ALU1  addi %r37,%sp,8
        ALU0  addi %r38,%sp,4
        ;;
        LSU   st [%sp],%r28 ; sel=12                 ; sel= names the address space this access touches
        ALU1  addi %r36,%sp,12
        ;;
        LSU   st [%r38],%r27 ; sel=12
        ALU1  rdsr %r27,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        LSU   st [%r37],%r26 ; sel=12
        ALU1  or %r26,%r24,%zero
        ;;
        LSU   st [%r36],%r25 ; sel=12
        ALU1  or %r25,%r2,%zero                      ; the register number the dispatch left in %r2
        ;;
        ALU1  or %r35,%r41,%zero                     ; and the two values the check takes
        ALU0  or %r28,%r40,%zero                     ; the caller's pointer, kept for the store below
        ;;
        ALU0  or %r34,%r0,%zero
        BRU   call 0x0b5ef0 {t=4}                    ; one call before the check
        ;;

; ---- the call into the signature check ----
        ALU1  or %r41,%r34,%zero
        ALU0  or %r40,%r35,%zero
        ;;
        ALU0  or %r42,%r25,%zero                     ; the register number, forwarded as the check's third argument
        BRU   call 0x0adb70 {t=4}                    ; the signature check itself
        ;;
        ALU0  or %r34,%r40,%zero
        BRU   call 0x0b5df0 {t=4}                    ; and one after it
        ;;

; ---- the status word, and the store through the caller's pointer ----
        LSU   nop.lsu  {op=0x02c}
        ALU1  ori %r40,%zero,1                       ; the 1 the select takes on one answer
        ALU0  sub %sink,%r34,%zero                   ; what the check answered
        imm32 0x14b00000
        ;;
        ALU1  shli %r39,%r25,1                       ; the register number, one bit up
        ALU0  addi %r36,%sp,4
        ;;
        ALU1  sel.c2 %r38,%r40,%zero                 ; so this is 1 or 0
        ALU0  addi %r35,%sp,8
        ;;
        LSU   ld %r27,[%r36] ; sel=4
        ALU1  wrsr sr58,%r27  {w=3}  {t=2}           ; the return address, restored
        ALU0  or %r37,%r38,%r39                      ; the status word: the number above, the answer in bit 0
        imm32 0x14b00000
        ;;
        LSU   ld %r26,[%r35] ; sel=4
        ALU1  or %r24,%r26,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        LSU   st [%r28],%r37 ; sel=12                ; stored through the pointer the caller passed; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  addi %r34,%sp,12
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r28,[%sp] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r25,[%r34] ; sel=4
        ALU1  addi %sp,%sp,16
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
