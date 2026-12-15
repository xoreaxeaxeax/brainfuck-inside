; Reads guest physical memory at one of five widths, each width choosing between two selectors
;
; CMS 4.5.2, 0x0e9080-0x0e9108, 0x0e91d8-0x0e9230, 0x0e92c8-0x0e92f0, 0x0e93c8-0x0e9420, 0x0e94b8-0x0e94e0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e9080-0x0e9108 --dialect listing --out ice/read-primitive-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e91d8-0x0e9230 --dialect listing --out ice/read-primitive-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e92c8-0x0e92f0 --dialect listing --out ice/read-primitive-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e93c8-0x0e9420 --dialect listing --out ice/read-primitive-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0e94b8-0x0e94e0 --dialect listing --out ice/read-primitive-5.asm
;     python3 tools/cms-asm build ice/read-primitive.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each width case is a pair of loads, one at selector 16 and one at selector 17, and two tests
; choose between them: the address against the limit in state cell 97, and bit 4 of the page's
; byte in the table based at cell 96, which is read at selector 4. Selector 16 needs both -- the
; address below the limit and the bit set -- and every other address is read at 17, so the five
; widths carry ten loads. Selector 17 is space 1, which the selector table gives as ROM and flash
; reads and the interpreter's opcode fetch rather than a second view of what 16 reaches. Nothing
; `%r40` arrives from the caller and nothing here writes it, while `%r39` is `%r40` plus four,
; formed at 0x0e9128 and 0x0e9318 above the groups below, so a pair's halves sit four bytes apart
; and each is gated on its own address. Those two cells are the ones
; `../paging/install-entry.asm` reads in the same build as the top of RAM and the byte-per-page
; map's base, and the byte it supplies above the top of RAM is 0x20, bit 5 alone, so what bit 4
; carries is not established here. The three helpers sit one call below the `ReadPhysMem` handler
; at `0x165848`.

.dialect listing
.org 0x0e9080
L_0e9080:

; ---- an entry that goes straight to selector 17 ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub %sink,%r60,%zero                   ; %r60, which the entry below zeroes before it branches here
        ALU0  nop  {op=0x148}                        ; a second encoding of the filler operation
        imm32 0x00000000                             ; nothing in the group reads it
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0e90f8 {t=5}                   ; an address at or above the limit is read at selector 17
        cmit
        ;;
L_0e9098:

; ---- the byte at selector 16 ----
        LSU   ld_2.b %r40,[%r40] ; sel=16  {op=0x040}  ; selector 16 is guest physical memory with no x86 TLB in the way
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
L_0e90a8:

; ---- the helper's entry: the address against the limit in cell 97 ----
        LSU   ldi %r34,[sel21:97]                    ; the limit, out of state cell 97
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub %sink,%r40,%r34                    ; the address against it
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  or %r60,%zero,%zero                    ; zero for the test the branch below lands on
        BRU   br.nb L_0e9080 {t=5}                   ; at or above the limit, which skips the attribute test
        cmit
        ;;
L_0e90c0:

; ---- the page's attribute byte, and bit 4 of it ----
        LSU   ldi %r38,[sel21:96]                    ; the table's base, out of state cell 96
        ALU1  shri %r37,%r40,12                      ; the address's page number
        cmit
        ;;
        ALU1  add %r35,%r37,%r38                     ; the page's own byte in that table
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=4  {op=0x050}   ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  shr_f1 %r35,%r36,{lo8=0x04}            ; bit 4 of that byte down to bit 0
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  andi_2.c %sink,%r35,1                  ; that bit alone, with only the condition kept
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0e9098 {t=5}                   ; the bit set is the one case that reaches selector 16
        cmit
        ;;
L_0e90f8:

; ---- the same byte at selector 17 ----
        LSU   ld_2.b %r40,[%r40] ; sel=17  {op=0x040}  ; the same width at the other selector
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;

; ---- 0x0e9108-0x0e91d8 omitted: the halfword helper's entry, which forms %r39, and its first two tests ----
.org 0x0e91d8
L_0e91d8:

; ---- the halfword at selector 17, and the high half's own pair of tests ----
        LSU   ld.h %r40,[%r40] ; sel=17  {op=0x050}  ; the low half, where a failed test sends it
        ALU1  nop  {op=0x148}
        ;;
L_0e91e0:
        LSU   ldi %r38,[sel21:96]                    ; the same map base the entry read
        ALU1  shri %r37,%r39,12                      ; the high half's own page number
        cmit
        ;;
        ALU1  add %r35,%r37,%r38
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ldi %r41,[sel21:97]                    ; and the same limit
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=4  {op=0x050}
        ALU1  sub %sink,%r39,%r41                    ; the high half against it, not the low
        cmit
        ;;
        ALU1  shr_f1 %r35,%r36,{lo8=0x04}
        ALU0  or %r60,%zero,%zero
        cmit
        ;;
        ALU0  andi_2.c %sink,%r35,1
        BRU   br.nb 0x0e92d8 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0e92e8 {t=5}
        cmit
        ;;
L_0e9218:
        LSU   ld_hi.h %r40,[%r39] ; sel=17  {op=0x058}  ; and the high half there
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;

; ---- 0x0e9230-0x0e92c8 omitted: the groups that reach the two halfword paths ----
.org 0x0e92c8
L_0e92c8:

; ---- the halfword case, and its high half ----
        LSU   ld.h %r40,[%r40] ; sel=16  {op=0x050}  ; a halfword
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0e91e0 {t=4}                      ; the high half's own two tests
        cmit
        ;;
L_0e92d8:
        ALU1  sub %sink,%r60,%zero                   ; %r60, zeroed by those tests before they branch here
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0e9218 {t=5}                   ; the high half at selector 17
        cmit
        ;;
L_0e92e8:
        LSU   ld_hi.h %r40,[%r39] ; sel=16  {op=0x058}  ; and its high half, four bytes above the low
        ALU1  nop  {op=0x148}
        ;;

; ---- 0x0e92f0-0x0e93c8 omitted: the word helper's entry, which forms %r39 the same way, and its first two tests ----
.org 0x0e93c8
L_0e93c8:

; ---- the word at selector 17, and its own high-half tests ----
        LSU   ld %r40,[%r40] ; sel=17                ; the low word
        ALU1  nop  {op=0x148}
        ;;
L_0e93d0:
        LSU   ldi %r38,[sel21:96]                    ; the same map base the entry read
        ALU1  shri %r37,%r39,12                      ; the high half's own page number
        cmit
        ;;
        ALU1  add %r35,%r37,%r38
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ldi %r41,[sel21:97]                    ; and the same limit
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=4  {op=0x050}
        ALU1  sub %sink,%r39,%r41                    ; the high half against it, not the low
        cmit
        ;;
        ALU1  shr_f1 %r35,%r36,{lo8=0x04}
        ALU0  or %r60,%zero,%zero
        cmit
        ;;
        ALU0  andi_2.c %sink,%r35,1
        BRU   br.nb 0x0e94c8 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x0e94d8 {t=5}
        cmit
        ;;
L_0e9408:
        LSU   ld_hi %r40,[%r39] ; sel=17             ; and the high word
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;

; ---- 0x0e9420-0x0e94b8 omitted: the groups that reach the two word paths ----
.org 0x0e94b8
L_0e94b8:

; ---- the word case, and its high half ----
        LSU   ld %r40,[%r40] ; sel=16                ; a word
        ALU1  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0e93d0 {t=4}                      ; the high half's own two tests
        cmit
        ;;
L_0e94c8:
        ALU1  sub %sink,%r60,%zero
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0e9408 {t=5}                   ; the high half at selector 17
        cmit
        ;;
L_0e94d8:
        LSU   ld_hi %r40,[%r39] ; sel=16             ; and its high half, likewise four above
        ALU1  nop  {op=0x148}
        ;;
