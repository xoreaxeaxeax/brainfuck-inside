; Writes guest physical memory at one of five widths, each width choosing between two selectors
;
; CMS 4.5.2, 0x0e9550-0x0e95c0, 0x0e9680-0x0e96e0, 0x0e9770-0x0e97b0, 0x0e9870-0x0e98d0, 0x0e9960-0x0e99a0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9550-0x0e95c0 --dialect listing --out ice/write-primitive-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9680-0x0e96e0 --dialect listing --out ice/write-primitive-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9770-0x0e97b0 --dialect listing --out ice/write-primitive-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9870-0x0e98d0 --dialect listing --out ice/write-primitive-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9960-0x0e99a0 --dialect listing --out ice/write-primitive-5.asm
;     python3 tools/cms-asm build ice/write-primitive.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each width case is a pair of stores, one at selector 24 and one at selector 25, and two tests
; choose between them: the address against the limit in state cell 97, and bit 4 of the page's
; byte in the table based at cell 96, which is read at selector 4. Selector 24 needs both -- the
; address below the limit and the bit set -- and every other address is written at 25, so the five
; widths carry ten stores. Selector 25 reaches space 1, which ../isa/README.md's selector table
; gives as ROM and flash reads, and what a store into that space reaches is not established here.
; Nothing here writes `%r40` or `%r41`, so the address and the data both arrive from the caller and
; these two tests are all that constrains the address, while each pair's high half is `%r40` plus
; four and is gated on that address of its own. Those two cells are the ones
; `../paging/install-entry.asm` reads in the same build as the top of RAM and the byte-per-page
; map's base, and the byte it supplies above the top of RAM is 0x20, bit 5 alone, so what bit 4
; carries is not established here. The helpers sit one call below
; the `WritePhysMem` handler at `0x165c68`.

.dialect listing
.org 0x0e9550
L_0e9550:

; ---- the page's attribute byte, and the address against the limit ----
        LSU   ldi %r38,[sel21:96]                    ; the table's base, out of state cell 96
        ALU1  shri %r37,%r40,12                      ; the address's page number
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  add %r35,%r37,%r38                     ; the page's own byte in that table
        ALU0  nop  {op=0x148}                        ; a second encoding of the filler operation
        cmit
        ;;
        LSU   ldi %r39,[sel21:97]                    ; the limit, out of state cell 97
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  sub %sink,%r40,%r39                    ; the address against the limit
        cmit
        ;;
        ALU1  shr_f1 %r35,%r36,{lo8=0x04}            ; bit 4 of that byte down to bit 0
        ALU0  or %r60,%zero,%zero                    ; zero for the test the branch below lands on
        cmit
        ;;
        ALU0  andi_2.c %sink,%r35,1                  ; that bit alone, with only the condition kept
        BRU   br.nb L_0e95a0 {t=5}                   ; at or above the limit, which skips the attribute test
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0e95b0 {t=5}                   ; the bit set is the one case that reaches selector 24
        cmit
        ;;
L_0e9588:

; ---- the byte at selector 25, and the shared exit ----
        LSU   st.b [%r40],%r41 ; sel=25  {op=0x044}  ; selector 25 is the store side of the space the loads read at 17
        ALU1  nop  {op=0x148}
        cmit
        ;;
L_0e9590:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
L_0e95a0:
        ALU1  sub %sink,%r60,%zero                   ; %r60, zeroed by the tests above before they branch here
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0e9588 {t=5}                   ; an address at or above the limit is written at selector 25
        cmit
        ;;
L_0e95b0:

; ---- the byte at selector 24 ----
        LSU   st.b [%r40],%r41 ; sel=24  {op=0x044}  {t=4}  ; a byte into guest physical memory; selector 24 is that space's store side
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br L_0e9590 {t=4}                      ; the exit the selector-25 store falls into
        cmit
        cmit2
        ;;

; ---- 0x0e95c0-0x0e9680 omitted: the halfword helper's entry and its first two tests ----
.org 0x0e9680
L_0e9680:

; ---- the halfword at selector 25, and the high half's own pair of tests ----
        LSU   st_2.h [%r40],%r41 ; sel=25  {op=0x054}  ; the low half, where a failed test sends it
        ALU1  nop  {op=0x148}
        cmit
        ;;
L_0e9688:
        LSU   ldi %r42,[sel21:96]                    ; the same map base the entry read
        ALU1  addi %r43,%r40,4                       ; the high half's address
        cmit
        ;;
        LSU   ldi %r44,[sel21:97]                    ; and the same limit
        ALU1  shri %r39,%r43,12                      ; the high half's own page number
        cmit
        ;;
        ALU1  add %r37,%r39,%r42
        ALU0  sub %sink,%r43,%r44                    ; the high half against it, not the low
        cmit
        ;;
        ALU0  or %r60,%zero,%zero
        BRU   br.nb 0x0e9780 {t=5}
        cmit
        ;;
        LSU   ld.b %r38,[%r37] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  shr_f1 %r37,%r38,{lo8=0x04}
        ALU0  or %r35,%r43,%zero
        cmit
        ;;
        ALU1  or %r34,%r43,%zero
        ALU0  andi_2.c %sink,%r37,1
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0e97a0 {t=5}
        cmit
        ;;
L_0e96c8:
        LSU   001011100.h [%r34],%r41 ; sel=25  {op=0x05c}  ; and the high half there
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;

; ---- 0x0e96e0-0x0e9770 omitted: the groups that reach the two halfword paths ----
.org 0x0e9770
L_0e9770:

; ---- the halfword case, and its high half ----
        LSU   st_2.h [%r40],%r41 ; sel=24  {op=0x054}  {t=4}  ; 0x054 is the load's 0x050 with the store bit set
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0e9688 {t=4}                      ; the high half's own two tests
        cmit
        cmit2
        ;;
L_0e9780:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r34,%r40,4                       ; the high half's address: four above the low half's
        ALU0  nop  {op=0x148}
        imm32 0x00000000                             ; nothing in the group reads it
        cmit2
        ;;
        ALU1  or %r35,%r34,%zero                     ; the address the store below takes
        ALU0  sub %sink,%r60,%zero                   ; %r60, zeroed by those tests before they branch here
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0e96c8 {t=5}                   ; the high half at selector 25
        cmit
        ;;
L_0e97a0:
        LSU   001011100.h [%r35],%r41 ; sel=24  {op=0x05c}  {t=4}  ; nine opcode bits where a name would be: this encoding has none
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0e96d0 {t=4}                      ; the exit the selector-25 high half falls into
        cmit
        cmit2
        ;;

; ---- 0x0e97b0-0x0e9870 omitted: the word helper's entry and its first two tests ----
.org 0x0e9870
L_0e9870:

; ---- the word at selector 25, and the high half's own pair of tests ----
        LSU   st_2 [%r40],%r41 ; sel=25    ; the low half, where a failed test sends it
        ALU1  nop  {op=0x148}
        cmit
        ;;
L_0e9878:
        LSU   ldi %r42,[sel21:96]                    ; the same map base the entry read
        ALU1  addi %r43,%r40,4                       ; the high half's address
        cmit
        ;;
        LSU   ldi %r44,[sel21:97]                    ; and the same limit
        ALU1  shri %r39,%r43,12                      ; the high half's own page number
        cmit
        ;;
        ALU1  add %r37,%r39,%r42
        ALU0  sub %sink,%r43,%r44                    ; the high half against it, not the low
        cmit
        ;;
        ALU0  or %r60,%zero,%zero
        BRU   br.nb 0x0e9970 {t=5}
        cmit
        ;;
        LSU   ld.b %r38,[%r37] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  shr_f1 %r37,%r38,{lo8=0x04}
        ALU0  or %r35,%r43,%zero
        cmit
        ;;
        ALU1  or %r34,%r43,%zero
        ALU0  andi_2.c %sink,%r37,1
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0e9990 {t=5}
        cmit
        ;;
L_0e98b8:
        LSU   001011100 [%r34],%r41 ; sel=25  {op=0x05c}  ; and the high half there
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;

; ---- 0x0e98d0-0x0e9960 omitted: the groups that reach the two word paths ----
.org 0x0e9960
L_0e9960:

; ---- the word case, and its high half ----
        LSU   st_2 [%r40],%r41 ; sel=24  {t=4}       ; the halfword's own opcode, one width up
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0e9878 {t=4}                      ; the high half's own two tests
        cmit
        cmit2
        ;;
L_0e9970:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r34,%r40,4
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        ALU1  or %r35,%r34,%zero
        ALU0  sub %sink,%r60,%zero
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0e98b8 {t=5}                   ; the high half at selector 25
        cmit
        ;;
L_0e9990:
        LSU   001011100 [%r35],%r41 ; sel=24  {op=0x05c}  {t=4}  ; 0x05c likewise, one width up
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0e98c0 {t=4}                      ; the exit the selector-25 high half falls into
        cmit
        cmit2
        ;;
