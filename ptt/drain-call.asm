; Reads a call target from a data cell and calls through it, in the drain's loop and at the load path's error exit
;
; CMS 4.5.2, 0x0ff510-0x0ff5b0, 0x0ff5e0-0x0ff618, 0x0ff680-0x0ff688, 0x0ff990-0x0ffa20.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff510-0x0ff5b0 --dialect listing --out ptt/drain-call-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff5e0-0x0ff618 --dialect listing --out ptt/drain-call-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff680-0x0ff688 --dialect listing --out ptt/drain-call-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff990-0x0ffa20 --dialect listing --out ptt/drain-call-4.asm
;     python3 tools/cms-asm build ptt/drain-call.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The drain is the routine this window opens at, and what it drains is the staging buffer the
; guest's words were copied into, whose base 0x001d96d0 the entry forms. The cell at 0x001d961c
; sits 180 bytes below that base, and selector 20 reads it out of CMS's private memory. The range
; between the call and the back branch is left out, so whether a pass of the loop changes the
; target is not established here. The fourth piece is the exit sixteen branches inside
; `ptt_db_load` take, three of them the gate branches `deadline-store.asm` carries. It reads the
; same cell, calls through it where the word is nonzero, and stores zero over the cell afterwards.

.dialect listing
.org 0x0ff510
L_0ff510:

; ---- the entry: the frame, and the staging buffer's base ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r34,%sp,-28                      ; the frame the five stores below fill
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-48
        ALU0  addil %r8,%zero,0x001d96d0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the staging buffer's base
        imm32 0x001d96d0
        cmit2
        ;;
        LSU   st [%r34],%r17 ; sel=28  {t=4}         ; sel= names the address space this access touches
        ALU1  addi %r35,%r34,16
        ALU0  addi %r38,%r34,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   ld %r3,[%r8] ; sel=20  {t=4}           ; the buffer's first word
        ALU1  addi %r36,%r34,12
        ALU0  addi %r37,%r34,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r35],%r13 ; sel=28  {t=4}
        ALU1  addi %r24,%r34,20
        ALU0  addil %r1,%zero,0x001dd6fc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001dd6fc
        cmit2
        ;;

; ---- the cell the call goes through ----
        LSU   st [%r38],%r16 ; sel=28  {t=4}
        ALU1  addi %r13,%r1,-4
        ALU0  addil %r2,%zero,0x001d961c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the address of the word the call goes through
        imm32 0x001d961c
        cmit2
        ;;
        LSU   st [%r37],%r15 ; sel=28  {t=4}
        ALU1  subi %sink,%r40,1
        ALU0  ori %r9,%zero,1
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r36],%r14 ; sel=28  {t=4}
        ALU1  rdsr %r15,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  or %r4,%r1,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r24],%r12 ; sel=28  {t=4}
        ALU1  or %r14,%r2,%zero                      ; into the register the loop's load reads
        ALU0  addil %r7,%zero,0x001af784  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001af784
        cmit2
        ;;
        LSU   st [%sp],%r11 ; sel=28
        ALU1  or %r6,%r1,%zero
        cmit
        ;;
        LSU   ld %r10,[%r2] ; sel=20                 ; the same word, read once here as well
        ALU1  or %r11,%r40,%zero
        cmit
        ;;

; ---- 0x0ff5b0-0x0ff5e0 omitted: the rest of the prologue, and the tests that reach the loop ----
.org 0x0ff5e0
L_0ff5e0:

; ---- the loop head: the target loaded, written to sr58, called ----
        LSU   ld %r0,[%r14] ; sel=20                 ; the call's target, re-read on this pass
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr58,%r0  {op=0x068}  {w=3}  {imm=0x03}  {t=2}  ; into the register the call below takes its target from
        ALU0  nop  {op=0x148}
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
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  addil %r41,%zero,0x001dd6ec  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; one of the two values the call takes
        imm32 0x001dd6ec
        cmit
        ;;
        ALU0  ori %r40,%zero,2                       ; and the other
        BRU   call 0x000000 {t=0}                    ; call.lr  ; call.lr: the target is sr58, not this word's displacement
        cmit
        ;;

; ---- 0x0ff618-0x0ff680 omitted: the loop's tests on what the call returned ----
.org 0x0ff680

; ---- the back branch, so the load repeats ----
        ALU0  nop  {op=0x148}
        BRU   br 0x0ff5e0 {t=4}                      ; back to the load
        cmit
        ;;

; ---- 0x0ff688-0x0ff990 omitted: the rest of the drain, and everything up to the load path's error exit ----
.org 0x0ff990
L_0ff990:

; ---- the same cell at the error exit: loaded, called, then cleared ----
        ALU0  addil %r11,%zero,0x001d961c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell the loop head above reads
        imm32 0x001d961c
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r0,[%r11] ; sel=20                 ; the target word
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr58,%r0  {op=0x068}  {w=3}  {imm=0x03}  {t=2}  ; into the link register
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r1,%r11,8
        ALU0  sub_2.c %sink,%r0,%zero                ; the target against zero
        cmit
        ;;
        ALU0  addi %r2,%r11,4
        BRU   br.eq 0x0ffc40 {t=7}                   ; a zero target skips the call, on the compare one group back
        cmit
        ;;
        ALU0  addil %r41,%zero,0x001dd6ec  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001dd6ec
        cmit
        ;;
        ALU0  or %r40,%zero,%zero                    ; zero here, where the loop above passes 1 and 2
        BRU   call 0x000000 {t=0}                    ; call.lr  ; call.lr: the target is sr58, not this word's displacement
        cmit
        ;;
        ALU0  addil %r4,%zero,0x0026172c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; eight bytes past 0x00261724, the deadline's second pair
        imm32 0x0026172c
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  rdsr1 %r13,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addil %r2,%zero,0x001d9620  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; four bytes past the cell
        imm32 0x001d9620
        cmit2
        ;;
        ALU1  rdsr1 %r15,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r3,%r4,4
        cmit
        ;;
        ALU1  rdsr1 %r14,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  rdsr2 %r10,sr15  {op=0x160}  {rb=15}  {w=3}  {imm=0x3f}
        cmit
        ;;
        LSU   st [%r11],%zero ; sel=28               ; the cell cleared, after the call returns
        ALU1  111001000 %r12,%r13,%r14  {op=0x1c8}   ; nine opcode bits where a name would be: this encoding has none
        cmit
        ;;
        LSU   st [%r4],%r10 ; sel=28
        ALU1  addi %r1,%r2,4
        cmit
        ;;
        LSU   st [%r3],%r12 ; sel=28  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0ffc40 {t=4}                      ; the exit the skipped call reaches too
        cmit
        cmit2
        ;;
