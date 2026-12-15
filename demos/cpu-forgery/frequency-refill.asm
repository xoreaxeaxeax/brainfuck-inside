; Fills the four words of one CPUID record, or zeroes all four when bit 0 of an OEM-table field is clear
;
; CMS 4.5.2, 0x12eb28-0x12ecf8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x12eb28-0x12ecf8 --dialect listing --out demos/cpu-forgery/frequency-refill.asm
;     python3 tools/cms-asm build demos/cpu-forgery/frequency-refill.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The four addresses arrive in `%r40` to `%r43`, and the one site that calls here is the handler a
; guest `CPUID` reaches, which forms them as the four words of one sixteen-byte record and reads
; those same four cells back into the registers the leaf answers with. Three paths through the
; middle reach the four stores, each forming the row the figures come from out of a different
; cell. Which of the two compares in that stretch feeds each branch there is not settled
; by this window.

.dialect listing
.org 0x12eb28

; ---- the OEM-table field that decides which exit ----
L_12eb28:
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        LSU   ldi %r34,[sel20:157]                   ; the OEM-table pointer
        ALU1  nop  {op=0x148}
        ALU0  addil %r36,%zero,0x002371ac  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002371ac
        ;;
        ALU0  addil %r37,%r34,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; plus 0x578: the field the test reads
        imm32 0x00000578
        ;;
        ALU0  addil %r35,%zero,0x0021f570  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021f570
        ;;
        LSU   ld.b %r34,[%r37] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  andi_2.c %sink,%r34,1                  ; bit 0, with only the condition kept
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_12eba0 {t=5}                   ; bit 0 set: on to the figures below
        ;;

; ---- the exit that zeroes the record ----
        LSU   st [%r40],%zero ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        LSU   st [%r41],%zero ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        LSU   st [%r42],%zero ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        LSU   st [%r43],%zero ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the cells the figures are read from ----
L_12eba0:
        LSU   ld %r36,[%r36] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  addil %r59,%zero,0x0021f570  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021f570
        ;;
        LSU   ld %r60,[%r35] ; sel=4
        ALU1  sub %sink,%r36,%zero
        ALU0  addil %r58,%zero,0x002594f8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002594f8
        ;;
        LSU   ld %r44,[%r59] ; sel=4
        ALU1  shli %r38,%r60,8                       ; 256 bytes a row, in both of the tables below
        ALU0  addil %r36,%zero,0x0026ba50  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0026ba50
        ;;
        LSU   ld %r45,[%r58] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  addil %r37,%r38,0x00237878  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the row's address in the first table
        imm32 0x00237878
        ;;
        LSU   ld %r35,[%r36] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.ne L_12ec38 {t=5}
        cmit
        ;;
        LSU   ld %r60,[%r59] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  addil %r34,%r35,0x002370ac  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002370ac
        ;;
        ALU1  shli %r38,%r60,8
        ALU0  sub %sink,%r44,%r45
        ;;
        ALU0  addil %r37,%r38,0x00237878  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237878
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.b L_12ec38 {t=5}
        ;;
        ALU1  or %r60,%zero,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r60,[%r34] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        ;;
        ALU1  shli %r38,%r60,8
        ALU0  nop  {op=0x148}
        ;;
        ALU0  addil %r37,%r38,0x00237878  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237878
        ;;

; ---- the four words, into the record ----
L_12ec38:
        ALU1  or %r59,%zero,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.h %r59,[%r37] ; sel=4  {op=0x050}   ; a halfword, which becomes the record's first word
        ALU1  nop  {op=0x148}
        ;;
        ALU0  addil %r44,%r38,0x002377a0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002377a0
        ;;
        LSU   st [%r40],%r59 ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU0  addil %r45,%r44,0x000000c4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000c4
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r40,[%r45] ; sel=4                 ; the record's first address is free once its store has issued
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r41],%r40 ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU1  addi %r41,%r45,25
        ALU0  nop  {op=0x148}
        ;;
        ALU1  or %r38,%zero,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld.b %r38,[%r41] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r42],%r38 ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU1  or %r37,%zero,%zero
        ALU0  addi %r39,%r45,26
        ;;
        ALU0  addil %r35,%zero,0x0021f578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021f578
        ;;
        LSU   ld.b %r37,[%r39] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        ;;
        ALU1  scaled_index %r35,%r37,%r35            ; four times that byte, added to the table's base
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r34,[%r35] ; sel=4
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r43],%r34 ; sel=12
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        ;;
