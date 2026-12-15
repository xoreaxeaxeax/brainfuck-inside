; Carries a branch word of every type the branch unit uses, and a call beside a jump
;
; CMS 4.5.2, 0x147580-0x1475f0, 0x147688-0x147690, 0x174c78-0x174c80, 0x186ac0-0x186ac8.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x147580-0x1475f0 --dialect listing --out isa/branches-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x147688-0x147690 --dialect listing --out isa/branches-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x174c78-0x174c80 --dialect listing --out isa/branches-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x186ac0-0x186ac8 --dialect listing --out isa/branches-4.asm
;     python3 tools/cms-asm build isa/branches.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A `{t=N}` group states a word's top three bits, and in a branch word those bits are the branch
; type. Type 2 is the one value absent here: no branch slot in the 4.4.0#3 reference image
; carries it. The call through the link register is not a type at all but bit 25, which 59 of
; that image's 1,456 type-0 words carry and the disassembler names call.lr; no word there
; carries both that bit and bit 24, and what separates a bit-24 word from a plain type-0 return
; is not established.

.dialect listing
.org 0x147580

; ---- type 1: a conditional return ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2 %r0,%r2,%r1                      ; not the return's compare, which sits above this window
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x000000 {t=1}                   ; ret.ne
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;                                           ; end of the group

; ---- type 0: the unconditional return ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c3 %r40,%r0,%r1
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
L_1475a0:
        LSU   ld %r1,[%r5] ; sel=20  {t=4}           ; sel= names the address space this access touches
        ALU1  andi.c %sink,%r60,1                    ; %sink discards the result and keeps the condition it sets
        ALU0  nop  {op=0x148}
        imm32 0x00000000                             ; the branch slot, an immediate where the commit bit is clear
        cmit2
        ;;

; ---- type 7, one of the two undocumented types ----
        ALU0  subi %sink,%r37,15                     ; the next group's branch reads it, not the one beside it
        BRU   br.eq 0x147430 {t=7}                   ; on the condition the group above set
        cmit
        ;;

; ---- type 5 ----
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x147430 {t=5}                  ; condition 7 is unsigned above
        cmit
        ;;
        LSU   ld %r60,[%r2] ; sel=20                 ; selector 20 is CMS's private memory
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  or_f1 %r0,%zero,{lo8=0x01}             ; %zero reads as zero, so this loads a constant
        ALU0  and.c %sink,%r1,%r60                   ; the condition the group below reads
        cmit
        ;;

; ---- type 3: the other conditional return ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c2.b %r40,%r0,%r40  {op=0x1a0}   ; c2 is the equal condition, which the return below also tests
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=3}                   ; ret.eq
        cmit
        cmit2
        ;;

; ---- type 4, condition bit clear: a jump ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x147430 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x1475f0-0x147688 omitted: the rest of the routine the branches above sit in ----
.org 0x147688

; ---- type 4, condition bit set: a call ----
        ALU0  addi %r11,%r0,1
        BRU   call 0x147290 {t=4}
        cmit
        ;;

; ---- 0x147690-0x174c78 omitted: no type-6 branch occurs any nearer to them ----
.org 0x174c78

; ---- type 6, the other undocumented type ----
        ALU0  addi %r37,%r38,8
        BRU   br.eq 0x174ef0 {t=6}
        ;;

; ---- 0x174c80-0x186ac0 omitted: no type-0 word sets bit 24 any nearer ----
.org 0x186ac0

; ---- type 0 with bit 24 set: three words in the reference image, printing as ret.b24 ----
        ALU0  nop  {op=0x148}
        BRU   br 0x000000  {b24=1} {t=0}             ; ret.b24
        ;;
