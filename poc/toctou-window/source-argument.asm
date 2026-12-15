; Passes zero as the programmer's source-space argument at the update path's call and one at the other
;
; CMS 4.4.0#3, 0x0aca40-0x0aca78, 0x0aeb58-0x0aeb80.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aca40-0x0aca78 --dialect listing --out poc/toctou-window/source-argument-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aeb58-0x0aeb80 --dialect listing --out poc/toctou-window/source-argument-2.asm
;     python3 tools/cms-asm build poc/toctou-window/source-argument.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Both calls reach the flash page programmer at 0x0ac0c0, whose test on `%r40` chooses between a
; read of CMS's private memory and a read of the guest's; `vulnerabilities/source-read.asm` holds
; that test and the two loads. Nothing in this image branches to either call site, so each is
; reached by falling through from the group that sets `%r40`, and nothing between a setting and its
; call writes that register. The two sites stand in different routines, which begin at 0x0ac9d0 and
; 0x0ae8d0.

.dialect listing
.org 0x0aca40

; ---- the update path's call ----
        LSU   ld %r36,[%r1] ; sel=20  {t=4}          ; selector 20 is CMS's private memory; sel= names the address space this access touches
        ALU1  or %r41,%r1,%zero
        ALU0  or %r40,%zero,%zero                    ; zero sends the programmer to guest memory
        imm32 0x14b00000
        cmit2
        ;;                                           ; end of the group
        LSU   ld %r0,[%r0] ; sel=20  {t=4}
        ALU1  sub %sink,%r35,%r36
        ALU0  add %r2,%r11,%r36
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  sel.c3 %r14,%r14,%r2  {op=0x1b8}
        ALU0  andi.c %sink,%r0,1
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  or %r42,%r11,%zero
        BRU   br.eq 0x0acac0 {t=7}
        cmit
        ;;
        ALU0  or %r43,%r14,%zero
        BRU   call 0x0ac0c0 {t=4}                    ; the flash page programmer
        cmit
        ;;

; ---- 0x0aca78-0x0aeb58 omitted: code unrelated to this argument ----
.org 0x0aeb58

; ---- the persistent-translation and erase path's call ----
        LSU   ld %r0,[%r0] ; sel=20
        ALU1  ori %r40,%zero,1                       ; one keeps the programmer in CMS's private memory
        cmit
        ;;
        ALU1  add %r43,%r14,%r11
        ALU0  andi.c %sink,%r0,1
        cmit
        ;;
        ALU0  or %r41,%r13,%zero
        BRU   br.eq 0x0aeb80 {t=7}
        cmit
        ;;
        ALU0  or %r42,%r14,%zero
        BRU   call 0x0ac0c0 {t=4}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0aead0 {t=4}
        cmit
        ;;
