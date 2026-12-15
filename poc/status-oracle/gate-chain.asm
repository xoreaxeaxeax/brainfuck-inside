; Compares each header pair against a word of the parser's state and returns a status code per mismatch
;
; CMS 4.4.0#3, 0x0ad068-0x0ad1e8.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ad068-0x0ad1e8 --dialect listing --out poc/status-oracle/gate-chain.asm
;     python3 tools/cms-asm build poc/status-oracle/gate-chain.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Statuses 19, 20 and 11 are written before the two calls this window ends with, and 5 only
; when the second of them answers zero, so the first three return without the signature being
; verified. Selector 6 is the device cells and selector 20 is CMS's private memory, so each
; comparison holds one device word against a mask and an expected value the parser has on the
; stack, both of them out of the container's own header; the three device words are also what
; the translation database's integrity value hashes. The compat gate ors the word 0x614 above
; the parser's state with 10 or 26, and a three-bit field of the device word chooses which,
; though which field value takes which constant is not established here.

.dialect listing
.org 0x0ad068

; ---- the exit a comparison above this window takes ----
        ALU0  ori %r40,%zero,19                      ; status 19
        BRU   br 0x0aafa0 {t=4}                      ; the shared exit
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
L_0ad070:

; ---- the compat value, against the state's own word ----
        LSU   ldi %r59,[sel20:162]  {t=4}            ; the parser's state
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r12,%zero,0x0000045c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the word at 0x45c
        imm32 0x0000045c
        cmit2
        ;;
        ALU0  addil %r58,%r59,0x00000614  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000614
        cmit
        ;;
        LSU   ld_2 %r45,[%r12] ; sel=6               ; read it at selector 6
        ALU1  addi %r35,%sp,120
        cmit
        ;;
        LSU   ld %r42,[%r58] ; sel=20                ; sel= names the address space this access touches
        ALU1  shri %r43,%r45,17                      ; shift the field down
        cmit
        ;;
        ALU1  andi %r41,%r43,7                       ; three bits of it
        ALU0  ori %r38,%r42,10
        cmit
        ;;
        ALU1  subi_2.c %sink,%r41,4                  ; against 4
        ALU0  ori %r39,%r42,26
        cmit
        ;;
        LSU   ld %r37,[%r11] ; sel=20
        ALU1  sel.c7 %r36,%r38,%r39  {op=0x1f0}
        cmit
        ;;
        LSU   ld %r34,[%r35] ; sel=20
        ALU1  andn %r44,%r36,%r37                    ; mask off what the state allows
        cmit
        ;;
        ALU1  sub_2.c %sink,%r44,%r34                ; and require nothing left over
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq L_0ad0d0 {t=7}                   ; match -> the next pair
        cmit
        ;;
        ALU0  ori %r40,%zero,20                      ; status 20
        BRU   br 0x0aafa0 {t=4}                      ; the shared exit
        cmit
        ;;
L_0ad0d0:

; ---- the pairs at 0x41c, 0x43c and 0x45c ----
        ALU1  addi %r35,%sp,84
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld_2 %r59,[%r12] ; sel=6
        ALU1  addi %r58,%sp,80
        cmit
        ;;
        LSU   ld %r34,[%r35] ; sel=20  {t=4}
        ALU1  addi %r43,%sp,92
        ALU0  oril %r38,%zero,0x0000043c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the word at 0x43c
        imm32 0x0000043c
        cmit2
        ;;
        LSU   ld %r45,[%r58] ; sel=20  {t=4}
        ALU1  and %r44,%r59,%r34                     ; a pair masked by the state
        ALU0  oril %r37,%zero,0x0000041c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the word at 0x41c
        imm32 0x0000041c
        cmit2
        ;;
        LSU   ld_2 %r41,[%r38] ; sel=6
        ALU1  sub_2.c %sink,%r44,%r45
        cmit
        ;;
        LSU   ld_2 %r36,[%r37] ; sel=6
        ALU1  addi %r40,%sp,88
        cmit
        ;;
        LSU   ld %r42,[%r43] ; sel=20  {t=4}
        ALU1  addi %r35,%sp,96
        ALU0  addi %r38,%sp,100
        BRU   br.ne L_0ad158 {t=7}
        cmit
        cmit2
        ;;
        LSU   ld %r39,[%r40] ; sel=20
        ALU1  and %r44,%r41,%r42
        cmit
        ;;
        LSU   ld %r37,[%r38] ; sel=20
        ALU1  sub_2.c %sink,%r44,%r39
        cmit
        ;;
        LSU   ld %r34,[%r35] ; sel=20  {t=4}
        ALU1  and %r60,%r36,%r37
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne L_0ad158 {t=7}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r60,%r34
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  or %r44,%r60,%zero
        BRU   br.eq L_0ad160 {t=7}
        cmit
        ;;
L_0ad158:

; ---- the code those pairs return ----
        ALU0  ori %r40,%zero,11                      ; status 11
        BRU   br 0x0aafa0 {t=4}                      ; the shared exit
        cmit
        ;;
L_0ad160:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  andi.c %sink,%r18,1
        ALU0  addil %r12,%sp,0x00000080  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000080
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r12,%zero
        ALU0  addi %r11,%r17,8
        BRU   br.eq L_0ad1e0 {t=7}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r42,%r13,%zero
        ALU0  or %r41,%r11,%zero
        BRU   call 0x0ab360 {t=4}                    ; the first hash call
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r1,%sp,56
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  scaled_index %r11,%r13,%r11
        ALU0  addi %r0,%sp,60
        cmit
        ;;
        LSU   ld %r42,[%r1] ; sel=20
        ALU1  or %r40,%r12,%zero
        cmit
        ;;
        LSU   ld %r44,[%r0] ; sel=20  {t=4}
        ALU1  scaled_index %r43,%r42,%r11
        ALU0  or %r41,%r11,%zero
        BRU   call 0x0ab4d0 {t=4}                    ; the second
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r40,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne L_0ad1e0 {t=7}
        cmit
        ;;
        ALU0  ori %r40,%zero,5                       ; status 5
        BRU   br 0x0aafa0 {t=4}                      ; the shared exit
        cmit
        ;;
L_0ad1e0:
        ALU1  addi %r40,%r16,12
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
