; Combines the two operands and picks a chain length by comparing them against two width limits
;
; CMS 4.5.2, 0x0984f0-0x098520, 0x0986a0-0x0986b0.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0984f0-0x098520 --dialect listing --out sidechannel/divide-width-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0986a0-0x0986b0 --dialect listing --out sidechannel/divide-width-2.asm
;     python3 tools/cms-asm build sidechannel/divide-width.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The word both limits are compared against is the bitwise OR of two of the registers the entry
; reads, so a bit above a limit in either register answers the test for the pair. The three
; destinations run eight, sixteen and thirty-two divide steps, and none of those steps is inside
; this window. A third branch sits above the byte limit and also reaches the thirty-two steps, and
; what sets the condition it reads is not established here: the branch cannot read a condition
; produced in its own group, which leaves the zero test on `%r2` two groups above it and, one
; group above it, an encoding the disassembler has no name for.

.dialect listing
.org 0x0984f0
L_0984f0:

; ---- the word both limits are compared against ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r60,%r0,%r40                       ; the two values in one word
        ALU0  sub %sink,%r2,%zero
        imm32 0x00000000
        ;;                                           ; end of the group
        ALU1  rdsr %r59,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  000101000 %r0,%r40,%zero  {op=0x028}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        ALU0  000111000 %r0,%r40,%r2  {op=0x038}
        BRU   br.ne 0x098580 {t=5}                   ; to the thirty-two steps, on a condition this window leaves open
        ;;

; ---- the byte limit ----
        ALU0  subil %sink,%r60,0x000000ff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the first limit
        imm32 0x000000ff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x0986a0 {t=5}                  ; above a byte: on to the halfword limit
        ;;

; ---- 0x098520-0x0986a0 omitted: the eight steps, the return after them, and the start of the thirty-two ----
.org 0x0986a0
L_0986a0:

; ---- the halfword limit ----
        ALU0  subil %sink,%r60,0x0000ffff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the second limit
        imm32 0x0000ffff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x098580 {t=5}                  ; above a halfword: to the thirty-two steps, past the sixteen that start here
        ;;
