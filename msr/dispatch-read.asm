; Walks a tree of register-number comparisons to the read handler for the number in ECX
;
; CMS 4.4.0#3, 0x0a7590-0x0a7628.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7590-0x0a7628 --dialect listing --out msr/dispatch-read.asm
;     python3 tools/cms-asm build msr/dispatch-read.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; ECX arrives in `%r1`. Each node branches twice, equal to that number's handler and greater to
; the node for the upper half of the range, so the numbers are not tested one after another. Two
; selects in the groups after the 0x8086_0002 node put the cell at 0x0018aaac into the register
; the guest reads as EAX and zero into EDX, and that cell is the EDX word of `CPUID` leaf 0's
; record in the basic-leaf table at 0x0018aaa0, so a register number and a leaf answer out of
; one cell. Nothing here writes `sr58`: the path that leaves reloads `%r25` from the stack and
; makes no call, so it branches with the link register its caller set.

.dialect listing
.org 0x0a7590
L_0a7590:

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
        ALU0  addil %r36,%zero,0x0018aaac  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018aaac
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne L_0a75c8 {t=5}
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addi %sp,%sp,16
        BRU   br 0x0a5cd8 {t=4}
        ;;
L_0a75c8:

; ---- the first node ----
        ALU0  oril %r59,%zero,0x80868005  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the register number this node tests
        imm32 0x80868005
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r1,%r59                     ; ECX minus it, into the condition
        ALU0  addil %r37,%zero,0x0018abe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018abe4
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7698 {t=5}                   ; equal: the handler for 0x8086_8005
        ;;

; ---- the next node, and each node's branch to the upper half ----
        ALU0  oril %r45,%zero,0x80860002  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80860002
        ;;
        ALU0  sub %sink,%r1,%r45
        BRU   br.nbe 0x0a76d0 {t=5}                  ; greater than 0x8086_8005
        ;;
        ALU0  addil %r38,%zero,0x0018abe0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018abe0
        ;;
        LSU   ld %r42,[%r36] ; sel=4
        ALU1  sel.c2 %r2,%zero,%r2
        ALU0  addil %r39,%zero,0x0018ac60  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018ac60
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r0,%r42,%r0
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7758 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nbe 0x0a7770 {t=5}                  ; greater than 0x8086_0002
        ;;
