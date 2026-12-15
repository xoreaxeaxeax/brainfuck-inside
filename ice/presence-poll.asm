; Compares the cycles elapsed across two calls against the word one fixed cell holds
;
; CMS 4.4.0#3, 0x158d60-0x158d80, 0x169a80-0x169b40.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x158d60-0x158d80 --dialect listing --out ice/presence-poll-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x169a80-0x169b40 --dialect listing --out ice/presence-poll-2.asm
;     python3 tools/cms-asm build ice/presence-poll.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Bank-1 `sr62` is the timestamp counter, so the difference the comparison takes is a count of
; cycles and the word the cell holds is a number of cycles. The elapsed count spans the two
; calls the second piece makes, so what the comparison measures is how long those took. Neither
; piece writes either cell. The branch that leaves reads the comparison against the cell's word,
; not the `%sink` write that issues with it.

.dialect listing
.org 0x158d60

; ---- the call, and what the caller does with the return ----
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x169a80 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  sub %sink,%r40,%zero                   ; the register the poll returns in, against zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x158f60 {t=5}
        cmit
        ;;
        ALU1  ori %r30,%zero,1
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;

; ---- 0x158d80-0x169a80 omitted: the rest of the caller, and the code between it and the poll ----
.org 0x169a80
L_169a80:

; ---- the cell's word, and the first counter read ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r39,%sp,-16
        ALU0  addil %r37,%zero,0x00207160  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the host-presence cell
        imm32 0x00207160
        cmit2
        ;;
        ALU1  addi %r41,%r39,4
        ALU0  addi %sp,%sp,-32
        cmit
        ;;
        LSU   ld %r34,[%r37] ; sel=4                 ; the cell's word, read once; sel= names the address space this access touches
        ALU1  addi %r40,%r39,8
        cmit
        ;;
        LSU   st [%r41],%r27 ; sel=12
        ALU1  addi %r35,%sp,4
        cmit
        ;;
        LSU   st [%r40],%r26 ; sel=12
        ALU1  addi %r38,%r39,12
        cmit
        ;;
        LSU   st [%r35],%r34 ; sel=12                ; kept at %sp+4 across the calls
        ALU1  rdsr1 %r36,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the timestamp counter
        cmit
        ;;
        LSU   st [%r38],%r25 ; sel=12
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%sp],%r36 ; sel=12                 ; and the counter read, at %sp
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%r39],%r28 ; sel=12
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  or %r26,%r35,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  rdsr %r28,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register
        ALU0  addi %r27,%r37,4
        cmit
        ;;
L_169ae0:

; ---- the two calls ----
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x168570 {t=4}
        cmit
        ;;
        ALU1  sub %sink,%r40,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU0  011001011 %r40,%zero,0xb8  {op=0x0cb}  ; nine opcode bits where a name would be: this encoding has none
        BRU   br.ne 0x169b90 {t=5}
        cmit
        ;;
        ALU0  or %r41,%sp,%zero
        BRU   call 0x168af0 {t=4}
        cmit
        ;;
        ALU1  addi %r36,%sp,4
        ALU0  subi %sink,%r40,3
        cmit
        ;;

; ---- the second counter read, and the comparison ----
        LSU   ld %r42,[%sp] ; sel=4                  ; the first counter read, back from the frame
        ALU1  rdsr1 %r41,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the counter again
        cmit
        ;;
        LSU   ld %r39,[%r36] ; sel=4  {t=4}          ; and the cell's word
        ALU1  sub_2 %r38,%r41,%r42                   ; the cycles elapsed between the two reads
        ALU0  addil %r37,%zero,0x00207164  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the sibling cell
        imm32 0x00207164
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub %sink,%r38,%r39                    ; the elapsed count against the cell's word
        ALU0  or %r25,%r40,%zero
        BRU   br.eq 0x169bb8 {t=5}
        cmit
        cmit2
        ;;
        LSU   ld %r35,[%r37] ; sel=4  {t=4}          ; the sibling cell's word, unread in this window
        ALU1  rdsr1 %r34,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  sub %sink,%r40,%zero
        BRU   br.nb 0x169bb8 {t=5}
        cmit
        cmit2
        ;;
