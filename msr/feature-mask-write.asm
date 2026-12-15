; Ands the guest's mask into a feature word of three conditional bits and stores it as CPUID leaf 1's EDX
;
; CMS 4.4.0#3, 0x0a7138-0x0a7238.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7138-0x0a7238 --dialect listing --out msr/feature-mask-write.asm
;     python3 tools/cms-asm build msr/feature-mask-write.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r35` and `%r36` arrive holding 0x0018ac78 and 0x0018abe0 from the comparison group above this
; window, and `%r37` arrives holding the register the guest reads as EAX. That word is kept twice:
; once at 0x0018abe0 as it stands, and once as the mask anded into the word this leaf assembles.
; The assembled word starts as 0x00808137 or 0x0080813f, gains bits 11, 13 and 18 through a select
; each, and reaches 0x0018aabc. 0x0018aaa4 is leaf 0's EBX word and 0x0018aaac its EDX
; (`dispatch-leaves.asm`, `dispatch-read.asm`), which puts 0x0018aabc at the EDX of the next
; sixteen-byte record and 0x0018aab0, the cell `vendor-cell-writes.asm` stores the family word into,
; at that record's EAX. Every select reads a condition a compare over a cell left behind it, and the
; three cells those compares read are filled outside this window.

.dialect listing
.org 0x0a7138

; ---- the guest's word, kept at a cell of its own ----
L_0a7138:
        ALU1  000100000 %r13,%r2,%zero  {op=0x020}   ; traps when the guest's EDX differs from %zero; 13 is x86's #GP vector
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        LSU   st [%r36],%r37 ; sel=12                ; sel= names the address space this access touches; the guest's word kept at 0x0018abe0
        ALU1  or %r38,%r37,%zero
        ALU0  addil %r44,%zero,0x0018aabc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018aabc
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r39,%r35,-28
        ALU0  addi %r40,%r35,-32                     ; 0x0018ac58, whose contents decide the exit below
        imm32 0x14b00000
        ;;

; ---- the two base words, and the first masked store ----
        ALU0  oril %r41,%zero,0x00808137  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the base word without bit 3
        imm32 0x00808137
        ;;
        LSU   ld %r37,[%r35] ; sel=4
        ALU1  ori %r59,%zero,120
        ;;
        ALU1  and %r45,%r38,%r37                     ; the guest's mask over the word at 0x0018ac78
        ALU0  subi %sink,%r37,-1
        ;;
        LSU   ld %r43,[%r40] ; sel=4
        ALU1  sel.c2 %r58,%r59,%r44                  ; the first store's destination, 120 or 0x0018aabc
        ;;
        LSU   ld %r36,[%r39] ; sel=4
        ALU1  addi %r59,%r35,-24
        ALU0  addil %r35,%zero,0x0018aabc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018aabc
        ;;
        LSU   st [%r58],%r45 ; sel=12
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  oril %r42,%zero,0x0080813f  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the same word with bit 3 set
        imm32 0x0080813f
        ;;

; ---- the exit before any bit is set ----
        ALU0  sub %sink,%r43,%zero
        BRU   br.ne 0x0a6e48 {t=5}                   ; taken when the cell at 0x0018ac58 is non-zero
        ;;

; ---- three bits, each behind a select ----
        ALU1  sel.c2 %r34,%r41,%r42
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r58,[%r59] ; sel=4
        ALU1  sub %sink,%r36,%zero
        ALU0  oril %r37,%r34,0x00002000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 13
        imm32 0x00002000
        ;;
        ALU1  sel.c2 %r44,%r34,%r37
        ALU0  sub %sink,%r58,%zero
        ;;
        ALU0  oril %r45,%r44,0x00000800  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 11
        imm32 0x00000800
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r44,%r45
        ALU0  addil %r43,%zero,0x0022edd4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022edd4
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r41,%r40,0x00040000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 18
        imm32 0x00040000
        ;;
        LSU   ld %r42,[%r43] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- the mask again, and the leaf 1 cell ----
        ALU1  and %r39,%r41,%r38
        ALU0  sub %sink,%r42,%zero
        ;;
        ALU1  sel.c2 %r36,%r39,%r40
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and %r37,%r36,%r38
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sel.c2 %r34,%r36,%r37
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r35],%r34 ; sel=12                ; 0x0018aabc, the EDX word of the record above leaf 0's
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a6e48 {t=4}
        ;;
