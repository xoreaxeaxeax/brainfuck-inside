; Stores the guest's level in one cell, and reads it back in EAX beside the other cell less one in EDX
;
; CMS 4.4.0#3, 0x0a7400-0x0a7440, 0x0a78e0-0x0a7928.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7400-0x0a7440 --dialect listing --out msr/thermal-level-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a78e0-0x0a7928 --dialect listing --out msr/thermal-level-2.asm
;     python3 tools/cms-asm build msr/thermal-level.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r34` and `%r35` arrive on the write path holding 0x0022edd8 and 0x00226d0c, put there by the
; comparison groups at 0x0a70b8 and 0x0a7090, and the read forms both addresses itself. The write
; stores the register the guest reads as EAX into 0x0022edd8 whole, and the two operations issuing
; with that store read the same value twice more: base 0o05 with 13 in its destination field over
; EAX and 0x80000000, trapping when those two agree, and base 0o07's register member at the same
; field over 0x00226d0c's word and EAX with its top bit cleared, whose relation this project has not
; settled. The read puts 0x0022edd8's word into EAX and 0x00226d0c's word less one into EDX, behind
; the bit-0 test `longrun-read-gate.asm` carries. One cell holds what a write leaves and a read
; returns; the other is the only thing either path compares it against.

.dialect listing
.org 0x0a7400

; ---- the write ----
L_0a7400:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  andil %r37,%r0,0x7fffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the guest's EAX without its top bit
        imm32 0x7fffffff
        ;;                                           ; end of the group
        LSU   ld %r36,[%r35] ; sel=4                 ; sel= names the address space this access touches; the word at 0x00226d0c
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r35,%zero,0x80000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the one value the test below refuses
        imm32 0x80000000
        ;;
        LSU   st [%r34],%r0 ; sel=12                 ; 0x0022edd8 takes the guest's EAX whole, top bit and all
        ALU1  000101000 %r13,%r0,%r35  {op=0x028}    ; traps when EAX is exactly 0x80000000; 13 is x86's #GP vector
        ALU0  000111000 %r13,%r36,%r37  {op=0x038}   ; base 0o07 over the cell and the masked value, relation unsettled
        imm32 0x14b00000
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        ;;

; ---- 0x0a7440-0x0a78e0 omitted: the remaining write leaves and the top of the read tree ----
.org 0x0a78e0

; ---- the read ----
L_0a78e0:
        LSU   ldi %r40,[sel20:162]
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r36,%zero,0x00226d0c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell the write compared against
        imm32 0x00226d0c
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r39,%r40,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000578
        ;;
        LSU   ld %r35,[%r36] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r34,%zero,0x0022edd8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell the write stored into
        imm32 0x0022edd8
        ;;
        LSU   ld.b %r38,[%r39] ; sel=4  {op=0x050}
        ALU1  addi %r2,%r35,-1                       ; EDX takes that word less one
        ;;
        LSU   ld %r0,[%r34] ; sel=4                  ; EAX takes what a write left
        ALU1  and_f1 %r37,%r38,{lo8=0x01}
        ;;
        ALU0  000101000.b %r13,%r37,%zero  {op=0x028}  ; the bit-0 test every LongRun read carries
        BRU   br 0x0a7758 {t=4}
        ;;
