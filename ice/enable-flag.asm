; Picks between a scratch address and the enable flag's, then stores to what it picked
;
; CMS 4.5.2, 0x161ee8-0x161f90.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x161ee8-0x161f90 --dialect listing --out ice/enable-flag.asm
;     python3 tools/cms-asm build ice/enable-flag.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The byte the first store writes arrives in `%r34` from outside the window, so what value reaches
; the flag is not established here. The 0x78 the select takes on a clear bit 0 is a scratch
; address, and a second select lower down reaches for it again, there against 0x00192048 and on a
; test of the word that address holds. Two more stores in this routine, at 0x161d90 and 0x161e80,
; take 0x001b2da8 as an immediate and are not in this window.

.dialect listing
.org 0x161ee8

; ---- the field, and the two candidate addresses ----
        LSU   ldi %r39,[sel20:157]                   ; a pointer from CMS's private memory at fixed index 157
        ALU1  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  addil %r38,%r39,0x00000574  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; plus 0x574: the field the test reads
        imm32 0x00000574
        cmit
        ;;
        ALU0  addil %r36,%zero,0x001b2da4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the enable flag's own address
        imm32 0x001b2da4
        cmit
        ;;
        LSU   ld %r37,[%r38] ; sel=4                 ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  ori %r35,%zero,120                     ; 0x78, the address taken when the bit is clear
        ALU0  andi_2.c %sink,%r37,1                  ; bit 0, with only the condition kept
        cmit
        ;;

; ---- the select, and the store that follows it ----
        ALU1  sel.c2 %r25,%r35,%r36                  ; clear gives 0x78, set gives the flag
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st.b [%r25],%r34 ; sel=12  {op=0x044}  ; the store, reaching whichever one that was
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- a second store, to an address no select produced ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr58,%r26  {w=3}  {t=2}
        ALU0  addil %r37,%zero,0x00192048  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00192048
        cmit2
        ;;
        ALU0  addil %r40,%zero,0x001b2da5  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the byte above the flag, as an immediate
        imm32 0x001b2da5
        cmit
        ;;
        LSU   ld %r39,[%r37] ; sel=4
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub %sink,%r39,%zero
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  sel.c2 %r36,%r37,120
        cmit
        ;;
        LSU   st.b [%r40],%zero ; sel=12  {op=0x044}  ; stored with no select in front of it
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r36],%r27 ; sel=12
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r35,%sp,20
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r34,%sp,24
        ALU0  nop  {op=0x148}
        cmit
        ;;
