; Patches module 0's vector-9 slot with one of four refill handlers on CMS 4.4.0#3
;
; CMS 4.4.0#3, 0x123890-0x1238f8, 0x1239b8-0x123a10, 0x123a68-0x123ad0.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123890-0x1238f8 --dialect listing --out paging/vector-select-4403-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x1239b8-0x123a10 --dialect listing --out paging/vector-select-4403-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x123a68-0x123ad0 --dialect listing --out paging/vector-select-4403-3.asm
;     python3 tools/cms-asm build paging/vector-select-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; What `vector-select-entry.asm`, `vector-select-a.asm` and `vector-select-b.asm` show on 4.5.2,
; from the same entry offsets 0x0, 0x128 and 0x1d8. The four handlers this build chooses between
; are the module-space address 0x04001e00 and 0x0011ccd8 for paging on, and 0x0011c970 and
; 0x0011cab0 for paging off, against 0x04001e10, 0x00120178, 0x0011fe10 and 0x0011ff50 there. The
; cells the entry rewrites are 151 and 154 of the space read at selector 5, two above 4.5.2's 149
; and 152, and the remap flag goes to 0x00217730 against that build's 0x0021f574. The slot the
; chosen handler is written into is module-space 0x04000098 on both builds: module 0 starts at
; 0x17deb0 here, so the wrapping add reaches 0x0017df48, and the second store's address is
; 0x001823e8.

.dialect listing

.org 0x123890
L_123890:

; ---- the cell's new value, from its prior value and bit 20 ----
        LSU   ldi %r60,[sel5:151]                    ; the cell's own prior value
        ALU1  sub %sink,%r40,%zero                   ; the condition the select below reads
        ALU0  oril %r58,%zero,0x00100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20
        imm32 0x00100000
        ;;                                           ; end of the group
        ALU1  sel.c2 %r42,%zero,%r58                 ; bit 20, or nothing
        ALU0  or %r39,%r42,%zero                     ; CR3, read before that select takes effect
        ;;
        ALU1  rdsr3 %r40,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  100010000 %r45,%r60,%r58  {op=0x110}   ; the prior value against bit 20
        ;;
        ALU1  or %r41,%r45,%r42                      ; the cell's new value
        ALU0  sub %sink,%r41,%zero                   ; CR0.PG as it arrived, which the last branch reads
        ;;

; ---- bit 12 of sr55, and the two cells ----
        ALU0  andil %r38,%r40,0x00001000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 12 of sr55
        imm32 0x00001000
        ;;
        LSU   sti [sel13:151],%r41                   ; selector 13 is 5's store side
        ALU1  000100000 %r31,%r38,%zero  {op=0x020}  ; traps where bit 12 is set
        ALU0  andil %r40,%r41,0xfffff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the new value, low twelve bits cleared
        imm32 0xfffff000
        ;;
        ALU0  addil %r59,%zero,0x00217730  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; where the remap flag goes
        imm32 0x00217730
        ;;
        LSU   sti [sel13:154],%r40
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- the remap flag ----
        LSU   st [%r59],%r44 ; sel=12                ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- and the branch on CR0.PG ----
        ALU0  and %r38,%r39,%r40                     ; not the condition the branch beside it reads
        BRU   br.eq 0x1239e0 {t=5}                   ; CR0.PG clear: the paging-off block below
        ;;

; ---- 0x1238f8-0x1239b8 omitted: the argument checks between the entry and the two blocks ----

.org 0x1239b8
L_1239b8:

; ---- paging on: the module-space handler, or the one for the remap ----
        ALU0  addil %r38,%zero,0x04001e00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; module 0 slot 960
        imm32 0x04001e00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r44,%zero                   ; the remap flag the entry stored
        ALU0  addil %r39,%zero,0x0011ccd8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the handler for the remap, which refill-sites-4403.asm walks
        imm32 0x0011ccd8
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r38,%r39                  ; the chosen handler, which the store below shifts
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x123a68 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- paging off: the same choice over two others ----
L_1239e0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r38,%zero,0x0011c970  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; what the slot already holds before any patch
        imm32 0x0011c970
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r44,%zero
        ALU0  addil %r39,%zero,0x0011cab0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0011cab0
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r38,%r39
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x123a68 {t=4}
        cmit
        ;;

; ---- 0x123a10-0x123a68 omitted: a third block, which reaches the same store ----

.org 0x123a68
L_123a68:

; ---- the slot's address, as two immediates that wrap ----
        ALU0  addil %r42,%zero,0x04000098  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x04000098
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r41,%r40,3                       ; the chosen handler, shifted right 3
        ALU0  addil %r45,%r42,0xfc17deb0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x04000098 plus this wraps to 0x0017df48
        imm32 0xfc17deb0
        ;;
        ALU0  addil %r59,%zero,0x001823e8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001823e8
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
        BRU   br.eq 0x130470 {t=5}                   ; equal: past both stores
        ;;

; ---- and the two stores ----
        LSU   st [%r45],%r40 ; sel=12
        ALU1  shri %r38,%r42,3
        ALU0  andil %r36,%r39,0x00008000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00008000
        ;;
        LSU   st [%r59],%r40 ; sel=12                ; and the same word to 0x001823e8
        ALU1  wrsr1 sr49,%zero  {op=0x0e8}  {w=3}  {t=2}
        ALU0  andil %r37,%r38,0x000001ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000001ff
        ;;
