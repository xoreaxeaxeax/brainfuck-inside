; Hands the inflater's result to the link register, sets a flag word and returns into CMS
;
; Boot ROM bank 0, stage 4, copied to 0x0521c8 and run there; the window is 0x0528d0-0x052960.
; The loader copies stage 4 from window +0x5414 to 0x0521c4, so bank +0x75b20 runs at 0x0528d0:
; `bootchain --stage 4` prints this window's first word, aa00a51f br.ne, at that address.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x75b20)) count=$((0x90))
;     python3 tools/cms-asm emit w.bin --base 0x0528d0 --dialect listing --out boot/stage-exit.asm
;     python3 tools/cms-asm build boot/stage-exit.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `sr58` is the link register (`../hardware/README.md`), so the address the inflater left in
; `%r27` is where the return goes. The flag word at `%r25` plus 0x438 is read and written
; through selectors 20 and 28, which are one space (`../isa/README.md`: a store selector is its
; load selector plus eight), while the window's other two stores take selector 13, on-die local
; data. The mask clears bit 2 alone and the shifted field enters at that bit, so a field wider
; than one bit is or-ed over whatever stood above it. Nothing in this window sets `%r25`,
; `%r27`, `%r28`, `%r29` or `%r30`.

.dialect listing
.org 0x0528d0
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0528f8 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   001000101.w0 [%r0],%r1 ; sel=13  {op=0x045}  ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st.b [%r0],%r32 ; sel=13  {op=0x044}
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  ori %r40,%zero,2
        BRU   br 0x0503b8 {t=4}
        cmit
        ;;
L_0528f8:
        ALU1  ori %r0,%zero,23
        ALU0  sub %sink,%r30,%zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel.c2 %r40,%r0,24
        ALU0  or %r41,%zero,%zero
        BRU   call 0x0500b0 {t=4}
        cmit
        cmit2
        ;;

; ---- the inflater's result, and the return ----

; ---- the flag word ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsr sr58,%r27  {w=3}  {t=2}           ; where CMS was decompressed to
        ALU0  addil %r1,%r25,0x00000438  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the word's address
        imm32 0x00000438
        cmit2
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r4,[%r1] ; sel=20                  ; read it
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  shli %r3,%r30,2                        ; and shift a field in
        ALU0  andi %r2,%r4,-5                        ; clear one bit
        cmit
        ;;
        ALU1  or %r0,%r2,%r3                         ; combine them
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r1],%r0 ; sel=28                  ; write it back
        ALU1  ori %r40,%zero,1
        cmit
        ;;
        LSU   nop.lsu  {op=0x02c}  {t=4}
        ALU1  or %r42,%r28,%zero
        ALU0  or %r41,%r29,%zero
        BRU   br 0x000000 {t=0}                      ; ret  ; the branch slot is zero: a store here redirects the return
        cmit
        cmit2
        ;;
