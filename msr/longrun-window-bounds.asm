; Tests the guest's two words against 100 and against each other before the LongRun write handler runs
;
; CMS 4.4.0#3, 0x0a7048-0x0a7088.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7048-0x0a7088 --dialect listing --out msr/longrun-window-bounds.asm
;     python3 tools/cms-asm build msr/longrun-window-bounds.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The write dispatch reaches this code when the number it is holding is `0x80868010`. It
; materializes 100 and puts it against each of the two words the guest left in `%r0` and `%r2`, then
; puts those two against each other, and all three write destination field 13, which is x86's `#GP`
; vector; the last two of the three issue together into that one destination. Beside them a byte
; 0x578 past static slot 162 — the byte the read side tests for a set bit 0 — is reduced by a mask
; of 5 and handed to base 0o04's immediate member, and what that member does with an immediate is
; not established here. The stack pointer and `sr58` come back before the branch, which leaves for
; the walk at `0x12aaa0` that turns both words into record indices.

.dialect listing
.org 0x0a7048
L_0a7048:
        LSU   ldi %r38,[sel20:162]                   ; static slot 162, through the load selector 20
        ALU1  wrsr sr58,%r25  {w=3}  {t=2}           ; the return the dispatch was entered with
        ;;                                           ; end of the group
        ALU0  addil %r37,%r38,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x578 past whatever that slot holds
        imm32 0x00000578
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r36,[%r37] ; sel=4                 ; sel= names the address space this access touches
        ALU1  ori %r34,%zero,100                     ; the bound the manual spells 0x64
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  andi %r35,%r36,5                       ; bits 0 and 2 of that byte, and nothing else
        ;;
        ALU1  000110000 %r13,%r34,%r0  {op=0x030}    ; 100 and the word the guest wrote as EAX
        ALU0  cmpacci %r13,%r35,1                    ; 13 is x86's #GP vector
        ;;
        ALU1  000110000 %r13,%r2,%r0  {op=0x030}     ; the two words against each other
        ALU0  000110000 %r13,%r34,%r2  {op=0x030}    ; 100 and the word the guest wrote as EDX
        ;;
        ALU0  addi %sp,%sp,16
        BRU   br 0x12aaa0 {t=4}                      ; the walk that turns both words into record indices
        ;;
