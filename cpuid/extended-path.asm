; Serves the extended leaf range from a second table base, and zeroes all four registers on a reject
;
; CMS 4.5.2, 0x0a84e0-0x0a8590.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a84e0-0x0a8590 --dialect listing --out cpuid/extended-path.asm
;     python3 tools/cms-asm build cpuid/extended-path.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A leaf at or below 0x80000006 reaches 0x0a84f0 from the group at 0x0a8440, in the window above.
; A branch reads its condition from before its own group, so on the reading that both branches take
; the same condition pole, the one at 0x0a8520 answers the compare at 0x0a84f8 and the one under it
; answers the bound of 3: a leaf at or above
; 0x80000000 indexes the extended table, a leaf of 3 or less indexes the offset under that base,
; and any other one reaches the reject. The low offset's four records fill the 64 bytes up to the
; extended base, and the 112 bytes from there up to the vendor path's floor at 0x00191e70 are
; seven more, one for each leaf 0x80000000 through 0x80000006. The reject stores nothing, so a
; refused leaf answers as a record of four zero words would.

.dialect listing
.org 0x0a84e0
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=2}  {rb=5}  {w=3}  {imm=0x17}  {t=3}
        ALU0  nop  {op=0x148}
        BRU   br L_0a8580 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
L_0a84f0:

; ---- the extended path: its own base, offset and bound ----
        ALU0  oril %r37,%zero,0x80000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the bit that marks an extended leaf
        imm32 0x80000000
        ;;
        ALU1  add %r60,%r0,%r37                      ; and the leaf with that bit cleared, by adding it back
        ALU0  sub %sink,%r0,%r37                     ; the leaf against it
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r35,%r60,4                       ; sixteen bytes a leaf
        ALU0  addil %r25,%zero,0x00191e00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the extended table's base, 224 below the vendor path's
        imm32 0x00191e00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r58,%r25,-64                     ; and 64 below that, the offset this path indexes from
        ALU0  addil %r34,%r35,0x00191e00  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00191e00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r36,%zero,1
        ALU0  subi %sink,%r0,3                       ; the leaf against a bound of 3
        BRU   br.nb 0x0a8488 {t=5}                   ; within it: back to the four loads
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r35,%r0,4
        ALU0  subi %sink,%r0,3
        BRU   br.nbe L_0a8560 {t=5}                  ; over it: to the reject below
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r26,%r36,%zero
        ALU0  add %r34,%r35,%r58
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r25,%r58,%zero
        ALU0  or %r60,%r0,%zero
        BRU   br 0x0a8488 {t=4}
        cmit
        ;;
L_0a8560:

; ---- the reject: four registers zeroed ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r37,%sp,20
        ALU0  or %r2,%zero,%zero                     ; the reject zeroes each of the four registers the loads fill
        imm32 0x00000000
        ;;
        ALU1  or %r3,%zero,%zero
        ALU0  or %r1,%zero,%zero
        ;;
        ALU1  addi %r36,%sp,24
        ALU0  or %r0,%zero,%zero
        ;;
L_0a8580:

; ---- the epilogue both paths reach ----
        LSU   ld %r27,[%r37] ; sel=4                 ; the return address, out of the frame; sel= names the address space this access touches
        ALU1  wrsr sr58,%r27  {w=3}  {t=2}           ; and back into the register the return reads
        ;;
        LSU   ld %r26,[%r36] ; sel=4
        ALU1  nop  {op=0x148}
        ;;
