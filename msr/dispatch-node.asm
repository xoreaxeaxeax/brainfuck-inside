; Takes the number in ECX to its read handler, or to the test for the numbers above it
;
; CMS 4.5.2, 0x0aa610-0x0aa650.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0aa610-0x0aa650 --dialect listing --out msr/dispatch-node.asm
;     python3 tools/cms-asm build msr/dispatch-node.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r1` is the guest's ECX. The equal edge on 0x8086_8018 reaches the handler that serves a read
; of that number, and the greater edge reaches a block testing 0x8086_8019 and 0x8086_801a, the
; two numbers above it, so one node answers that number and hands the numbers above it to
; another. The equal edges that follow reach the handlers for 0x8086_8011 and 0x8086_8012. The
; one branch that reaches this window is itself the greater edge of the node above.

.dialect listing
.org 0x0aa610
L_0aa610:

; ---- the node, and its two edges ----
        ALU0  oril %r43,%zero,0x80868018  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the number this node tests
        imm32 0x80868018
        ;;                                           ; end of the group
        ALU1  sub %sink,%r1,%r43                     ; ECX against it
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0aab00 {t=5}                   ; equal: that number's handler
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x0aab40 {t=5}                  ; greater: the node for the numbers above
        ;;

; ---- two more numbers, each with an equal edge ----
        ALU0  subil %sink,%r1,0x80868011  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868011
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0aab68 {t=5}
        ;;
        ALU0  subil %sink,%r1,0x80868012  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868012
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0aaba0 {t=5}
        ;;
