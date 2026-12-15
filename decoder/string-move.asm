; Copies one byte between two guest segments and advances both indices
;
; CMS 4.5.2, 0x10e0c8-0x10e148.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x10e0c8-0x10e148 --dialect listing --out decoder/string-move.asm
;     python3 tools/cms-asm build decoder/string-move.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `MOVSB` dispatches here. The source takes the active data segment's base and the destination
; the ES base, so the two addresses agree only where the guest has DS equal to ES. The step both
; indices advance by is `%r22`, and nothing in this window sets it.

.dialect listing
.org 0x10e0c8

; ---- the test on entry, and where it leaves ----
        ALU1  andi_2.c %sink,%r29,3                  ; two bits of %r29; the branch below leaves on one outcome
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x10df68 {t=5}
        ;;

; ---- the word sr0 takes before the load ----
        ALU1  shli %r38,%r26,14
        ALU0  ori %r41,%zero,7
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000110000 %r31,%r41,%r26  {op=0x030}
        ALU0  oril %r39,%r38,0x04300000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the load's selector word
        imm32 0x04300000
        ;;
        ALU1  wrsr3 sr0,%r39  {op=0x1e8}  {w=3}  {t=2}  ; sr0, set for the load
        ALU0  nop  {op=0x148}
        ;;

; ---- the source address, and the byte ----
        ALU1  add %r32,%r6,%r25                      ; the source index plus the active data segment's base
        ALU0  nop  {op=0x148}
        ;;
        ALU0  oril %r46,%zero,0x08300000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and the store's selector word
        imm32 0x08300000
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  111000000.w0 %r0,%r6,%r0  {op=0x1c0}   ; nine opcode bits where a name would be: this encoding has none
        ;;
        LSU   ld_2.b %r28,[%r32] ; sel=48  {op=0x040}  ; a guest load; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;

; ---- sr0 again, and the destination ----
        ALU1  wrsr3 sr0,%r46  {op=0x1e8}  {w=3}  {t=2}  ; and for the store
        ALU0  nop  {op=0x148}
        ;;
        ALU1  add %r33,%r7,%r10                      ; the destination index plus the ES base
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st.b [%r33],%r28 ; sel=56  {op=0x044}  ; and a guest store
        ALU1  add %r6,%r6,%r22                       ; both indices advanced by the same step
        ALU0  111000000.w0 %r0,%r7,%r0  {op=0x1c0}
        imm32 0x00000000
        ;;
        ALU0  add %r7,%r7,%r22
        BRU   br 0x114700 {t=4}                      ; back to the dispatch loop
        ;;
