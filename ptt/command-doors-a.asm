; Lets a command reach the dispatch through any one of three tests
;
; CMS 4.5.2, 0x100b20-0x100c10.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x100b20-0x100c10 --dialect listing --out ptt/command-doors-a.asm
;     python3 tools/cms-asm build ptt/command-doors-a.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The dispatcher's entry opens this window, and each of the three tests branches to 0x100c58,
; so a command that fails one still reaches the dispatch through another. The entry copies the
; guest words in %r40, %r41 and %r42 into %r11, %r13 and %r12, and of the three only %r11 is read
; again here, by the third test. The word the first test loads from 0x001af77c is the latched mode
; word, and 0xf0000000 is that word's stock value; the call the second test makes is the
; identity-block check at 0x0fe980. The 0x50000000 the second test stores goes to whichever of
; 120 and 0x001af77c its select picks, and this window does not settle which; the nibble-2 path
; in `command-doors-b.asm` compares the word at 0x001af77c against 0x50000000.

.dialect listing
.org 0x100b20
L_100b20:

; ---- the entry: the frame, and the three guest words the doors read ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r3,%sp,-24
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  rdsr3 %r1,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r4,%r3,8
        cmit
        ;;
        LSU   st [%r3],%r16 ; sel=28                 ; sel= names the address space this access touches
        ALU1  addi %r5,%r3,4
        cmit
        ;;
        LSU   st [%r4],%r14 ; sel=28  {t=4}
        ALU1  andi %r0,%r1,-121                      ; clears bits 3-6 of the sr55 read above
        ALU0  addi %r14,%r3,12
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r5],%r15 ; sel=28  {t=4}
        ALU1  rdsr3 %r16,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r2,%r3,16
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r14],%r13 ; sel=28  {t=4}
        ALU1  wrsr3 sr55,%r0  {op=0x1e8}  {w=3}  {imm=0x03}  {t=2}  ; and writes the cleared value back
        ALU0  or %r13,%r41,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r2],%r12 ; sel=28  {t=4}
        ALU1  rdsr %r15,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  or %r12,%r42,%zero
        imm32 0x00000000
        cmit2
        ;;

; ---- the command check, before any door ----
        LSU   st [%sp],%r11 ; sel=28  {t=4}
        ALU1  scaled_index8.w0 %r0,%r0,%r0  {op=0x058}  {t=2}
        ALU0  or %r11,%r40,%zero                     ; the command word, into the register the third door tests
        BRU   call 0x1009d0 {t=4}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub %sink,%r40,%zero
        ALU0  addil %r14,%zero,0x001af77c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the address the first door loads from
        imm32 0x001af77c
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x100c10 {t=5}
        cmit
        ;;

; ---- door 1: a word against a fixed value ----
        LSU   ld %r0,[%r14] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  subil_2.c %sink,%r0,0xf0000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; against 0xf0000000
        imm32 0xf0000000
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x100c58 {t=7}                   ; not equal: to the dispatch
        cmit
        ;;

; ---- door 2: a call, and what it returns ----
        ALU0  nop  {op=0x148}
        BRU   call 0x0fe980 {t=4}
        cmit
        ;;
        ALU1  ori %r2,%zero,120
        ALU0  sub_2.c %sink,%r40,%zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c2 %r1,%r2,%r14
        ALU0  oril %r0,%zero,0x50000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; stored on this path
        imm32 0x50000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r1],%r0 ; sel=28  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x100c58 {t=7}
        cmit
        cmit2
        ;;

; ---- door 3: the command nibble ----
        ALU0  subil_2.c %sink,%r11,0xe0000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; the nibble, against 0xE
        imm32 0xe0000000
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x100c58 {t=7}                   ; equal: to the dispatch as well
        cmit
        ;;
