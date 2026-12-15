; Bases two addresses on the SMBASE cell and stores into the x86 save area
;
; CMS 4.5.2, 0x0aba80-0x0abb10.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0aba80-0x0abb10 --dialect listing --out smm/save-state.asm
;     python3 tools/cms-asm build smm/save-state.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Selector 56 is the store side of guest memory under the x86 TLB, so the stores here land in the
; guest's own address space at whatever cell 39 holds. Nothing in this window tests that cell, and
; the `RSM` path's write into it is gated on a 32 KB alignment test alone, so every address here
; follows the SMBASE the save-state area carried. The word out of cell 72 is the only value the
; window tests, and where the branch reading that test is not taken the same cell takes a zero
; through selector 28.

.dialect listing
.org 0x0aba80
L_0aba80:

; ---- the SMBASE cell, and the addresses off it ----
        LSU   ldi %r42,[sel21:39]  {t=4}             ; cell 39, from on-die local data
        ALU1  shli %r39,%r25,20
        ALU0  andi_2.c %sink,%r26,16
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r41,%r39,8
        ALU0  addil %r38,%r42,0x0000fef4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; SMBASE plus 0xfef4
        imm32 0x0000fef4
        cmit2
        ;;
        LSU   ldi %r35,[sel21:39]  {t=4}
        ALU1  sel.c2 %r37,%r39,%r41                  ; one of two values for the store below
        ALU0  addil %r40,%r42,0x0000fe00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and SMBASE plus 0xfe00
        imm32 0x0000fe00
        cmit2
        ;;
        LSU   ldi %r31,[sel20:72]  {t=4}             ; cell 72 of CMS's own memory, which the compare below reads
        ALU1  nop  {op=0x148}
        ALU0  addil %r36,%r40,0x000000f8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000f8
        cmit2
        ;;

; ---- the stores into the save area ----
        LSU   st [%r38],%r37 ; sel=56  {t=4}         ; into the x86 save area; sel= names the address space this access touches
        ALU1  addi %r34,%r36,4
        ALU0  oril %r33,%zero,0x00030002  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00030002
        cmit2
        ;;
        LSU   st [%r36],%r35 ; sel=56  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r32,%r40,0x00000100  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000100
        cmit2
        ;;

; ---- the test on cell 72, and the halfword stores ----
        LSU   st [%r34],%r33 ; sel=56  {t=4}
        ALU1  addi %r26,%r32,2
        ALU0  sub %sink,%r31,%zero                   ; the word from cell 72, with only the condition kept
        imm32 0x00000000
        cmit2
        ;;
        LSU   st.h [%r32],%zero ; sel=56  {op=0x044}  {t=4}  ; a halfword, where the stores above are words
        ALU1  or_f2 %r25,%zero,{lo8=0x01}            ; the 1 the halfword store below carries
        ALU0  addi %r30,%r32,2
        BRU   br.eq 0x0ac000 {t=5}                   ; a zero in that word leaves for 0x0ac000
        cmit
        cmit2
        ;;
        LSU   sti [sel28:72],%zero                   ; cell 72 zeroed, through the store side of the same space
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st.h [%r26],%r25 ; sel=56  {op=0x044}
        ALU1  nop  {op=0x148}
        cmit
        ;;
