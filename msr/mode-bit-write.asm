; Stores the guest's two words, then branches on bit 0 of the one it reads back
;
; CMS 4.4.0#3, 0x12a928-0x12a9e0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x12a928-0x12a9e0 --dialect listing --out msr/mode-bit-write.asm
;     python3 tools/cms-asm build msr/mode-bit-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The registers the guest reads as EAX and EDX reach 0x00250fdc and 0x0022eef8 before anything is
; tested, and the word the test reads is the one just stored: it comes back out of 0x00250fdc rather
; than from the register. Bit 0 of it decides, which is the mode bit this chapter's table gives the
; register. Where that bit is clear a byte read from 0x0018ad16 reaches 0x0021b5bc and 0x001a86c8
; reaches 0x0022faf0; where it is set the branch leaves this window at 0x12a9e0 and neither store
; runs. `sr55` is read on entry and written back beside the return, so the one special register
; this routine disturbs comes back whichever path ran.

.dialect listing
.org 0x12a928

; ---- the two words, stored before anything reads them ----
L_12a928:
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU0  addil %r59,%zero,0x00250fdc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00250fdc
        ;;
        ALU0  addil %r34,%zero,0x0022eef8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022eef8
        ;;
        LSU   st [%r59],%r0 ; sel=12                 ; sel= names the address space this access touches; the guest's EAX at 0x00250fdc
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r34],%r2 ; sel=12                 ; and its EDX at 0x0022eef8
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  rdsr3 %r60,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; saved here and written back beside the return
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r35,%zero,0x0018ad17  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018ad17
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r39,%r35,-1                      ; 0x0018ad16, a byte below the address materialized above
        ALU0  addil %r37,%zero,0x0022faf0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022faf0
        ;;

; ---- the mode bit, and the two addresses the clear path uses ----
        LSU   ld %r42,[%r59] ; sel=4                 ; the word just stored, read back rather than kept
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r36,%zero,0x001a86c8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001a86c8
        ;;
        LSU   ld.b %r34,[%r39] ; sel=4  {op=0x050}
        ALU1  andi_2.c %sink,%r42,1                  ; bit 0, the mode this register's documented field names
        ALU0  addil %r38,%zero,0x0021b5bc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021b5bc
        ;;
        ALU0  or %r58,%r60,%zero
        BRU   br.eq 0x12a9e0 {t=5}                   ; taken when the bit is set, past both stores below
        ;;
        LSU   st.b [%r38],%r34 ; sel=12  {op=0x044}  ; one byte to 0x0021b5bc
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r37],%r36 ; sel=12                ; and 0x001a86c8 to 0x0022faf0
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- the special register back, and the return ----
L_12a9c8:
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr3 sr55,%r58  {op=0x1e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
