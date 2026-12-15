; Calls one region worker from three sites, passing a different verify argument at the third
;
; CMS 4.4.0#3, 0x0adcb8-0x0adce0, 0x0adeb8-0x0adf40.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0adcb8-0x0adce0 --dialect listing --out vulnerabilities/verify-flag-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0adeb8-0x0adf40 --dialect listing --out vulnerabilities/verify-flag-2.asm
;     python3 tools/cms-asm build vulnerabilities/verify-flag.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The three sites sit inside `dsa_verify_region`, which begins at 0x0adb70, outside the ranges
; shown. All three pass `%r15` and `%r16`, and differ in two words: the verify argument, and one
; taken from `%r13` at the first two sites and from `%r14` at the third. What distinguishes those
; two values is not established here. Nothing in this image branches or calls to the third site, so
; it is reached by falling through from the second. Between the two, a halfword read two bytes past
; the address the word at `%r13` plus 12 holds sets a condition on its bit 2, and a select answers
; that condition with one of two constants; that constant is the second argument of a call to
; 0x0ab820, which is not the worker, and which constant goes with which value of the bit is not
; established here.

.dialect listing
.org 0x0adcb8
L_0adcb8:

; ---- the first site ----
        ALU1  or %r41,%r15,%zero
        ALU0  or %r40,%r13,%zero
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r43,%zero,1                       ; verify on
        ALU0  or %r42,%r16,%zero
        BRU   call 0x0acc80 {t=4}                    ; the region worker
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0adf90 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0adce0-0x0adeb8 omitted: other work on the same region ----
.org 0x0adeb8
L_0adeb8:

; ---- the second site ----
        ALU1  or %r41,%r15,%zero
        ALU0  or %r40,%r13,%zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r43,%zero,1                       ; verify on
        ALU0  or %r42,%r16,%zero
        BRU   call 0x0acc80 {t=4}                    ; the region worker
        cmit
        cmit2
        ;;

; ---- a bit of a halfword, and the constant it selects ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r2,%r13,12
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  oril %r12,%zero,0x05445541  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x05445541
        cmit
        ;;
        LSU   ld %r1,[%r2] ; sel=20
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  addi %r0,%r1,2
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  oril %r11,%zero,0xfabbaabe  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfabbaabe
        cmit
        ;;
        LSU   ld.h %r0,[%r0] ; sel=20  {op=0x050}    ; two bytes past the address that word holds
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  andi.c %sink,%r0,4                     ; bit 2 of the halfword
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c2 %r41,%r11,%r12
        ALU0  or %r40,%r13,%zero
        BRU   call 0x0ab820 {t=4}
        cmit
        cmit2
        ;;

; ---- the third site, reached by falling through ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r41,%r15,%zero
        ALU0  or %r40,%r14,%zero
        imm32 0x14b00000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r43,%zero,%zero                    ; verify off
        ALU0  or %r42,%r16,%zero
        BRU   call 0x0acc80 {t=4}                    ; the region worker
        cmit
        cmit2
        ;;
