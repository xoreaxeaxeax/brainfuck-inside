; Compares three words of platform state against masks and values the file supplies, and returns status 11
;
; CMS 4.5.2, 0x0b0550-0x0b05e0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b0550-0x0b05e0 --dialect listing --out update/state-gate.asm
;     python3 tools/cms-asm build update/state-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Selector 6 is the device cells, so the three words read there are platform state and not a copy
; of it. Their addresses are 0x45c and the two 32 below it, and the masks and expected values
; arrive on the parser's frame: the masks at %sp+84, %sp+92 and %sp+100 and each expected value
; four bytes under its mask. Nothing in this window writes the frame or the three device
; cells. All three comparisons fail to the same two groups, which write status 11 and leave for
; 0x0ae380, the error return `header-checks.asm` also ends on, so a caller learns that a word
; disagreed and not which one.

.dialect listing
.org 0x0b0550
L_0b0550:

; ---- the three device-cell addresses, and the first mask ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r35,%sp,84
        ALU0  oril %r39,%zero,0x0000045c  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the first cell's address
        imm32 0x0000045c
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r58,%sp,80
        ALU0  addi %r38,%r39,-32                     ; the second cell, 32 below the first
        cmit
        ;;
        LSU   ld %r34,[%r35] ; sel=20                ; the first mask, off the parser's frame; sel= names the address space this access touches
        ALU1  addi %r37,%r38,-32                     ; and the third
        cmit
        ;;

; ---- the first comparison ----
        LSU   ld_2 %r59,[%r39] ; sel=6               ; the device word at 0x45c
        ALU1  addi %r40,%sp,88
        cmit
        ;;
        LSU   ld %r45,[%r58] ; sel=20
        ALU1  and %r44,%r59,%r34                     ; the device word under the frame's mask
        cmit
        ;;
        LSU   ld_2 %r36,[%r37] ; sel=6
        ALU1  addi %r43,%sp,92
        cmit
        ;;
        LSU   ld_2 %r41,[%r38] ; sel=6
        ALU1  sub_2.c %sink,%r44,%r45                ; against the expected value four bytes under that mask
        cmit
        ;;

; ---- the second and third, the same shape ----
        LSU   ld %r42,[%r43] ; sel=20  {t=4}
        ALU1  addi %r35,%sp,96
        ALU0  addi %r38,%sp,100
        BRU   br.ne L_0b05d8 {t=7}                   ; disagree -> the error exit
        cmit
        cmit2
        ;;
        LSU   ld %r39,[%r40] ; sel=20
        ALU1  and %r44,%r41,%r42                     ; the word at 0x43c, under the mask at %sp+92
        cmit
        ;;
        LSU   ld %r37,[%r38] ; sel=20
        ALU1  sub_2.c %sink,%r44,%r39
        cmit
        ;;
        LSU   ld %r34,[%r35] ; sel=20  {t=4}
        ALU1  and %r60,%r36,%r37                     ; the word at 0x41c, under the mask at %sp+100
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0b05d8 {t=7}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r60,%r34
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        ALU0  or %r44,%r60,%zero
        BRU   br.eq 0x0b05e0 {t=7}
        cmit
        ;;
L_0b05d8:

; ---- the one exit all three take ----
        ALU0  ori %r40,%zero,11                      ; the status a caller is left with
        BRU   br 0x0ae380 {t=4}
        cmit
        ;;
