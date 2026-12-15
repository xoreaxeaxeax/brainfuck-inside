; Tests the save-state area's SMBASE for 32 KB alignment and writes it into the SMBASE register
;
; CMS 4.5.2, 0x0ad250-0x0ad260, 0x0ad2b0-0x0ad300.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ad250-0x0ad260 --dialect listing --out smm/smbase-check-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ad2b0-0x0ad300 --dialect listing --out smm/smbase-check-2.asm
;     python3 tools/cms-asm build smm/smbase-check.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The first piece is the group that computes the address the test reads from, 0xf8 into the
; frame at `%sp`. The second holds the test: the word there is loaded, `andil_2.c` keeps only
; the condition from its low fifteen bits, and the group below branches away when any of them
; is set. An operand reads the value a register held before its group, so the `br.ne` in the
; group at 0x0ad2e0 answers the mask in the group above it, and the `br.eq` beside the store
; answers the `andi_2.c` on a different frame word, 0xf4, that sits in the same group as the
; `br.ne`. Nothing else in the window tests the value: it goes straight into cell 39 of
; on-die local data. The groups above load four more frame words into cells 106, 107,
; 108 and 109.

.dialect listing
.org 0x0ad250

; ---- the address the test reads from ----
        LSU   ld %r34,[%r35] ; sel=20  {t=4}         ; sel= names the address space this access touches
        ALU1  addi %r31,%r35,8
        ALU0  addil %r27,%sp,0x000000f8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0xf8 into the frame, where the incoming SMBASE sits
        imm32 0x000000f8
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- 0x0ad260-0x0ad2b0 omitted: the groups that put four more frame words into cells of that space ----
.org 0x0ad2b0
L_0ad2b0:

; ---- the load, the mask, and the store that follows them ----
        LSU   ldi %r28,[sel21:30]  {t=4}             ; a word of the same space, unrelated to the test
        ALU1  nop  {op=0x148}
        ALU0  addil %r30,%sp,0x000000f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and 0xf4, a second word of the same frame
        imm32 0x000000f4
        cmit2
        ;;
        LSU   ld %r31,[%r27] ; sel=20  {t=4}         ; the incoming SMBASE
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   ld %r29,[%r30] ; sel=20  {t=4}         ; the frame word at 0xf4
        ALU1  ori %r27,%r28,16
        ALU0  andil_2.c %sink,%r31,0x00007fff  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; its low fifteen bits: the 32 KB alignment test
        imm32 0x00007fff
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  andi_2.c %sink,%r29,8                  ; bit 3 of the other word, whose own branch is the one beside the store
        ALU0  or %r40,%zero,%zero
        BRU   br.ne 0x0911d0 {t=5}                   ; any of those fifteen bits set: away to a block eight sites branch to
        cmit
        cmit2
        ;;
        LSU   sti [sel29:39],%r31  {t=4}             ; and otherwise into cell 39, the SMBASE register
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0ad398 {t=5}                   ; this branch answers the bit-3 test, not the alignment one
        cmit
        cmit2
        ;;
