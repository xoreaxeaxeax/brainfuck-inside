; Reads the bytes to program from either CMS's own memory or the guest's, on an argument
;
; CMS 4.4.0#3, 0x0ac0c0-0x0ac1a0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ac0c0-0x0ac1a0 --dialect listing --out vulnerabilities/source-read.asm
;     python3 tools/cms-asm build vulnerabilities/source-read.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One argument decides which address space the bytes come from: the two loads carry the same address
; in `%r42` and reach CMS's own memory at selector 20 or the guest's at selector 48, guest memory
; through the x86 TLB. Nothing in this window writes `%r40` or `%r43`, and `%r42` moves only where
; the copy steps it four bytes, so the argument that chooses, the address and its bound all arrive
; from the caller. The bound test stands ahead of both loads and reads the same pair whichever
; selector is taken, so one limit applies to a CMS address and to a guest address alike. The word
; either load leaves in `%r60` is stored at selector 25, the store side of the ROM and flash space
; selector 17 reads, and the source and destination cursors step four bytes each before the loop
; returns to the bound test. The routine's own entry opens the window: it puts the same address
; against the same bound ahead of everything else, carries a conditional return in the group after
; that, reads the destination cursor `%r41` out of four past the pointer its caller passed, and
; forms `%r59` as `%r42` plus 0x200 and `%r58` as 0xfffffe00. So the run the loop closes on is 512
; bytes from wherever `%r42` starts, and `%r40`, `%r42` and `%r43` are the three the caller decides.

.dialect listing
.org 0x0ac0c0

; ---- the entry: the bound, and the two constants the copy runs on ----
L_0ac0c0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r0,%r41,4
        ALU0  oril %r39,%zero,0x00000200  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 512, the run the copy covers
        imm32 0x00000200
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r42,%r43                 ; the address against its bound, before either read
        ALU0  oril %r58,%zero,0xfffffe00  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and -512, which the group at 0x0ac140 adds
        imm32 0xfffffe00
        cmit2
        ;;
        LSU   ld %r41,[%r0] ; sel=20  {t=4}           ; the destination cursor, from four past the one the caller passed
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb 0x000000 {t=3}                   ; ret.nb
        cmit
        cmit2
        ;;
L_0ac0f0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  add %r59,%r42,%r39                      ; the source address plus 512, the limit the loop closes on
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  sub_2.c %sink,%r42,%r59
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb L_0ac140 {t=7}
        cmit
        ;;
L_0ac110:

; ---- the bound, then the two reads of one address ----
        ALU1  sub %sink,%r42,%r43                    ; the address against its bound
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  or %r60,%zero,%zero
        BRU   br.nb L_0ac178 {t=5}
        cmit
        ;;
        LSU   ld %r60,[%r42] ; sel=20                ; selector 20 is CMS's own memory; sel= names the address space this access touches
        ALU1  sub_2.c %sink,%r40,%zero               ; the argument that chooses
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne L_0ac178 {t=7}
        cmit
        ;;
        LSU   ld_2 %r60,[%r42] ; sel=48  {t=4}       ; selector 48 is guest memory through the x86 TLB
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br L_0ac178 {t=4}
        cmit
        cmit2
        ;;
L_0ac140:

; ---- a read 512 bytes below the destination cursor, then the bound test again ----
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  add %r60,%r41,%r58                     ; the destination cursor less 512
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld_2 %sink,[%r60] ; sel=17             ; the word read here is discarded
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  sub_2.c %sink,%r42,%r43
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.b L_0ac0f0 {t=7}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_0ac178:

; ---- the store, and the two cursors ----
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%r41],%r60 ; sel=25                ; the word either load left in %r60
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  addi %r42,%r42,4                       ; the source cursor steps
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  sub_2.c %sink,%r42,%r59
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  addi %r41,%r41,4                       ; the destination cursor steps
        BRU   br.b L_0ac110 {t=7}
        cmit
        ;;
