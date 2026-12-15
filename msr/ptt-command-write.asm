; Splits the guest's EDX into a command and a payload and hands both to the port's routine with EAX
;
; CMS 4.4.0#3, 0x0a6bf0-0x0a6c68.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6bf0-0x0a6c68 --dialect listing --out msr/ptt-command-write.asm
;     python3 tools/cms-asm build msr/ptt-command-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r2` and `%r0` are the registers the guest reads as EDX and EAX. EDX's top four bits and its low
; twenty-eight are separated before any call and reach 0x0fd710 in `%r40` and `%r42`, with EAX in
; `%r41` between them; the command keeps its place in the word rather than being shifted down.
; `shared-write.asm` names 0x0b5ef0 and 0x0b5df0 as calls standing around the signature check on
; the write side of the update block, and this routine calls the same two, one before the port's
; routine and one after it. `sr58` goes to `%r26` on entry and back before the return, so three
; calls do not cost the caller its link register.

.dialect listing
.org 0x0a6bf0

; ---- the two halves of EDX ----
L_0a6bf0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %sp,%sp,-16
        ALU0  addi %r37,%sp,-8
        imm32 0x14b00000
        ;;                                           ; end of the group
        ALU0  andil %r36,%r2,0x0fffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; EDX bits 0 to 27, the payload
        imm32 0x0fffffff
        ;;
        LSU   st [%r37],%r26 ; sel=12                ; sel= names the address space this access touches
        ALU1  rdsr %r26,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register, saved over three calls
        ;;
        LSU   st [%sp],%r25 ; sel=12
        ALU1  or %r25,%r24,%zero
        ;;
        ALU0  andil %r34,%r2,0xf0000000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; EDX bits 28 to 31, the command, left where they sit
        imm32 0xf0000000
        ;;

; ---- the three calls ----
        ALU0  or %r35,%r0,%zero                      ; the guest's EAX
        BRU   call 0x0b5ef0 {t=4}                    ; the first of the pair shared-write.asm names
        ;;
        ALU1  or %r41,%r35,%zero
        ALU0  or %r40,%r34,%zero                     ; the command, as 0x0fd710's first argument
        ;;
        ALU0  or %r42,%r36,%zero                     ; the payload, as its third
        BRU   call 0x0fd710 {t=4}                    ; the port's routine
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0b5df0 {t=4}                    ; the second of the pair
        ;;
        LSU   nop.lsu  {op=0x02c}

; ---- the link register back, and the return ----
        ALU1  wrsr sr58,%r26  {w=3}  {t=2}
        ALU0  addi %r34,%sp,8
        imm32 0x14b00000
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  or %r24,%r25,%zero
        ;;
        LSU   ld %r26,[%r34] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addi %sp,%sp,16
        BRU   op         {word=0x80800077}           ; ret %lr1,b0
        ;;
