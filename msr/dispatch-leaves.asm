; Indexes sixteen-byte records by the CPUID leaf in EAX, with the basic leaves four records below the extended base
;
; CMS 4.4.0#3, 0x0a6798-0x0a6920.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a6798-0x0a6920 --dialect listing --out msr/dispatch-leaves.asm
;     python3 tools/cms-asm build msr/dispatch-leaves.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; This dispatcher reads EAX rather than ECX. The tables it indexes hold cells in CMS's private
; memory and not constants: leaf 0's EBX word, at 0x0018aaa4 in the basic leaves' table, is what
; the write dispatch stores into at 0x0a6e30, so a `WRMSR` decides what that leaf returns. The
; four words only the flagged path reaches carry the same `nop` spelling as this file's fillers
; with their operand fields set rather than zeroed: `ra` names `%r0`, `%r3`, `%r1` and `%r2`,
; the registers the record's words land in, while the width field and the immediate step with
; them. What that encoding does with those fields is not established here.

.dialect listing
.org 0x0a6798
L_0a6798:

; ---- the entry, and the leaf's distance above the range base ----
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r38,%sp,-12                      ; 20 above the new %sp, not 12 below it
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r35,%r38,4                       ; the slot above it, where %r26 goes
        ALU0  oril %r34,%zero,0x80000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the base of the extended leaf range
        imm32 0x80000000
        ;;
        LSU   st [%sp],%r25 ; sel=12                 ; sel= names the address space this access touches
        ALU1  add %r60,%r0,%r34                      ; adding that base to the guest's EAX subtracts it
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        LSU   st [%r35],%r26 ; sel=12
        ALU1  shli %r37,%r60,4                       ; sixteen bytes to a record
        ALU0  addil %r25,%zero,0x0018aae0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; kept for the -64 below
        imm32 0x0018aae0
        ;;

; ---- the top of the plain extended range ----
        LSU   st [%r38],%r27 ; sel=12
        ALU1  rdsr %r27,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the link register, into the register stored beside it
        ALU0  subil %sink,%r0,0x80000006  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the br.c7 two groups below reads this
        imm32 0x80000006
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r59,%r25,-64                     ; 0x0018aaa0, the four basic leaves' table
        ALU0  addil %r36,%r37,0x0018aae0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the record table
        imm32 0x0018aae0
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r0,%r34                     ; and the br.c3 below reads this
        ALU0  or %r26,%zero,%zero                    ; the flag the branch below the record load reads
        BRU   br.nbe L_0a6860 {t=5}                  ; above 0x8000_0006: the Transmeta-specific leaves
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  subi %sink,%r0,3                       ; the top of the basic range
        BRU   br.nb L_0a68b8 {t=5}                   ; 0x8000_0000 and up: the record load
        ;;

; ---- and the four basic leaves, from a table 64 below ----
        ALU1  shli %r37,%r0,4                        ; no rebase: the basic leaves start at zero
        ALU0  or %r60,%r0,%zero
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  add %r36,%r37,%r59
        ALU0  or %r25,%r59,%zero
        BRU   br.be L_0a68b8 {t=5}                   ; leaf 3 and below: the record load
        cmit
        ;;
L_0a6820:

; ---- a leaf with no record: zeros in all four registers ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r35,%sp,20                       ; the slot %r27 went to, for the exit's reload
        ALU0  or %r2,%zero,%zero                     ; EDX
        imm32 0x14b00000
        ;;
        ALU1  or %r3,%zero,%zero                     ; EBX
        ALU0  or %r1,%zero,%zero                     ; ECX
        ;;
        ALU1  addi %r34,%sp,24                       ; and %r26's
        ALU0  or %r0,%zero,%zero                     ; EAX
        ;;
L_0a6840:

; ---- the exit ----
        LSU   ld %r27,[%r35] ; sel=4
        ALU1  wrsr sr58,%r27  {w=3}  {t=2}           ; the saved link register, read before that load lands
        ;;
        LSU   ld %r26,[%r34] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r25,[%sp] ; sel=4
        ALU1  addi %sp,%sp,32
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   op         {word=0x80800076}           ; ret %lr1  ; this word has no spelling in the listing dialect, so it carries its raw value
        cmit
        ;;
L_0a6860:

; ---- and the Transmeta-specific leaves ----
        ALU0  subil %sink,%r0,0x80860007  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the top of the Transmeta-specific range
        imm32 0x80860007
        ;;
        ALU0  ori %r26,%zero,1                       ; that flag, set on this path alone
        BRU   br.nbe L_0a6820 {t=5}                  ; above 0x8086_0007: zeros
        ;;
        ALU0  subil %sink,%r0,0x80860000  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; and its bottom
        imm32 0x80860000
        ;;
        ALU0  addil %r25,%zero,0x0018abc0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the record the call below fills
        imm32 0x0018abc0
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r41,%r25,4
        ALU0  or %r40,%r25,%zero                     ; the first of four pointers that call takes
        BRU   br.b L_0a6820 {t=5}                    ; below 0x8086_0000: zeros
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r43,%r25,12
        ALU0  addi %r42,%r25,8
        BRU   call 0x12ade0 {t=4}
        cmit
        ;;
        ALU0  addil %r60,%r0,0x7f7a0000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the rebase the Transmeta-specific leaves take
        imm32 0x7f7a0000
        ;;
        ALU1  shli %r37,%r60,4                       ; sixteen bytes to a record
        ALU0  addi %r25,%r25,-112                    ; back to leaf 0x8086_0000's record
        ;;
        ALU1  add %r36,%r37,%r25
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
L_0a68b8:
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- the record's four words, in the order CPUID returns them ----
        ALU1  addi %r40,%r36,4
        ALU0  addi %r39,%r36,12
        ;;
        LSU   ld %r0,[%r36] ; sel=4                  ; offset 0: the guest's EAX
        ALU1  addi %r38,%r36,8
        ;;
        LSU   ld %r3,[%r40] ; sel=4                  ; offset 4: EBX
        ALU1  sub %sink,%r26,%zero                   ; the flag, for the branch two groups below
        ;;
        LSU   ld %r2,[%r39] ; sel=4                  ; offset 12: EDX
        ALU1  addi %r35,%sp,20
        ;;
        LSU   ld %r1,[%r38] ; sel=4                  ; offset 8: ECX
        ALU1  addi %r34,%sp,24
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq L_0a6840 {t=5}                   ; the flag clear: straight to the exit
        cmit
        ;;

; ---- the groups only the flagged path reaches ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=5}  {w=0}  {imm=0x14}  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=3}  {rb=5}  {w=1}  {imm=0x15}  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=1}  {rb=5}  {w=2}  {imm=0x16}  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=2}  {rb=5}  {w=3}  {imm=0x17}  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br L_0a6840 {t=4}
        cmit
        ;;
