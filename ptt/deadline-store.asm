; Adds a 64-bit interval to the timestamp counter and stores the sum to a pair of cells
;
; CMS 4.5.2, 0x0ff810-0x0ff910.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ff810-0x0ff910 --dialect listing --out ptt/deadline-store.asm
;     python3 tools/cms-asm build ptt/deadline-store.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The buffer address in `%r40` and the length in `%r41` are the guest's EAX and EDX at
; `ptt_db_load`'s entry, and nothing in this window writes either before the gates read them.
; The interval added to the counter is fixed in the image at 0x00100000, which is 1.31 ms at
; 800 MHz, and the second pair of cells at 0x00261724 takes the same counter reads with no
; interval in them. Two bounds four times apart act on the length, 0x80000 bytes and 0x20000, so
; how large a copy the routine runs turns on which of the two the select takes.

.dialect listing
.org 0x0ff810

; ---- the two cells the sum is stored to ----
        LSU   st [%r16],%r13 ; sel=28  {t=4}         ; sel= names the address space this access touches
        ALU1  or %r14,%r42,%zero                     ; %r42 kept for the call at the end of this window
        ALU0  addil %r11,%zero,0x0021f4a0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the first of the two cells the sum goes to
        imm32 0x0021f4a0
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- the interval, and the two halves of the add ----
        LSU   ld %r42,[%r2] ; sel=20  {t=4}          ; one word of the interval; sel= names the address space this access touches
        ALU1  111001000 %r10,%r8,%r34  {op=0x1c8}    ; nine opcode bits where a name would be: this encoding has none, and one half of the 64-bit add
        ALU0  add.c %r58,%r5,%r1                     ; the interval's low word added to the counter's
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r44],%r20 ; sel=28  {t=4}
        ALU1  or %r17,%r40,%zero                     ; the guest buffer address, which the mask below reads
        ALU0  addi %r36,%sp,28
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r45],%r19 ; sel=28  {t=4}
        ALU1  100001000 %r44,%r10,%r42  {op=0x108}   ; nine opcode bits where a name would be: this encoding has none, and the other half
        ALU0  addi %r13,%sp,40
        imm32 0x00000000
        cmit2
        ;;

; ---- the two masks the first gates read ----
        LSU   st [%r43],%r18 ; sel=28  {t=4}
        ALU1  andi %r43,%r17,3                       ; gate 1: the address's low two bits
        ALU0  addi %r45,%r11,4                       ; and the second, 0x0021f4a4
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r36],%r15 ; sel=28  {t=4}
        ALU1  andi %r39,%r41,3                       ; gate 2: the length's low two bits
        ALU0  sub_2.c %sink,%r43,%zero               ; the address's masked bits
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r13],%r12 ; sel=28  {t=4}
        ALU1  rdsr1 %r24,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; a second read of sr63
        ALU0  addi %r37,%r0,12                       ; 0x001af77c, the latched mode word
        imm32 0x00000000
        cmit2
        ;;

; ---- the sum, into the pair ----
        LSU   st [%r45],%r44 ; sel=28  {t=4}         ; the sum's high half
        ALU1  rdsr1 %r35,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r36,%zero,0x00020000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; 0x20000, the bound the select below picks against
        imm32 0x00020000
        cmit2
        ;;
        LSU   st [%r11],%r58 ; sel=28  {t=4}         ; and its low half
        ALU1  rdsr1 %r34,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addil %r2,%zero,0x00261724  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the second pair's address
        imm32 0x00261724
        cmit2
        ;;

; ---- those masks answered, and the branch away ----
        LSU   st [%sp],%r22 ; sel=28  {t=4}
        ALU1  rdsr %r22,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  sub_2.c %sink,%r39,%zero               ; the length's masked bits
        BRU   br.ne 0x0ff990 {t=7}                   ; gate 1: nonzero leaves for the error path
        cmit
        cmit2
        ;;
        ALU0  rdsr2 %r8,sr35  {op=0x160}  {rb=35}  {w=3}  {imm=0x8f}
        BRU   br.ne 0x0ff990 {t=7}                   ; gate 2: nonzero, the same way
        cmit
        ;;

; ---- the length's ceiling, and the bound beside it ----
        ALU0  subil_2.c %sink,%r41,0x00080000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; gate 3's ceiling, 0x80000 bytes
        imm32 0x00080000
        cmit
        ;;
        LSU   ld %r59,[%r37] ; sel=20  {t=4}         ; the mode word itself
        ALU1  111001000 %r10,%r24,%r34  {op=0x1c8}   ; %r10 again, from the two reads at 0x0ff870 and 0x0ff890
        ALU0  sub_2.c %sink,%r41,%r36                ; the length against that bound
        BRU   br.nbe 0x0ff990 {t=7}                  ; gate 3: over the ceiling
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel_2.c3 %r16,%r41,%r36                ; the length or the bound, whichever the compare picked
        ALU0  subil_2.c %sink,%r59,0x50000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; the mode word against 0x50000000
        imm32 0x50000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  shri %r13,%r16,2                       ; the word count the copy loop takes
        ALU0  addi %r1,%r2,4                         ; and the word above it
        BRU   br.ne 0x0ffa20 {t=7}                   ; a mode word other than 0x50000000 leaves here
        cmit
        cmit2
        ;;

; ---- a second pair of reads, to 0x00261724 ----
        LSU   st [%r2],%r8 ; sel=28  {t=4}           ; sr35, as read again at 0x0ff8b0
        ALU1  or %r40,%r14,%zero
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r1],%r10 ; sel=28  {t=4}          ; and the two sr63 reads above it, combined
        ALU1  or %r41,%zero,%zero
        ALU0  or %r42,%r17,%zero
        BRU   call 0x0ff1c0 {t=4}
        cmit
        cmit2
        ;;
