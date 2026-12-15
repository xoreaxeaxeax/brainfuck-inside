; Walks the same shape of tree to a write handler, over a set of numbers that differs
;
; CMS 4.4.0#3, 0x0a6c68-0x0a6d20.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6c68-0x0a6d20 --dialect listing --out msr/dispatch-write.asm
;     python3 tools/cms-asm build msr/dispatch-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; ECX arrives in `%r1`. The two numbers these nodes test are 0x8086_8003 and 0x8086_0001, and
; the read entry's first two test 0x8086_8005 and 0x8086_0002, so neither entry begins on a
; number the other one begins on; what either handler reaches past these nodes is not
; established here. The path for 16 calls 0x11d318 and writes `sr58` back before its tail
; branch, where the read entry's path for that number makes no call and leaves the link register
; alone.

.dialect listing
.org 0x0a6c68
L_0a6c68:

; ---- the entry, and the one value taken out first ----
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU1  subi %sink,%r1,16                      ; ECX, against 16
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%sp],%r25 ; sel=12                 ; sel= names the address space this access touches
        ALU1  rdsr %r25,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register saved
        ;;
        ALU0  oril %r34,%zero,0x000004dc  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the address the store below reaches
        imm32 0x000004dc
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne L_0a6cd8 {t=5}                   ; any other number: the tree below
        ;;

; ---- the path for 16, and the one call on it ----
        LSU   st [%r34],%r0 ; sel=14                 ; the guest's EAX into a device cell
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x11d318 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- and the exit that path takes ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr58,%r25  {w=3}  {t=2}           ; the link register back
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x02c}                    ; a second LSU filler encoding, printed like 0x03b
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addi %sp,%sp,16
        BRU   br 0x12a600 {t=4}                      ; a tail branch, the frame already unwound
        ;;
L_0a6cd8:

; ---- the first node ----
        ALU0  oril %r42,%zero,0x80868003  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the register number this node tests
        imm32 0x80868003
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r1,%r42                     ; ECX minus it, into the condition
        ALU0  addil %r34,%zero,0x0018abe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a cell the 0x8086_8003 leaf at 0x0a6d80 clears
        imm32 0x0018abe4
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a6d80 {t=5}                   ; equal: the handler for 0x8086_8003
        cmit
        ;;

; ---- the next node, and the first node's branch to the upper half ----
        ALU0  oril %r41,%zero,0x80860001  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and this node's number
        imm32 0x80860001
        ;;
        ALU0  sub %sink,%r1,%r41
        BRU   br.nbe 0x0a6db8 {t=5}                  ; greater than 0x8086_8003: the node for the upper half
        ;;
        ALU0  addil %r35,%zero,0x0018aaa4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; CPUID leaf 0's EBX cell, stored into at 0x0a6e30
        imm32 0x0018aaa4
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a6e30 {t=5}                   ; equal: the handler for 0x8086_0001
        ;;
