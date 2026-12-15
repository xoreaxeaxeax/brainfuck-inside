; Reads the slot an erase record wrote and tests it for zero at two sites
;
; CMS 4.4.0#3, 0x0ae970-0x0ae998, 0x0aec70-0x0aeca0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ae970-0x0ae998 --dialect listing --out poc/erase-descriptor/gate-read-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aec70-0x0aeca0 --dialect listing --out poc/erase-descriptor/gate-read-2.asm
;     python3 tools/cms-asm build poc/erase-descriptor/gate-read.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The slot at 0x1c5234 is the one a type-6 erase record claims, and `vulnerabilities/erase-gate.asm`
; holds the walk that writes it. Each range forms that address as a 32-bit immediate and reads the
; slot's first word at selector 20, so neither read takes its address from a caller. The first range
; forms the slot's +4 and +8 addresses and loads the +8 word in the group before its branch, and the
; second range loads the +4 word in the group its branch issues from, so in both the load runs
; whichever way the branch goes. The two ranges stand in different routines, which begin at 0x0ae8d0
; and 0x0aebc8.

.dialect listing
.org 0x0ae970

; ---- the first site: the slot's words, and the test on the first ----
        ALU0  addil %r44,%zero,0x001c5234  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the erase record's gate slot
        imm32 0x001c5234
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r37,%r44,8                       ; the slot's third word
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld %r38,[%r44] ; sel=20                ; selector 20 is CMS's private memory; sel= names the address space this access touches
        ALU1  addi %r35,%r44,4                       ; the slot's second word
        cmit
        ;;
        LSU   ld %r60,[%r37] ; sel=20
        ALU1  sub_2.c %sink,%r38,%zero
        cmit
        ;;
        ALU0  addi %r36,%r60,4
        BRU   br.eq 0x0aead8 {t=7}                   ; taken when that first word is zero
        cmit
        ;;

; ---- 0x0ae998-0x0aec70 omitted: the rest of the first routine, and the start of the second ----
.org 0x0aec70

; ---- the second site: the same slot, tested the same way ----
        ALU0  addil %r11,%zero,0x001c5234  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the same slot
        imm32 0x001c5234
        cmit
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld %r38,[%r11] ; sel=20
        ALU1  addi %r36,%r11,4                       ; the slot's second word
        cmit
        ;;
        ALU1  shli %r35,%r12,2
        ALU0  sub_2.c %sink,%r38,%zero
        cmit
        ;;
        LSU   ld %r34,[%r36] ; sel=20  {t=4}
        ALU1  sel_2.c2 %r13,%zero,%r13               ; the group above answers this select and the branch beside it
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0aed88 {t=7}
        cmit
        cmit2
        ;;
