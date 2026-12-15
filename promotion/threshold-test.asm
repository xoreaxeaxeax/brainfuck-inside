; Folds a branch target into a 32 KB array, increments that target's byte and compares it to a threshold
;
; CMS 4.5.2, 0x101050-0x1010f8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x101050-0x1010f8 --dialect listing --out promotion/threshold-test.asm
;     python3 tools/cms-asm build promotion/threshold-test.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The count array and the threshold byte both sit in CMS's private memory, and the threshold's
; address is formed from `%zero` rather than from the fold, so one byte governs every target the
; array counts. Promotion needs the incremented count to equal that byte, and the six-bit mask
; holds the increment at 64, so no threshold above 64 is ever equaled. What the two bits above
; the count carry is not established here.

.dialect listing
.org 0x101050

; ---- the fold, down to 15 bits ----
        ALU1  shli %r45,%r40,17                      ; the target value, shifted left 17
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  add %r60,%r40,%r45                     ; added to itself unshifted
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r59,%r60,17                      ; and the sum back down: 15 bits of index
        ALU0  nop  {op=0x148}
        ;;

; ---- the array, and the threshold's own address ----
        ALU0  addil %r40,%r59,0x00263980  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the 32 KB count array, at that index
        imm32 0x00263980
        ;;
        ALU0  addil %r41,%zero,0x00191f58  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the threshold byte's address
        imm32 0x00191f58
        ;;

; ---- the count, masked and incremented ----
        LSU   ld.b %r43,[%r40] ; sel=4  {op=0x050}   ; this target's count; sel= names the address space this access touches
        ALU1  or %r38,%zero,%zero
        ;;
        LSU   ld.b %r38,[%r41] ; sel=4  {op=0x050}   ; and the threshold
        ALU1  andi %r42,%r43,63                      ; six bits, so the count cannot pass 63
        ;;
        ALU1  addi %r44,%r42,1                       ; incremented
        ALU0  sub %sink,%r61,%zero
        ;;

; ---- and compared ----
        ALU0  sub %sink,%r44,%r38                    ; against the threshold
        BRU   br.ne 0x100f70 {t=5}
        ;;
        ALU1  sel.c1 %r45,%r38,1  {op=0x19b}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  sub %sink,%r45,%zero
        BRU   br.b L_1010d0 {t=5}
        ;;
        ALU0  or %r40,%r46,%zero
        BRU   br.ne 0x100fc0 {t=5}
        ;;
L_1010b0:
        ALU0  nop  {op=0x148}
        BRU   br 0x114720 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_1010b8:
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   probe_x86_2.b %sink,[%r38] ; sel=48  {op=0x018}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br L_1010b0 {t=4}
        cmit
        ;;
L_1010d0:

; ---- the clamp, and the two bits the byte keeps ----
        ALU1  subi %sink,%r44,63                     ; the incremented count against 63
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sel.c3 %r42,%r44,63  {op=0x1bb}        ; 63 in its place when it is higher, so the count clamps
        ALU0  and_f1 %r41,%r43,{lo8=0xc0}            ; the top two bits of the byte that was read
        ;;
        ALU1  or.b %r39,%r41,%r42  {op=0x138}        ; put back under the clamped count
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r40],%r39 ; sel=12  {op=0x044}  ; and written to the cell the count came from
        ALU1  nop  {op=0x148}
        ;;
