; Adds the guest's CS base to its EIP and increments one byte of a 32 KB firmware array
;
; CMS 4.5.2, 0x101040-0x1010f8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x101040-0x1010f8 --dialect listing --out decoder/branch-counter.asm
;     python3 tools/cms-asm build decoder/branch-counter.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r8` is the guest's EIP and `%r11` the CS base, so an x86 branch sets both terms of the first
; sum. What index the array is read at is UNKNOWN: a call stands between that sum and the fold, and
; disassembling the callee that call names is what would settle it. The fold reads bits 0-14 and
; 17-31 of whatever it is given, so two values that differ only in bits 15 and 16 count one cell.
; The half of the window that skips the count discards the byte it reads, so what `0x018` does
; besides the access is UNKNOWN; running it against a mapped and an unmapped guest page would
; settle it.

.dialect listing
.org 0x101040

; ---- the branch target's linear address, and the call that takes it ----
        ALU0  add %r38,%r11,%r8                      ; %r8 arrives from the EIP cursor in %r24, at 0x100ff8 above the window
        BRU   br.eq L_1010b8 {t=5}                   ; the only branch into L_1010b8, taken on the %r40-against-zero compare at 0x101030 above
        ;;                                           ; end of the group
        ALU0  or %r40,%r38,%zero                     ; the sum into the call's first argument register, as at the dispatch loop's own call at 0x114720
        BRU   op         {word=0x82800143}           ; call.m module=0,slot=323,b0  ; slot 323 is 0x186db8, eight bytes a slot from the table at 0x1863a0
        ;;

; ---- 32 bits folded into 15 ----
        ALU1  shli %r45,%r40,17                      ; the input is %r40 as the call left it, which is UNKNOWN
        ALU0  nop  {op=0x148}
        ;;
        ALU1  add %r60,%r40,%r45                     ; x + (x<<17), whose top 15 bits are (x>>17) + (x & 0x7fff)
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shri %r59,%r60,17                      ; those 15 bits are the index, which therefore cannot leave the array
        ALU0  nop  {op=0x148}
        ;;

; ---- the array's base, and one address the index does not reach ----
        ALU0  addil %r40,%r59,0x00263980  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x00263980 is the array's base, so the folded index is all that moves this address
        imm32 0x00263980
        ;;
        ALU0  addil %r41,%zero,0x00191f58  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x00191f58 is one byte, reached from %zero and never from the index
        imm32 0x00191f58
        ;;

; ---- the byte at that index ----
        LSU   ld.b %r43,[%r40] ; sel=4  {op=0x050}   ; space 4 is CMS's own memory; sel= names the address space this access touches
        ALU1  or %r38,%zero,%zero                    ; the sum's register, cleared on this path and left alone on the other
        ;;
        LSU   ld.b %r38,[%r41] ; sel=4  {op=0x050}
        ALU1  andi %r42,%r43,63
        ;;
        ALU1  addi %r44,%r42,1
        ALU0  sub %sink,%r61,%zero
        ;;

; ---- the compare, and the exits ----
        ALU0  sub %sink,%r44,%r38
        BRU   br.ne 0x100f70 {t=5}                   ; 0x100f70 reloads %r40 from local data, so this exit carries no cell address
        ;;
        ALU1  sel.c1 %r45,%r38,1  {op=0x19b}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  sub %sink,%r45,%zero
        BRU   br.b L_1010d0 {t=5}                    ; the only branch to L_1010d0 in the image, so the store below has one path
        ;;
        ALU0  or %r40,%r46,%zero                     ; %r46 is the old fetch address XOR'd with the new one, from 0x101030 above the window
        BRU   br.ne 0x100fc0 {t=5}                   ; 0x100fc0 shifts that value right 12 and branches into the translation manager
        ;;
L_1010b0:

; ---- the join back into the dispatch loop, also entered from 0x101100 below ----
        ALU0  nop  {op=0x148}
        BRU   br 0x114720 {t=4}                      ; back into the dispatch loop, past the entry at 0x114700 that handlers return to
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_1010b8:

; ---- the path that touches the target instead of counting it ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   probe_x86_2.b %sink,[%r38] ; sel=48  {op=0x018}  ; selector 48 is guest memory through the x86 TLB, at the sum %r38 still holds here
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br L_1010b0 {t=4}
        cmit
        ;;
L_1010d0:

; ---- the one path that writes the cell ----
        ALU1  subi %sink,%r44,63
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sel.c3 %r42,%r44,63  {op=0x1bb}
        ALU0  and_f1 %r41,%r43,{lo8=0xc0}
        ;;
        ALU1  or.b %r39,%r41,%r42  {op=0x138}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r40],%r39 ; sel=12  {op=0x044}  ; selector 12 is the store direction of the load's own space, so this is that same cell
        ALU1  nop  {op=0x148}
        ;;
