; Translates a branch target's linear address, then counts the translation into the array the threshold byte governs
;
; CMS 4.5.2, 0x0ba298-0x0ba360.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ba298-0x0ba360 --dialect listing --out promotion/target-count.asm
;     python3 tools/cms-asm build promotion/target-count.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The array's base and the threshold byte's address are the two constants `threshold-test.asm`
; forms, and the steps between them are the ones that file carries, so a second site counts into
; the same array against the same byte. What this window folds is the translation of a linear
; address it forms itself, where the other site folds a register a call returns. The threshold is
; read at selector 20 here and at selector 4 there: both name CMS's private memory, and they differ
; in the bit the selector table in ../isa/README.md calls the gated store buffer, whose effect on a
; load this window does not settle. What the special-register bit above the fold gates is the
; operation beside the branch: it takes `%r44` against `%zero`, and base 0o04 traps when its two
; sources differ, so the trapping case is the one where the bit is set. Its destination field is
; 31, which is a vector and not a register, and what a part delivers at 31 is unread -- the plant
; that asked stopped the part. Whether a raise in `ALU0` leaves the type-5 branch beside it to
; complete is not established here.

.dialect listing
.org 0x0ba298
L_0ba298:

; ---- one bit of a special register, and the target's linear address ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  rdsr %r59,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  add %r43,%r11,%r8                      ; the CS base and the guest's EIP
        cmit
        ;;
        ALU1  sub %sink,%r61,%zero
        ALU0  andi %r44,%r59,8
        cmit
        ;;
        ALU0  000100000 %r31,%r44,%zero  {op=0x020}   ; traps when %r44 differs from %zero; the 31 is a vector field
        BRU   br.ne 0x0ba200 {t=5}
        cmit
        ;;

; ---- the translation, folded down to 15 bits ----
        LSU   xlate_x86 %r42,[%r43] ; sel=48         ; that sum resolved to its physical address; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  shli %r37,%r42,17                      ; the translation, shifted left 17
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  add %r38,%r42,%r37                     ; added to itself unshifted
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  shri %r36,%r38,17                      ; and the sum back down: 15 bits of index
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the array, and the threshold's own address ----
        ALU0  addil %r39,%r36,0x00263980  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the 32 KB count array, at that index
        imm32 0x00263980
        cmit
        ;;
        ALU0  addil %r41,%zero,0x00191f58  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the threshold byte's address
        imm32 0x00191f58
        cmit
        ;;

; ---- the count, masked and incremented ----
        LSU   ld.b %r46,[%r39] ; sel=4  {op=0x050}   ; this target's count
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r37,[%r41] ; sel=20  {op=0x050}  ; and the threshold
        ALU1  andi %r60,%r46,63                      ; six bits, so the count cannot pass 63
        cmit
        ;;
        ALU1  addi %r58,%r60,1                       ; incremented
        ALU0  zxtb %r35,%zero,%r37                   ; the threshold byte zero-extended into a full register
        cmit
        ;;

; ---- and compared ----
        ALU1  ori %r34,%zero,1
        ALU0  sub %sink,%r58,%r35                    ; against the threshold
        cmit
        ;;
        ALU0  sub %sink,%r34,%zero
        BRU   br.b L_0ba320 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0ba200 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x114650 {t=4}
        cmit
        ;;
L_0ba320:

; ---- the clamp, and the two bits the byte keeps ----
        ALU1  subi %sink,%r58,63                     ; the incremented count against 63
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  sel.c3 %r37,%r58,63  {op=0x1bb}        ; 63 in its place when it is higher, so the count clamps
        ALU0  and_f1 %r36,%r46,{lo8=0xc0}            ; the top two bits of the byte that was read
        cmit
        ;;
        ALU1  or.b %r35,%r36,%r37  {op=0x138}        ; put back under the clamped count
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st.b [%r39],%r35 ; sel=12  {op=0x044}  ; and written to the cell the count came from
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub %sink,%zero,%zero
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0ba200 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x114650 {t=4}
        cmit
        ;;
