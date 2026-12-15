; Opens the database loader's frame and reads the counter and interval the deadline store adds
;
; CMS 4.5.2, 0x0ff790-0x0ff810.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xff790-0xff810 --dialect listing --out ptt/load-entry.asm
;     python3 tools/cms-asm build ptt/load-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `ptt_db_load` is entered here, and nothing in this window writes %r40 or %r41, so the buffer
; address and the length the guest passed in EAX and EDX reach the six gates as the guest set
; them. The load on selector 20 takes the interval's low word out of 0x001af770 into %r1, and %r2
; carries the address of the high word. The reads of sr63 and sr35 leave %r8, %r34 and %r5, and
; the group at 0x0ff820 in `deadline-store.asm` reads all five of those registers and writes none
; of them first, so the counter and the interval both arrive before that window opens.

.dialect listing
.org 0x0ff790
L_0ff790:

; ---- the entry: the frame, and the interval's two words ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-48
        ALU0  addil %r0,%zero,0x001af770  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the interval's low word
        imm32 0x001af770
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  rdsr1 %r8,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; one half of the counter
        ALU0  addi %r37,%sp,24
        imm32 0x00000000
        cmit2
        ;;
        LSU   ld %r1,[%r0] ; sel=20  {t=4}           ; sel= names the address space this access touches
        ALU1  rdsr1 %r35,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r59,%sp,32
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r37],%r16 ; sel=28  {t=4}
        ALU1  addi %r2,%r0,4                         ; the interval's high word
        ALU0  addi %r24,%sp,44
        imm32 0x00000000
        cmit2
        ;;

; ---- the saved registers, and the rest of the counter ----
        LSU   st [%r59],%r14 ; sel=28  {t=4}
        ALU1  addi %r39,%sp,20
        ALU0  addi %r58,%sp,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r24],%r11 ; sel=28  {t=4}
        ALU1  rdsr1 %r34,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the second read of sr63
        ALU0  rdsr2 %r5,sr35  {op=0x160}  {rb=35}  {w=3}  {imm=0x8f}  ; the half %r1 is added to
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r58],%r21 ; sel=28  {t=4}
        ALU1  addi %r16,%sp,36
        ALU0  addi %r44,%sp,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r39],%r17 ; sel=28  {t=4}
        ALU1  addi %r43,%sp,16
        ALU0  addi %r45,%sp,12
        imm32 0x00000000
        cmit2
        ;;
