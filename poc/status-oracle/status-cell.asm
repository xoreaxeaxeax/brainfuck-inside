; Stores the status code a failed gate sets into one cell, which the register read returns
;
; CMS 4.4.0#3, 0x0a7780-0x0a77e8, 0x0a7a70-0x0a7a80, 0x0aaea8-0x0aaec8.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7780-0x0a77e8 --dialect listing --out poc/status-oracle/status-cell-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7a70-0x0a7a80 --dialect listing --out poc/status-oracle/status-cell-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aaea8-0x0aaec8 --dialect listing --out poc/status-oracle/status-cell-3.asm
;     python3 tools/cms-asm build poc/status-oracle/status-cell.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One cell at 0x0018abe4 carries the status: a routine the gates' shared exit calls stores `%r40`
; into it, and the handler a read of register 0x8086_8000 reaches loads the same cell. `%r1` is
; the register number the guest put in ECX, and `%r40` arrives at the store from outside the third
; range, set by whichever gate refused. The branch that ends the first range is the only reference
; to the read in this image, so the register the load dereferences still holds the immediate the
; first range formed. Selector 4 and selector 28 both name CMS's private memory in the selector's
; low three bits, and differ in the direction bit and in the bit that marks a store as entering the
; gated store buffer.

.dialect listing
.org 0x0a7780

; ---- the cell's address, formed before the number is tested ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r1,%r41
        ALU0  addil %r36,%zero,0x0018abe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the status cell
        imm32 0x0018abe4
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r37,%r36,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a79d8 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  oril %r40,%zero,0x80860004  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80860004
        ;;
        ALU0  sub %sink,%r1,%r40
        BRU   br.nbe 0x0a7a00 {t=5}
        ;;
        LSU   ld %r34,[%r38] ; sel=4                 ; selector 4 is CMS's private memory; sel= names the address space this access touches
        ALU1  sel.c2 %r2,%zero,%r2
        ALU0  addil %r60,%zero,0x0018aaa8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018aaa8
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r0,%r34,%r0
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7758 {t=5}
        cmit
        ;;

; ---- the number 0x8086_8000, and the address its read loads from ----
        ALU0  or %r39,%r36,%zero                     ; the cell's address, into the register the read loads from
        BRU   br.b 0x0a7a60 {t=5}
        ;;
        ALU0  subil %sink,%r1,0x80868000  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868000
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7a70 {t=5}
        ;;

; ---- 0x0a77e8-0x0a7a70 omitted: the read handlers for the other register numbers ----
.org 0x0a7a70
L_0a7a70:

; ---- the read 0x8086_8000 returns ----
        LSU   ld %r0,[%r39] ; sel=4                  ; %r0 is the register the guest reads as EAX
        ALU1  or %r2,%r59,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a76b8 {t=4}
        cmit
        ;;

; ---- 0x0a7a80-0x0aaea8 omitted: code unrelated to this cell ----
.org 0x0aaea8
L_0aaea8:

; ---- the store the shared exit reaches ----
        ALU0  addil %r35,%zero,0x0018abe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the same cell
        imm32 0x0018abe4
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-16
        ALU0  addil %r34,%zero,0x001c5264  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001c5264
        cmit2
        ;;
        LSU   st [%r35],%r40 ; sel=28                ; the status code the gate that refused set
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
