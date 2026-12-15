; Takes EDX as a guest address, requires two words of the structure there, and indexes from a third
;
; CMS 4.4.0#3, 0x0a6fd0-0x0a6ff8, 0x0f0e90-0x0f0f20.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6fd0-0x0a6ff8 --dialect listing --out msr/descriptor-walk-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f0e90-0x0f0f20 --dialect listing --out msr/descriptor-walk-2.asm
;     python3 tools/cms-asm build msr/descriptor-walk.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Nothing in this window adds a segment base to the guest's EDX before it becomes the pointer
; the second piece loads through at selector 48, which is guest memory through the x86 TLB. The
; private cell whose bit 2 gates the call is addressed from a register this window does not set.
; On a failing test the pointer register holds 255 or -1, and the first piece copies that
; register into the register the guest reads as EAX, so a refusal reaches the guest as a value.

.dialect listing
.org 0x0a6fd0
L_0a6fd0:

; ---- the private cell's bit, and EDX into argument 0 ----
        LSU   ld %r35,[%r34] ; sel=4                 ; a private cell; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;                                           ; end of the group
        ALU1  or %r40,%r2,%zero                      ; the guest's EDX, into the first argument register
        ALU0  andi %r34,%r35,4                       ; bit 2 of it
        ;;
        ALU0  000101000 %r13,%r34,%zero  {op=0x028}  ; nine opcode bits where a name would be: this encoding has none
        BRU   call 0x0f0e90 {t=4}
        ;;
        ALU0  or %r0,%r40,%zero
        BRU   br 0x0a6e48 {t=4}
        ;;

; ---- 0x0a6ff8-0x0f0e90 omitted: the rest of the write leaf ----
.org 0x0f0e90
L_0f0e90:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;

; ---- the two words the structure must carry ----
        LSU   ld_2 %r39,[%r40] ; sel=48              ; the word at +0, read through the guest's own pointer
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%r39,%zero                   ; which must be zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sel.c2 %r40,%r40,255                   ; the pointer replaced by 255 on the failing path
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  addi %r36,%r40,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x000000 {t=1}                   ; ret.ne
        ;;
        LSU   ld_2 %r58,[%r36] ; sel=48              ; the word at +4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  subi %sink,%r58,1                      ; which must be one
        ALU0  ori %r38,%zero,-1
        ;;
        ALU1  sel.c2 %r40,%r40,%r38
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r60,%r40,44                      ; the offsets of the next two words
        ALU0  addi %r43,%r40,48
        BRU   br.ne 0x000000 {t=1}                   ; ret.ne
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- and a third word, added back to the pointer ----
        ALU0  addil %r37,%zero,0x0024fcd0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0024fcd0
        ;;
        LSU   ld_2 %r42,[%r43] ; sel=48              ; the word at +48
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld_2 %r34,[%r60] ; sel=48              ; and the word at +44
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%r34,%zero
        ALU0  add %r35,%r40,%r42                     ; the +48 word added to the guest's pointer
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0f0f60 {t=5}
        ;;
        LSU   ld_2 %r41,[%r35] ; sel=48              ; and a load through that sum
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
