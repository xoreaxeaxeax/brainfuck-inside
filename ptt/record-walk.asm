; Tests one record's magic word, zeroes it, clears three bits of the field above it, then steps 36 bytes
;
; CMS 4.5.2, 0x0f6798-0x0f67d0, 0x0f6958-0x0f69d0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f6798-0x0f67d0 --dialect listing --out ptt/record-walk-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f6958-0x0f69d0 --dialect listing --out ptt/record-walk-2.asm
;     python3 tools/cms-asm build ptt/record-walk.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A loop at 0x0f6710 calls the routine at 0x0f6958 once a record. The stride between records is
; the one 2,493 of the vendor container's 2,516 records use. The select answers a match with the
; address the routine was handed rather than with a flag, and the caller tests that answer
; against zero alone, so a pass is reported as an address. Neither kept piece touches the
; record's +12, the modification field.

.dialect listing
.org 0x0f6798
L_0f6798:

; ---- the walk: one call a record, and the 36-byte step ----
        ALU0  or %r40,%r11,%zero                     ; the record's address, in the register the routine answers in
        BRU   call 0x0f6958 {t=4}                    ; the per-record routine
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r1,[%r15] ; sel=20                 ; a count of records taken; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r0,%r1,1
        ALU0  sub_2.c %sink,%r40,%zero               ; what the routine answered
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0f6810 {t=7}                   ; zero: the first record whose magic does not match ends the walk
        cmit
        ;;
        LSU   st [%r15],%r0 ; sel=28  {t=4}
        ALU1  addi %r11,%r11,36                      ; 36 bytes on, the stride these records use
        ALU0  nop  {op=0x148}
        BRU   br 0x0f6710 {t=4}                      ; and back to the top
        cmit
        cmit2
        ;;

; ---- 0x0f67d0-0x0f6958 omitted: the rest of the walk's loop, and the boundary between the two routines ----
.org 0x0f6958
L_0f6958:

; ---- the routine, and the magic word at +4 ----
        ALU1  addi %r5,%r40,4                        ; four into the record, where the magic word sits
        ALU0  addi %r9,%sp,-12
        cmit
        ;;
        ALU1  addi %r8,%r9,4
        ALU0  addi %sp,%sp,-32
        cmit
        ;;
        LSU   ld %r7,[%r5] ; sel=20                  ; the magic word itself
        ALU1  addi %r2,%sp,20
        cmit
        ;;
        LSU   st [%r8],%r12 ; sel=28  {t=4}
        ALU1  or %r12,%r40,%zero
        ALU0  subil_2.c %sink,%r7,0xcafeface  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; against 0xCAFEFACE
        imm32 0xcafeface
        cmit2
        ;;
        LSU   st [%r9],%r13 ; sel=28  {t=4}
        ALU1  sel_2.c2 %r40,%r40,%zero               ; a mismatch sends zero back to the caller
        ALU0  addi %r1,%sp,24
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%sp],%r11 ; sel=28  {t=4}
        ALU1  rdsr %r13,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; this call's return address, the caller's having been spilled above
        ALU0  addi %r3,%r12,8                        ; eight into the record, the field above the magic
        BRU   br.ne 0x0f6a00 {t=7}                   ; a mismatch branches past the stores below, to the epilogue
        cmit
        cmit2
        ;;

; ---- the match path: the magic zeroed, then the field at +8 ----
        LSU   st [%r5],%zero ; sel=28                ; a match zeroes the magic, so a second walk finds no record here
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r4,[%r3] ; sel=20                  ; that field
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  andil %r0,%r4,0xff8fffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 20 to 22 cleared from it
        imm32 0xff8fffff
        cmit
        ;;
        ALU0  addil %r11,%zero,0x0021f52c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021f52c
        cmit
        ;;
        LSU   st [%r3],%r0 ; sel=28  {t=4}           ; and written back
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   call 0x0fe058 {t=4}                    ; then the record goes into a bucket
        cmit
        cmit2
        ;;
