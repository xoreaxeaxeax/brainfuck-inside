; Reads four words of CMS memory into the registers a guest `cpuid` returns
;
; CMS 4.5.2, 0x0a8400-0x0a84c0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a8400-0x0a84c0 --dialect listing --out cpuid/handler.asm
;     python3 tools/cms-asm build cpuid/handler.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Every value this path returns comes out of a sixteen-byte record in CMS's private memory, and
; the only stores here are the three that save registers to the frame, so what a leaf answers is
; whatever last filled its record. A leaf outside the two bounds leaves this window rather than
; being answered or rejected inside it.

.dialect listing
.org 0x0a8400
L_0a8400:

; ---- save three registers ----
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r35,%sp,-12
        ;;                                           ; end of the group
        ALU1  addi %r34,%r35,4
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%sp],%r25 ; sel=12                 ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  subil %sink,%r0,0x80000006  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the first of three constants the leaf meets
        imm32 0x80000006
        ;;
        LSU   st [%r34],%r26 ; sel=12
        ALU1  nop  {op=0x148}
        ALU0  addil %r25,%zero,0x00191ee0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the base this handler reads from
        imm32 0x00191ee0
        ;;
        LSU   st [%r35],%r27 ; sel=12
        ALU1  rdsr %r27,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU1  addi %r42,%r25,8
        ALU0  or %r26,%zero,%zero
        ;;

; ---- the leaf against its bottom and its top ----
        ALU0  addi %r43,%r25,12
        BRU   br.be 0x0a84f0 {t=5}
        ;;
        ALU0  subil %sink,%r0,0x80860007  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; and against the top of the range
        imm32 0x80860007
        ;;
        ALU0  addi %r41,%r25,4
        BRU   br.nbe 0x0a8560 {t=5}
        ;;
        ALU0  subil %sink,%r0,0x80860000  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; and against the bottom
        imm32 0x80860000
        ;;
        ALU0  or %r40,%r25,%zero
        BRU   br.b 0x0a8560 {t=5}
        ;;
        ALU0  ori %r26,%zero,1
        BRU   call 0x12eb28 {t=4}
        ;;

; ---- the record's address ----
        ALU0  addil %r60,%r0,0x7f7a0000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x7f7a0000
        ;;
        ALU1  shli %r35,%r60,4                       ; sixteen bytes a record
        ALU0  addi %r25,%r25,-112                    ; back 112 bytes from the base
        ;;
        ALU1  add %r34,%r35,%r25                     ; the record's address
        ALU0  nop  {op=0x148}
        ;;
L_0a8488:
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- the four words, into the registers CPUID returns ----
        ALU1  addi %r40,%r34,4                       ; the second word
        ALU0  addi %r39,%r34,12                      ; the fourth
        ;;
        LSU   ld %r0,[%r34] ; sel=4                  ; the first word
        ALU1  addi %r38,%r34,8                       ; the third
        ;;
        LSU   ld %r3,[%r40] ; sel=4                  ; the second
        ALU1  sub %sink,%r26,%zero
        ;;
        LSU   ld %r2,[%r39] ; sel=4                  ; the fourth
        ALU1  addi %r37,%sp,20
        ;;
        LSU   ld %r1,[%r38] ; sel=4                  ; the third
        ALU1  addi %r36,%sp,24
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0a8580 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
