; The first bundles of six command handlers, at the six addresses the command table's handler words hold
;
; CMS 4.5.2, 0x165848-0x165870, 0x165c68-0x165c90, 0x166538-0x166560, 0x16e130-0x16e160, 0x16eeb0-0x16eee0, 0x16f2e8-0x16f318.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x165848-0x165870 --dialect listing --out ice/command-handlers-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x165c68-0x165c90 --dialect listing --out ice/command-handlers-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x166538-0x166560 --dialect listing --out ice/command-handlers-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x16e130-0x16e160 --dialect listing --out ice/command-handlers-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x16eeb0-0x16eee0 --dialect listing --out ice/command-handlers-5.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x16f2e8-0x16f318 --dialect listing --out ice/command-handlers-6.asm
;     python3 tools/cms-asm build ice/command-handlers.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each of the six addresses begins a bundle and a routine. Taking the routines in the order the
; pieces below run, `cms-dis --func` puts each one's last bundle at 0x165c60, 0x166090, 0x166600,
; 0x16e610, 0x16f2e0 and 0x16f400, so two of the six routines end one bundle under the next
; entry. The two memory handlers open the same way -- a 64-byte frame, the link register spilled
; to its top word, and a run of stores spilling what the body uses -- and differ only in which
; register each store takes.
;
; The guest-memory access sits one call lower: 0x165ba0 and 0x165c10 call 0x0e9108 and 0x0e9010,
; 0x165fe0 calls 0x0e95c0, and each of those three entries has exactly one calling bundle in the
; image, which is the handler's. They open the helpers `read-primitive.asm` and
; `write-primitive.asm` annotate.
;
; Nothing in these bundles names a command. The id each handler answers to is the word the command
; table holds beside the pointer to it, so these windows establish that the pointer lands on a
; routine entry and not which command the routine serves. Three of the six entries are reached by
; no static reference at all: `--xrefs` finds one calling bundle for 0x165848, 0x165c68 and
; 0x16e130, and none for 0x166538, 0x16eeb0 and 0x16f2e8.

.dialect listing
.org 0x165848
L_165848:

; ---- the `ReadPhysMem` handler's entry ----
        ALU1  addi %r36,%sp,-40
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  rdsr %r34,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register
        ALU0  addi %sp,%sp,-64
        cmit
        ;;
        LSU   st [%r36],%r46 ; sel=12                 ; sel= names the address space this access touches
        ALU1  addi %r58,%r36,8
        cmit
        ;;
        LSU   st [%sp],%r34 ; sel=12
        ALU1  addi %r46,%r36,20
        cmit
        ;;
        LSU   st [%r58],%r32 ; sel=12
        ALU1  addi %r59,%r36,4
        cmit
        ;;

; ---- 0x165870-0x165c68 omitted: the rest of the `ReadPhysMem` handler ----
.org 0x165c68
L_165c68:

; ---- the `WritePhysMem` handler's entry ----
        ALU1  addi %r36,%sp,-40
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  rdsr %r34,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %sp,%sp,-64
        cmit
        ;;
        LSU   st [%r36],%r46 ; sel=12
        ALU1  addi %r45,%r36,12
        cmit
        ;;
        LSU   st [%sp],%r34 ; sel=12
        ALU1  addi %r46,%r36,20
        cmit
        ;;
        LSU   st [%r45],%r31 ; sel=12
        ALU1  addi %r59,%r36,4
        cmit
        ;;

; ---- 0x165c90-0x166538 omitted: the rest of the `WritePhysMem` handler, and the code between it and this entry ----
.org 0x166538

; ---- the `TLBLookup` handler's entry ----
        ALU1  subi %sink,%r40,1
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r37,[%r41] ; sel=4  {t=4}
        ALU1  addi %r39,%r41,4
        ALU0  oril %r40,%zero,0x00000102  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000102
        cmit2
        ;;
        LSU   ld %r36,[%r42] ; sel=4  {t=4}
        ALU1  sub %sink,%r37,%zero
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xac80004d}           ; br.be %r38,b0
        cmit
        cmit2
        ;;

; ---- 0x166560-0x16e130 omitted: the rest of the `TLBLookup` handler, and about 31 KB of code between it and this entry ----
.org 0x16e130
L_16e130:

; ---- the `Port_IO` handler's entry ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r38,%sp,-24
        imm32 0x00000000
        cmit2
        ;;
        ALU1  addi %r44,%r38,12
        ALU0  addi %r58,%r38,4
        cmit
        ;;
        LSU   st [%sp],%r25 ; sel=12
        ALU1  addi %r43,%r38,16
        cmit
        ;;
        LSU   st [%r58],%r29 ; sel=12  {t=4}
        ALU1  addi %r39,%r42,4
        ALU0  addi %r45,%r38,8
        imm32 0x00000000
        cmit2
        ;;

; ---- 0x16e160-0x16eeb0 omitted: the rest of the `Port_IO` handler ----
.org 0x16eeb0

; ---- the `PollRate` handler's entry ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub %sink,%r40,%zero
        ALU0  000101000 %r31,%r41,%zero  {op=0x028}    ; nine opcode bits where a name would be: this encoding has none
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  rdsr %r58,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r40,%zero,0x00000102  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000102
        cmit2
        ;;
        LSU   ld %r41,[%r41] ; sel=4  {t=4}
        ALU1  wrsr sr58,%r58  {w=3}  {t=2}
        ALU0  000101000 %r31,%r42,%zero  {op=0x028}
        BRU   op         {word=0xa880004a}           ; br.eq %r37
        cmit
        cmit2
        ;;

; ---- 0x16eee0-0x16f2e8 omitted: the rest of the `PollRate` handler ----
.org 0x16f2e8

; ---- the `ControlTranslator` handler's entry ----
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r40,[%r41] ; sel=4  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r39,%zero,0x00191f50  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00191f50
        cmit2
        ;;
        LSU   st [%sp],%r25 ; sel=12
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  rdsr %r25,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  sub %sink,%r40,%zero
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.le.s 0x16f3a0 {t=5}
        cmit
        ;;

