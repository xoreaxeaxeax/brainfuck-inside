; Copies the record stream out of flash and returns unless its first word is the magic
;
; CMS 4.4.0#3, 0x0ab8d0-0x0ab9e0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab8d0-0x0ab9e0 --dialect listing --out vulnerabilities/record-source.asm
;     python3 tools/cms-asm build vulnerabilities/record-source.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The copy's source address is a field of CMS's own state block and not an argument, so nothing a
; caller passes in selects it; selector 17 is the flash and ROM window, which makes the arriving
; words per-part firmware data. The loop's limit comes from an immediate and nothing in the stream
; changes it, so the copy is 512 bytes whatever the stream holds, and it ends at 0x1c51e4 where
; the descriptor slots begin. Five of the six slots are cleared on the way in, at a 16-byte
; stride; the sixth at 0x1c5234 is the erase gate, and no store in this window reaches it.

.dialect listing
.org 0x0ab8d0
L_0ab8d0:

; ---- the five slots cleared, and the pointer in CMS state ----
        LSU   ldi %r8,[sel20:162]  {t=4}             ; the state block the pointer below is read out of
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r4,%zero,0x001c51e4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; descriptor slot 0
        imm32 0x001c51e4
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r5,%r4,16                        ; slot 1
        ALU0  addil %r0,%r8,0x00000434  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the state field holding the stream's flash address
        imm32 0x00000434
        cmit2
        ;;
        LSU   st [%r4],%zero ; sel=28                ; sel= names the address space this access touches
        ALU1  addi %r1,%r4,32                        ; slot 2
        cmit
        ;;
        LSU   st [%r5],%zero ; sel=28
        ALU1  addi %r3,%r4,64                        ; slot 4, the highest one cleared
        cmit
        ;;
        LSU   st [%r1],%zero ; sel=28  {t=4}
        ALU1  addi %r6,%r0,8                         ; eight above that field, the value published below
        ALU0  addil %r7,%zero,0x0018abfc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018abfc
        cmit2
        ;;
        LSU   st [%r3],%zero ; sel=28  {t=4}
        ALU1  addi %r2,%r4,48                        ; slot 3
        ALU0  011001011 %r36,%zero,0x80  {op=0x0cb}  ; 128 words, the length of the copy below
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r7],%r6 ; sel=28  {t=4}           ; into 0x18abfc, which nothing in this window reads back
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r59,%zero,0x001c4fe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the destination, 512 bytes below the slot array
        imm32 0x001c4fe4
        cmit2
        ;;
        LSU   st [%r2],%zero ; sel=28
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld %r35,[%r0] ; sel=20                 ; the flash address the copy below reads from
        ALU1  or %r39,%zero,%zero                    ; the word counter, starting at zero
        cmit
        ;;
L_0ab940:

; ---- 512 bytes out of the flash window ----
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld_2 %r60,[%r35] ; sel=17              ; selector 17 is the flash and ROM window
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r39,%r39,1
        ALU0  addil %r3,%zero,0x001c4fe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the destination's base again, for the two reads below
        imm32 0x001c4fe4
        cmit2
        ;;
        LSU   st [%r59],%r60 ; sel=28  {t=4}
        ALU1  addi %r5,%r3,4                         ; the second copied word's address
        ALU0  sub_2.c %sink,%r39,%r36                ; the counter against 128, with only the condition kept
        imm32 0x14b00000
        cmit2
        ;;
        LSU   ld %r6,[%r3] ; sel=20  {t=4}           ; the first copied word, which the compare below tests
        ALU1  addi %r59,%r59,4
        ALU0  addi %r35,%r35,4
        BRU   br.b L_0ab940 {t=7}                    ; a counter still below 128 goes round again
        cmit
        cmit2
        ;;

; ---- the magic, and the stream's two ends ----
        LSU   ld %r4,[%r5] ; sel=20  {t=4}           ; the second copied word, an offset into the block
        ALU1  scaled_index %r34,%r36,%r3             ; the end of the copied block, which the walk stops at
        ALU0  subil %sink,%r6,0xa9876543  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the magic
        imm32 0xa9876543
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  andi %r2,%r4,-4                        ; that offset to a four-byte boundary
        ALU0  or %r40,%zero,%zero                    ; zero returned on a mismatch
        BRU   br.ne 0x000000 {t=1}                   ; ret.ne  ; a first word that is not the magic leaves here
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r1,%zero,1
        ALU0  addil %r38,%r2,0x001c4fe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the first record, that offset from the block's base
        imm32 0x001c4fe4
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r38,%r34                ; the first record against the block's end
        ALU0  addil %r60,%zero,0x0018abf0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0018abf0
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%zero,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb 0x000000 {t=3}                   ; ret.nb  ; a stream starting at or past its own end leaves here
        cmit
        cmit2
        ;;
        LSU   st [%r60],%r1 ; sel=28                 ; one into 0x18abf0, written only where the magic matched
        ALU1  or %r0,%r38,%zero                      ; the first record, which the walk takes as its cursor
        cmit
        ;;
L_0ab9d8:

; ---- the walk's loop head, which every record returns to ----
        ALU1  or %r60,%zero,%zero
        ALU0  addi %r38,%r0,16                       ; sixteen past the record, where its entries start
        cmit
        ;;
