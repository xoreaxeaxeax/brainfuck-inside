; Shifts the chosen handler right three, keeps the stored word's top byte and writes it back
;
; CMS 4.5.2, 0x126f38-0x126fa0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x126f38-0x126fa0 --dialect listing --out paging/vector-select-b.asm
;     python3 tools/cms-asm build paging/vector-select-b.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r40` arrives from the two blocks at 0x126e88 and 0x126eb0, and nothing above the shift writes
; it. The byte carried over from what the slot holds leaves 24 bits under it, and at a shift of
; three those bits reach addresses below 0x8000000, which is what the module-space handler
; 0x04001e10 needs: its shifted form is 0x8003c2. The slot is read at selector 4 and written at
; 12, CMS's private memory and that space's store side, and what the second address 0x00189be8 is
; for is not established here.

.dialect listing
.org 0x126f38
L_126f38:

; ---- the slot's address, as two immediates that wrap ----
        ALU0  addil %r42,%zero,0x04000098  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x04000098
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r41,%r40,3                       ; the chosen handler, shifted right 3
        ALU0  addil %r45,%r42,0xfc1863a0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x04000098 plus this wraps to 0x00186438
        imm32 0xfc1863a0
        ;;
        ALU0  addil %r59,%zero,0x00189be8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00189be8
        ;;
        LSU   ld %r43,[%r45] ; sel=4                 ; the word the slot holds now
        ALU1  addi %r60,%r59,7
        ;;

; ---- the stored word's top byte, kept ----
        ALU0  andil %r58,%r43,0xff000000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xff000000
        ;;
        ALU1  shli %r39,%r42,3
        ALU0  or %r40,%r41,%r58                      ; the shifted address under that top byte
        ;;
        ALU1  andi %r43,%r60,-64
        ALU0  sub %sink,%r40,%r43                    ; against what was read: the %r43 written above it takes effect after this group
        ;;
        ALU0  andi %r41,%r59,-64
        BRU   br.eq 0x138090 {t=5}                   ; equal: past both stores
        ;;

; ---- and the two stores ----
        LSU   st [%r45],%r40 ; sel=12                ; sel= names the address space this access touches
        ALU1  shri %r38,%r42,3
        ALU0  andil %r36,%r39,0x00008000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00008000
        ;;
        LSU   st [%r59],%r40 ; sel=12                ; and the same word to 0x00189be8
        ALU1  wrsr1 sr49,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  andil %r37,%r38,0x000001ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000001ff
        ;;
