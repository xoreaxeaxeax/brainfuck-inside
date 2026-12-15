; The 4.5.2 validator's and command check's entries, each opening a stack frame, against two addresses in the same build that begin no routine and one that begins a routine of its own
;
; CMS 4.5.2, 0x0fcb48-0x0fcb80, 0x0fe980-0x0fe9a0, 0x0feb30-0x0fec10, 0x0fed40-0x0fed90, 0x1009d0-0x1009f0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0fcb48-0x0fcb80 --dialect listing --out ptt/entry-frames-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0fe980-0x0fe9a0 --dialect listing --out ptt/entry-frames-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0feb30-0x0fec10 --dialect listing --out ptt/entry-frames-3.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0fed40-0x0fed90 --dialect listing --out ptt/entry-frames-4.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1009d0-0x1009f0 --dialect listing --out ptt/entry-frames-5.asm
;     python3 tools/cms-asm build ptt/entry-frames.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each of the two entries is a branch target whose first group adjusts %sp. Being a branch target
; is what separates an entry from an address that decodes mid-routine; adjusting %sp is not, and
; the paragraph below carries the counterexample. Each entry then stores one register into
; the new frame and in the same group gives that register the address its routine reads:
; 0x001dd850 at the validator, which is past the end of the image file and so is filled at run
; time, and 0x001af77c at the command check, the latched mode word the two command doors read as
; well. The 4.4.0#3 validator at 0x0fb540 opens with the same two operations as the validator's
; first group here.
;
; The other two windows hold 0x0fcb70 and 0x0fec00, which begin no routine. 0x0fcb70 is the fourth
; group of the routine entered at 0x0fcb48 and 0x0fec00 the nineteenth of the one entered at
; 0x0feb30. `cms-dis --xrefs 0x0fcb70` and `cms-dis --xrefs 0x0fec00` each report nothing, against
; one call apiece for those two entries, at 0x0fc2d0 and 0x0b7780. Neither group adjusts %sp, and
; neither does the entry at 0x0fcb48, whose first group is `ori %r38,%zero,32` beside
; `sub_2.c %sink,%zero,%r42` -- so an entry can open without touching %sp, and what makes 0x0fcb48
; one is the call that reaches it. The routine at 0x0feb30 does adjust %sp in its first group.
;
; The fourth window holds 0x0fed40, which the object table once named as this build's command
; dispatcher. It begins a routine of eight bundles ending in the return at 0x0fed80, and six calls
; reach it: 0x0fee50, 0x100920, 0x100a60, 0x100c98, 0x100d28 and 0x100d80. The last three sit
; inside 0x100b20-0x100e40, which is the routine the table names instead and which one call
; reaches, at 0x0a8848.
;
; The group at 0x0fcb70 ends a loop's preamble: it copies %r40 into %r0, clears %r35 and branches
; into the body at 0x0fcbd8, two groups after 0x001af2e4 goes into %r24 and one after %r36 is
; cleared. The body loads one byte at [%r0], forms %r24 + 4*byte with `scaled_index`, and reads a
; halfword at that entry and a byte at entry+2; it shifts %r36 left, ORs in a value the halfword
; feeds, subtracts the entry's byte from the 32 this window puts in %r38, and stores %r36 to [%r41]
; stepping that pointer by 4. A code and its width per byte value is the reading [INFERRED, from
; the four-byte stride, the byte-wide index, the halfword-and-byte entry and the subtraction from
; 32]. One four-byte entry per byte value makes the table 1,024 bytes, so it ends at 0x001af6e4,
; the base of the resident record table the chapter names [CONFIRMED arithmetic; whether the two
; abut by design is UNKNOWN]. The first four entries read 0x00030006, 0x0005000f, 0x0007005d and
; 0x00060017, and each halfword fits in the byte above it -- 6 in 3 bits, 15 in 5, 93 in 7, 23 in 6.
;
; The group at 0x0fec00 is the sixth of seven `ldi_2` reads from selector 6 in the routine entered
; at 0x0feb30. That routine fills the 64-byte block at 0x001ddc50 with eight values out of selector
; 6 -- those seven and the `ld_2` at 0x0fec08 -- and eight special registers, sr51, sr57, sr36,
; sr58, sr61, sr60, sr62 and sr60 again, its sixteen stores running from 0x0febd0 to 0x0fec90,
; most of them past the end of this window. What `ldi_2 %r2,[sel6:186]` loads is stored to the
; block's +56 at 0x0fec40, while the `addi %r13,%r11,12` beside it forms the +12 cell that takes
; sr58 at 0x0fec20. The routine runs
; once per boot: 0x001af788 is loaded in its third group, a nonzero read leaves through 0x0fed10,
; and the eighth group stores 1 there. The word twelve bytes below that flag, at 0x001af77c, is the
; same latched mode word the command check's entry below forms the address of.

.dialect listing
.org 0x0fcb48
L_0fcb48:

; ---- 0x0fcb70, the packing loop's last preamble group, and the three before it ----
        ALU1  ori %r38,%zero,32
        ALU0  sub_2.c %sink,%zero,%r42
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r34,%r38,%zero
        ALU0  addil %r24,%zero,0x001af2e4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the code table the body indexes
        imm32 0x001af2e4
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r10,%r41,%zero
        ALU0  or %r36,%zero,%zero                    ; the accumulator the body shifts into
        imm32 0x00000000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  add %r0,%r40,%zero
        ALU0  or %r35,%zero,%zero
        BRU   br.b 0x0fcbd8 {t=7}
        cmit
        cmit2
        ;;

; ---- 0x0fcb80-0x0fe980 omitted: the rest of that loop, which ends at 0x0fccd0, and everything up to the validator ----
.org 0x0fe980
L_0fe980:

; ---- the validator's entry: the frame, and the cell it reads ----
        ALU1  addi %sp,%sp,-32
        ALU0  addi %r2,%sp,-12
        cmit
        ;;
        ALU1  addi %r1,%r2,4
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%sp],%r11 ; sel=28  {t=4}          ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  addil %r11,%zero,0x001dd850  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell filled at run time
        imm32 0x001dd850
        cmit2
        ;;

; ---- 0x0fe9a0-0x0feb30 omitted: the validator's magic test and the rest of its body ----
.org 0x0feb30
L_0feb30:

; ---- 0x0fec00, the sixth indexed load, and the once-per-boot entry nineteen groups above it ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %sp,%sp,-16
        ALU0  addil %r39,%zero,0x001af788  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the once-per-boot flag
        imm32 0x001af788
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r42,%sp,8
        ALU0  addi %r43,%sp,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   ld %r40,[%r39] ; sel=20
        ALU1  addi %r41,%sp,12
        cmit
        ;;
        LSU   st [%r43],%r13 ; sel=28
        ALU1  ori %r38,%zero,1
        cmit
        ;;
        LSU   st [%r42],%r12 ; sel=28
        ALU1  or %r34,%r43,%zero
        cmit
        ;;
        LSU   st [%r41],%r11 ; sel=28
        ALU1  sub_2.c %sink,%r40,%zero
        cmit
        ;;
        LSU   st [%sp],%r14 ; sel=28  {t=4}
        ALU1  rdsr %r14,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r37,%r39,-12                     ; 0x001af77c, the latched mode word
        BRU   br.ne 0x0fed10 {t=7}
        cmit
        cmit2
        ;;
        LSU   st [%r39],%r38 ; sel=28  {t=4}         ; the flag set to 1
        ALU1  nop  {op=0x148}
        ALU0  oril %r36,%zero,0xf0000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xf0000000
        cmit2
        ;;
        LSU   ld %r35,[%r37] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  000100000 %r31,%r35,%r36  {op=0x020}   ; the renderer has no mnemonic for this opcode
        BRU   call 0x0fe540 {t=4}
        cmit
        ;;
        LSU   ldi_2 %r36,[sel6:8]  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r11,%zero,0x001ddc50  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the 64-byte block the loads land in
        imm32 0x001ddc50
        cmit2
        ;;
        LSU   ldi_2 %r34,[sel6:128]  {t=4}
        ALU1  rdsr2 %r2,sr51  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r4,%r11,4
        imm32 0x00000000
        cmit2
        ;;
        LSU   ldi_2 %r10,[sel6:160]  {t=4}
        ALU1  rdsr1 %r6,sr57  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r0,%r11,8
        imm32 0x00000000
        cmit2
        ;;
        LSU   st [%r4],%r2 ; sel=28  {t=4}
        ALU1  rdsr %r12,sr36  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r41,%zero,0x000004dc  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000004dc
        cmit2
        ;;
        LSU   st [%r11],%r6 ; sel=28
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r0],%r12 ; sel=28
        ALU1  rdsr1 %r40,sr58  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        cmit
        ;;
        LSU   ldi_2 %r6,[sel6:73]
        ALU1  addi %r43,%r11,24
        cmit
        ;;
        LSU   ldi_2 %r4,[sel6:178]
        ALU1  addi %r60,%r11,16
        cmit
        ;;
        LSU   ldi_2 %r2,[sel6:186]
        ALU1  addi %r13,%r11,12
        cmit
        ;;
        LSU   ld_2 %r0,[%r41] ; sel=6
        ALU1  addi %r7,%r11,48
        cmit
        ;;

; ---- 0x0fec10-0x0fed40 omitted: the block's remaining stores, the tail branch to 0x0b2550, and everything up to the routine below ----
.org 0x0fed40
L_0fed40:

; ---- 0x0fed40, which begins a routine of its own and returns eight bundles on ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  addil %r3,%zero,0x001af778  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; four bytes below the latched mode word
        imm32 0x001af778
        cmit2
        ;;
        LSU   ldi_2 %r0,[sel6:118]                   ; the slot handed on below
        ALU1  ori %r2,%zero,1                        ; the value stored over the word
        cmit
        ;;
        LSU   ld %r4,[%r3] ; sel=20                  ; what the word held
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r3],%r2 ; sel=28                  ; and 1 over it
        ALU1  000100000 %r31,%r4,%zero  {op=0x020}   ; nine opcode bits where a name would be: this encoding has none
        cmit
        ;;
        LSU   sti [sel14:118],%zero                  ; selector 14 is the store side of selector 6
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  addil %r1,%zero,0x001ddc90  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; past the end of the image file, so filled at run time
        imm32 0x001ddc90
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r1],%r0 ; sel=28  {t=4}           ; the slot's contents, where the clear above leaves nothing
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret  ; ret: the link register is the target, not this word's displacement
        cmit
        cmit2
        ;;

; ---- 0x0fed90-0x1009d0 omitted: the rest of that routine's callers, and everything up to the command check ----
.org 0x1009d0
L_1009d0:

; ---- the command check's entry: the frame, and the mode word ----
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r4,%sp,12
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%sp],%r14 ; sel=28  {t=4}
        ALU1  addi %r5,%sp,8
        ALU0  addil %r14,%zero,0x001af77c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the latched mode word
        imm32 0x001af77c
        cmit2
        ;;
