; Checks a guest's read of a debug register against the enable bits and the privilege level before it returns the value
;
; CMS 4.5.2, 0x09f8b8-0x09f920.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x9f8b8-0x9f920 --dialect listing --out decoder/dr-read-gates.asm
;     python3 tools/cms-asm build decoder/dr-read-gates.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Opcode `0f 21`'s entry in the handler table reaches the caller, which takes the register number
; out of the ModRM byte and hands it over; no branch names that caller. The eight registers live in
; on-die local data at four times the number plus 164, which is where the value the load returns
; comes from, and the caller writes it into the guest register the same ModRM byte's other field
; picks. Each trapping operation carries the x86 vector number in its destination field, and the
; window holds two families with opposite polarities: the two at 0x09f8d0 and 0x09f910 fire when
; their sources differ, so a test against `%zero` raises on a set bit, while the pair sharing
; 0x09f900 fires when they agree and so raises on a clear one.

.dialect listing
.org 0x09f8b8
L_09f8b8:

; ---- the numbers that alias ----
        ALU1  andi %r36,%r40,-2                      ; the register number arrives from the instruction's ModRM byte
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        LSU   ldi %r35,[sel21:38]                    ; CR4
        ALU1  subi %sink,%r36,4
        ;;
        ALU0  andi %r34,%r35,8                       ; the debug extensions bit
        BRU   br.ne L_09f8d8 {t=5}
        ;;
        ALU1  addi %r40,%r40,2                       ; 4 and 5 become 6 and 7
        ALU0  000100000 %r6,%r34,%zero  {op=0x020}   ; vector 6
        ;;

; ---- the general detect bit ----
L_09f8d8:
        LSU   ldi %r37,[sel21:48]                    ; DR7
        ALU1  scaled_indexi %r35,%r40,112
        ;;
        ALU1  rdsr %r42,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r34,%r35,52                      ; four times the number plus 164 reaches the file
        ;;
        ALU1  rdsr %r39,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi %r41,%r42,1                       ; the privilege bit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r38,%r39,3
        ALU0  andil %r36,%r37,0x00002000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00002000
        ;;
        LSU   ld %r40,[%r34] ; sel=21                ; sel= names the address space this access touches
        ALU1  000101011 %r13,%r38,2  {op=0x02b}
        ALU0  000101000 %r13,%r41,%zero  {op=0x028}
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000100000 %r1,%r36,%zero  {op=0x020}   ; vector 1
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
