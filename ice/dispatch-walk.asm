; Walks the command table eight bytes at a time, comparing each entry's id against the requested one
;
; CMS 4.5.2, 0x160ed0-0x160f90.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x160ed0-0x160f90 --dialect listing --out ice/dispatch-walk.asm
;     python3 tools/cms-asm build ice/dispatch-walk.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; An entry is eight bytes, and the 33 `{id, handler}` pairs the walk steps over are the chapter's
; table at 0x001910f0: the id sits at the entry's own address and the handler word four bytes
; above it. The id the loop compares against is a halfword reloaded from `%sp+20` and the one
; entry 0 is tested against comes from `[%r31]`, and nothing in the window sets either address.
; Each pass zeroes that register before the `ld.b`, and the compare beside the step is `sub.h`,
; so an id reaches the comparison as a halfword with its high byte clear and a request above
; 0xff equals no entry.

.dialect listing
.org 0x160ed0
L_160ed0:

; ---- entry 0, tested before the loop ----
        LSU   ld.h %r60,[%r31] ; sel=4  {op=0x050}  {t=4}  ; the requested id; sel= names the address space this access touches
        ALU1  or %r38,%r25,%zero
        ALU0  addil %r28,%zero,0x001910f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the table's base plus four, which is where an entry's handler word sits
        imm32 0x001910f4
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld.h %r38,[%r25] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  scaled_index8 %r27,%zero,%r28          ; index 0, eight bytes to an entry
        ALU0  sub.h %sink,%r38,%r60  {op=0x170}
        cmit
        ;;
        ALU0  or %r39,%zero,%zero
        BRU   br.eq L_160f50 {t=5}
        cmit
        ;;
        ALU1  addi %r60,%sp,20
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r59,%r28,-4
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.h %r58,[%r60] ; sel=4  {op=0x050}
        ALU1  addi %r26,%r59,8
        cmit
        ;;
L_160f10:

; ---- the walk: the counter, the limit, the stride and the id ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r39,%r39,1                       ; one entry on
        ALU0  addil %r28,%zero,0x001910f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001910f4
        cmit2
        ;;
        ALU1  scaled_index8 %r27,%r39,%r28           ; eight times the counter, onto the base
        ALU0  subi %sink,%r39,32                     ; and out once the counter passes 32
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_160f50 {t=5}
        cmit
        ;;
        ALU1  or %r60,%zero,%zero
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r60,[%r26] ; sel=4  {op=0x050}   ; this entry's id byte
        ALU1  or %r59,%r26,%zero
        cmit
        ;;
        ALU1  addi %r26,%r26,8                       ; and the pointer eight bytes on
        ALU0  sub.h %sink,%r60,%r58  {op=0x170}      ; against the one asked for
        cmit
        ;;
        ALU0  or.b %r38,%r60,%zero  {op=0x138}
        BRU   br.ne L_160f10 {t=5}
        cmit
        ;;
L_160f50:

; ---- the exits with no match, and the matched entry's handler ----
        LSU   ld.h %r60,[%r31] ; sel=4  {op=0x050}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r25,%sp,0x000004c0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000004c0
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_f2 %sink,%r60,{lo8=0x2d}           ; the highest id the table holds
        ALU0  addil %r59,%sp,0x00000430  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000430
        cmit2
        ;;
        ALU0  subi %sink,%r39,33                     ; one entry past the last
        BRU   br.nbe 0x161080 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x161080 {t=5}
        cmit
        ;;
        ALU1  addi %r60,%r59,64
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r30,[%r27] ; sel=4                 ; the handler word of the entry the walk stopped on
        ALU1  or %r36,%zero,%zero
        cmit
        ;;
