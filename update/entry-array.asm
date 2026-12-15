; Loads a pointer out of an array entry and stores to five offsets of what it points at
;
; CMS 4.5.2, 0x13dc10-0x13dc98, 0x13ddb0-0x13de00.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x13dc10-0x13dc98 --dialect listing --out update/entry-array-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x13ddb0-0x13de00 --dialect listing --out update/entry-array-2.asm
;     python3 tools/cms-asm build update/entry-array.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x00207840 is the array the chapter's table names 90,048 bytes past the arena limit, and the
; word at offset 0 of an entry is a pointer, so every address the second piece writes to lies
; outside the array, in whatever that pointer reaches. Exactly five of this image's 15,012 live
; store operations take their address from the load at 0x13dc80, at offsets 0, 32, 33, 47 and
; 64. Thirteen of the second piece's twenty words are byte-identical to 0x136230-0x136280 of
; CMS 4.4.1, where the same code indexes 0x001ffe40; the seven that differ are four `nop`
; encodings, a branch target and the two slot words of an unrelated counter. These operations
; show what CMS writes through an entry; which entry an outside writer could make the load at
; 0x13dc80 read is not among them.

; one line per slot, each the disassembler's own text for that operation;
; `cms-asm build` needs no image
.dialect listing
.org 0x13dc10

; ---- the index, and the entry it picks ----
L_13dc10:
        LSU   ldi %r40,[sel20:154]  {t=4}            ; the cell the fourth group writes back one higher
        ALU1  nop  {op=0x148}
        ALU0  addil %r59,%zero,0x00208840  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00208840
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  addi %r1,%r40,1
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  subil_2.c %sink,%r1,0x000000ff  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000000ff
        cmit
        ;;
        LSU   sti [sel28:154],%r1  {t=4}
        ALU1  addi %r58,%r40,-1                      ; the index
        ALU0  nop  {op=0x148}
        BRU   br.gt.s 0x13bf50 {t=7}
        cmit
        cmit2
        ;;
        LSU   ld %r0,[%r59] ; sel=20  {t=4}          ; sel= names the address space this access touches
        ALU1  shli %r13,%r58,4                       ; sixteen bytes to an entry
        ALU0  addil %r60,%zero,0x001fede4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001fede4
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r58,%r0                 ; the index against the word the previous group loaded
        ALU0  addil %r14,%r13,0x00207840  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the array base
        imm32 0x00207840
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index8 %r16,%r20,%r60
        ALU0  or %r15,%r58,%zero
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r19,%r59,%zero
        ALU0  or %r17,%zero,%zero
        BRU   br.lt.s 0x13d670 {t=7}
        cmit
        cmit2
        ;;

; ---- the entry's first word, and the first dereference ----
L_13dc80:
        LSU   ld %r11,[%r14] ; sel=20                ; the entry's first word
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r24,%r11,4
        ALU0  or %r58,%zero,%zero
        cmit
        ;;
        LSU   ld.b %r58,[%r11] ; sel=20  {op=0x050}  ; and the first byte that word points at
        ALU1  or %r2,%r24,%zero
        cmit
        ;;

; ---- 0x13dc98-0x13ddb0 omitted: equality tests on the byte read at offset 0, and a word copied between two entries of this same array ----
.org 0x13ddb0

; ---- five stores through that word ----
L_13ddb0:
        ALU1  addi %r8,%r11,47
        ALU0  or_f1 %r5,%zero,{lo8=0xc0}             ; 0xc0, written by three of the five
        cmit
        ;;
        ALU1  addi %r7,%r11,32
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st.b [%r8],%r5 ; sel=28  {op=0x044}
        ALU1  addi %r6,%r11,33
        cmit
        ;;
        LSU   st.b [%r7],%r5 ; sel=28  {op=0x044}
        ALU1  or_f1 %r4,%zero,{lo8=0x33}             ; 0x33, written at offset 0
        cmit
        ;;
        LSU   st.b [%r6],%r5 ; sel=28  {op=0x044}
        ALU1  addi %r3,%r11,64
        cmit
        ;;
        LSU   ldi %r1,[sel20:142]
        ALU1  add %r2,%zero,{lo8=0xff}  {op=0x102}   ; 0xff, the halfword written at offset 64
        cmit
        ;;
        LSU   st.b [%r11],%r4 ; sel=28  {op=0x044}
        ALU1  addi %r0,%r1,1
        cmit
        ;;
        LSU   st.h [%r3],%r2 ; sel=28  {op=0x044}
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   sti [sel28:142],%r0  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x13d670 {t=4}
        cmit
        cmit2
        ;;
