; Picks one cell of the CPUID leaf 0 record per register number and stores the guest word there
;
; CMS 4.4.0#3, 0x0a6e30-0x0a6e38, 0x0a6e98-0x0a6f20, 0x0a7280-0x0a72e8.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6e30-0x0a6e38 --dialect listing --out msr/vendor-cell-writes-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6e98-0x0a6f20 --dialect listing --out msr/vendor-cell-writes-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7280-0x0a72e8 --dialect listing --out msr/vendor-cell-writes-3.asm
;     python3 tools/cms-asm build msr/vendor-cell-writes.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Four numbers each leave a cell address in a register, and the leaf that number branches to stores
; `%r0` through it: 0x0018aaa4 for 0x8086_0001, whose leaf is the first piece and whose comparison
; group sits at 0x0a6d00-0x0a6d18 in `dispatch-write.asm`, then 0x0018aaac for 0x8086_0002, that
; address less four for
; 0x8086_0003, and 0x0018aab0 for 0x8086_0000. `dispatch-read.asm` reads 0x0018aaac as the EDX word
; of `CPUID` leaf 0's record in the basic-leaf table at 0x0018aaa0 and `dispatch-leaves.asm` reads
; 0x0018aaa4 as its EBX word, so the four stores land in that record and nowhere else. `%r0` is
; the register the guest reads as EAX. Beside each store sits base 0o04 with 13 in its destination
; field, which traps when its two sources differ and leaves the register alone when they agree,
; measured on a part in the ALU0 slot, so a non-zero EDX raises `#GP` instead of storing. Two blocks
; kept in the middle of the second piece reach a static slot through `sti` rather than a cell, and
; which numbers reach them is decided above this window.

.dialect listing
.org 0x0a6e30

; ---- the cell for 0x8086_0001, leaf 0's EBX word ----
L_0a6e30:
        LSU   st [%r35],%r0 ; sel=12                 ; sel= names the address space this access touches
        ALU1  000100000 %r13,%r2,%zero  {op=0x020}   ; traps when the guest's EDX differs from %zero; 13 is x86's #GP vector
        ;;                                           ; end of the group

; ---- 0x0a6e38-0x0a6e98 omitted: the epilogue this leaf falls into, and two unrelated comparison groups ----
.org 0x0a6e98

; ---- the cell for 0x8086_0002, and the one four bytes below it ----
        ALU0  subil %sink,%r1,0x80860002  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80860002
        ;;                                           ; end of the group
        ALU0  addil %r34,%zero,0x0018aaac  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; leaf 0's EDX word
        imm32 0x0018aaac
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7280 {t=5}
        ;;
        ALU0  subil %sink,%r1,0x80860003  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80860003
        ;;
        ALU0  addi %r38,%r34,-4                      ; leaf 0's ECX word, formed from the one above it
        BRU   br.eq 0x0a7298 {t=5}
        ;;
        ALU1  000101000 %r13,%zero,%zero  {op=0x028}  ; always raises, since its two sources agree
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- two numbers that reach a static slot instead ----
L_0a6ec8:
        LSU   ld %r34,[%r36] ; sel=4                 ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   sti [sel29:51],%r0                     ; a static slot, not a cell of the record
        ALU1  000101000 %r13,%r34,%zero  {op=0x028}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_0a6ee0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  subil %sink,%r1,0x00000176  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000176
        ;;
        ALU0  addil %r34,%zero,0x0018ac60  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018ac60
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a72b8 {t=5}
        ;;

; ---- the cell for 0x8086_0000 ----
        ALU0  subil %sink,%r1,0x80860000  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80860000
        ;;
        ALU0  addil %r35,%zero,0x0018aab0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the family, model and stepping word
        imm32 0x0018aab0
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a72d0 {t=5}
        ;;
        ALU1  000101000 %r13,%zero,%zero  {op=0x028}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- 0x0a6f20-0x0a7280 omitted: the comparison groups for the numbers above these ----
.org 0x0a7280

; ---- the three stores ----
L_0a7280:
        LSU   st [%r34],%r0 ; sel=12                 ; the guest's EAX into the cell the comparison group chose
        ALU1  000100000 %r13,%r2,%zero  {op=0x020}   ; traps when the guest's EDX differs from %zero; 13 is x86's #GP vector
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        ;;
L_0a7298:
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r38],%r0 ; sel=12
        ALU1  000100000 %r13,%r2,%zero  {op=0x020}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        ;;
L_0a72b8:
        LSU   ld %r34,[%r34] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   sti [sel29:52],%r0                     ; the second static slot
        ALU1  000101000 %r13,%r34,%zero  {op=0x028}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        cmit
        ;;
L_0a72d0:
        LSU   st [%r35],%r0 ; sel=12
        ALU1  000100000 %r13,%r2,%zero  {op=0x020}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        ;;
