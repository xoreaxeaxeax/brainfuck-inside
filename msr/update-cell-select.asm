; Takes a register number out of a guest word and picks that number's cell and index
;
; CMS 4.4.0#3, 0x0a69f0-0x0a6a60, 0x0a7698-0x0a76b8, 0x0a79d8-0x0a7a00, 0x0a7b50-0x0a7b80.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a69f0-0x0a6a60 --dialect listing --out msr/update-cell-select-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7698-0x0a76b8 --dialect listing --out msr/update-cell-select-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a79d8-0x0a7a00 --dialect listing --out msr/update-cell-select-3.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7b50-0x0a7b80 --dialect listing --out msr/update-cell-select-4.asm
;     python3 tools/cms-asm build msr/update-cell-select.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r40` arrives holding the register the guest reads as EDX: the one leaf that reaches this
; routine, 0x0a74b8, copies `%r2` into it, and that leaf is where a write of 0x8086_8000 lands. The
; three numbers compared here are 0x8086_8001, 0x8086_8002 and 0x8086_8003, and each leaves a pair
; in `%r34` and `%r35` -- 0x0022eddc with 0, 0x0022ede0 with 1, 0x0022ede4 with 2. The three pieces
; after it are the read leaves for 0x8086_8005, 0x8086_8001 and 0x8086_8003, which hand 0x0a6b10 a
; cell in `%r40` and an index in `%r41`: 0x0022edec with 4, 0x0022eddc with 0, 0x0022ede4 with 2.
; The cells are a four-byte array from 0x0022eddc and the index is the register number less
; 0x8086_8001, so the pair a read leaf carries for a number is the pair the comparisons above pick
; for that same number. 0x0a6b10 is called from five sites carrying the indices 0 through 4, as
; 0x0a6920 is entered from five carrying the same five (`shared-write.asm`), so the pair belongs to
; the register number rather than to either handler. Each read leaf clears its own cell before the
; call and leaves the answer in `%r2`, which the guest reads as EDX.

.dialect listing
.org 0x0a69f0

; ---- the prologue, and the first number ----
L_0a69f0:
        ALU1  addi %r37,%sp,-8
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU1  or %r36,%r0,%zero                      ; the guest's EAX, kept for the body below this window
        ALU0  addi %sp,%sp,-16
        ;;
        LSU   st [%r37],%r26 ; sel=12                ; sel= names the address space this access touches
        ALU1  rdsr %r26,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register, saved
        ALU0  subil %sink,%r40,0x80868003  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the guest's EDX read as a register number
        imm32 0x80868003
        ;;
        LSU   st [%sp],%r25 ; sel=12
        ALU1  ori %r35,%zero,2                       ; the index that goes with the cell below
        ;;
        ALU0  addil %r34,%zero,0x0022ede4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x8086_8003's cell
        imm32 0x0022ede4
        ;;
        ALU0  or %r25,%r24,%zero
        BRU   br.eq 0x0a6a60 {t=5}
        ;;
        ALU0  addi %r34,%r34,-8                      ; 0x0022eddc, which is 0x8086_8001's
        BRU   br.nbe 0x0a6ad8 {t=5}                  ; the edge for a number above 0x8086_8003
        ;;

; ---- the two numbers below it ----
        ALU0  subil %sink,%r40,0x80868001  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868001
        ;;
        ALU0  or %r35,%zero,%zero                    ; index 0
        BRU   br.eq 0x0a6a60 {t=5}
        ;;
        ALU0  subil %sink,%r40,0x80868002  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868002
        ;;
        ALU0  addil %r34,%zero,0x0022ede0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x8086_8002's cell, formed afresh rather than stepped
        imm32 0x0022ede0
        ;;
        ALU0  ori %r35,%zero,1                       ; index 1
        BRU   br.eq 0x0a6a60 {t=5}
        ;;
        ALU1  000101000 %r13,%zero,%zero  {op=0x028}  ; always raises, since its two sources agree
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- 0x0a6a60-0x0a7698 omitted: the body these comparisons reach, and the whole write dispatch ----
.org 0x0a7698

; ---- 0x8086_8005's read leaf: the fifth cell, index 4 ----
L_0a7698:
        LSU   st [%r37],%zero ; sel=12
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r40,%zero,0x0022edec  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x8086_8005's cell, four words up from 0x8086_8001's
        imm32 0x0022edec
        ;;
        ALU0  ori %r41,%zero,4                       ; and the index that goes with it
        BRU   call 0x0a6b10 {t=4}
        ;;
        ALU1  or %r0,%zero,%zero
        ALU0  or %r2,%r40,%zero
        ;;

; ---- 0x0a76b8-0x0a79d8 omitted: the join these leaves branch to, and the read tree's own comparisons ----
.org 0x0a79d8

; ---- 0x8086_8001's read leaf: the first cell, index 0 ----
L_0a79d8:
        LSU   st [%r36],%zero ; sel=12
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r40,%zero,0x0022eddc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the array's base, 0x8086_8001's cell
        imm32 0x0022eddc
        ;;
        ALU0  or %r41,%zero,%zero                    ; index 0
        BRU   call 0x0a6b10 {t=4}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r0,%zero,%zero
        ALU0  or %r2,%r40,%zero
        BRU   br 0x0a76b8 {t=4}
        cmit
        ;;

; ---- 0x0a7a00-0x0a7b50 omitted: the LongRun read gate and the leaves between the two ----
.org 0x0a7b50

; ---- 0x8086_8003's read leaf, carrying the pair the comparisons above picked ----
L_0a7b50:
        LSU   st [%r34],%zero ; sel=12               ; a cell cleared before the read, addressed from the read tree
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        ALU0  addil %r40,%zero,0x0022ede4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell the first comparison above picked
        imm32 0x0022ede4
        ;;
        ALU0  ori %r41,%zero,2                       ; and the index that went with it
        BRU   call 0x0a6b10 {t=4}                    ; the read counterpart of the entry shared-write.asm holds
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r0,%zero,%zero
        ALU0  or %r2,%r40,%zero                      ; the answer reaches the guest in EDX
        BRU   br 0x0a76b8 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
