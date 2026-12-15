; Recomputes the memory boundary from the change in the reservation size
;
; CMS 4.5.2, 0x0a5a08-0x0a5aa0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a5a08-0x0a5aa0 --dialect listing --out poc/tom-shrink/boundary-recompute.asm
;     python3 tools/cms-asm build poc/tom-shrink/boundary-recompute.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The reservation's size and the memory boundary are byte counts at 0x002375d4 and 0x002375c8,
; and the read path shifts each down by sixteen for the 64 KiB units the two configuration
; fields report -- at 0x0a4890 for the boundary, which `hardware/boundary-readback.asm` carries,
; and 0x0a46c0 for the size, which `hardware/reservation-readback.asm` carries. `%r40` and `%r41`
; arrive as the new size and the old one from the only branch into this window, at 0x0a3830, so
; a write that shrinks the reservation gives a negative difference. The cell that difference is
; taken from belongs to the `#psr` space the selector table in ../../isa/README.md describes, and
; what the cell holds is not read here. One of the five stores takes its address from `%r31`, and
; `addi %r31,%r26,-20` at 0x0a5a30 is the only line in the window that writes that register, which
; puts the store at 0x002375c0, eight bytes below the boundary word. Two operations sit between
; them and name 31 where a destination would go: base 0o04's register member at 0x0a5a50 and base
; 0o05's at 0x0a5a38. Neither writes a register on the path that returns -- base 0o04 traps when
; its two sources differ and its destination field is the x86 exception vector, and base 0o05
; traps when they are equal and leaves its destination holding the value it already had. Base
; 0o05 was measured in both ALU slots; BASE 0o04 WAS MEASURED IN `ALU0` ONLY and its site here is
; in `ALU1`, so that half carries from the other slot rather than from a measurement of this one.
; The window above is the whole of it: no line between the two names 31 as a destination, so where
; the store lands follows from this listing and needs no dataflow tool to reproduce.

.dialect listing
.org 0x0a5a08
L_0a5a08:

; ---- the change in the reservation size ----
        ALU0  addil %r33,%zero,0x002371b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the device's configuration shadow
        imm32 0x002371b8
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub_2 %r36,%r40,%r41
        ALU0  oril %r34,%zero,0x00020000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the address the compare's word comes from
        imm32 0x00020000
        ;;

; ---- the cell the boundary comes off ----
        LSU   ldi_2 %r35,[sel6:1]
        ALU1  or %r38,%r40,%r41
        ALU0  addil %r26,%r33,0x0000041c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the word the reservation's size is kept in
        imm32 0x0000041c
        ;;
        ALU1  addi %r31,%r26,-20
        ALU0  sub_2 %r42,%r35,%r36
        ;;
        ALU1  addi %r28,%r26,-16
        ALU0  000101000 %r31,%r40,%r41  {op=0x028}
        ;;

; ---- the boundary and the size, stored ----
        LSU   ld %r32,[%r34] ; sel=4                 ; sel= names the address space this access touches
        ALU1  addi %r27,%r26,-8
        ALU0  andil %r37,%r38,0x000fffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x000fffff
        ;;
        LSU   st [%r28],%r42 ; sel=28
        ALU1  000100000 %r31,%r37,%zero  {op=0x020}
        ALU0  addil %r29,%r42,0xfff00000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a megabyte off %r42, and what 0x002375c8 takes
        imm32 0xfff00000
        ;;
        LSU   st [%r27],%r42 ; sel=28
        ALU1  addi %r30,%r26,-12                     ; the word the boundary field is composed from
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   st [%r31],%r29 ; sel=28
        ALU1  nop  {op=0x148}
        ALU0  subil %sink,%r32,0xde302666  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xde302666
        ;;
        LSU   st [%r30],%r29 ; sel=28
        ALU1  or %r25,%r41,%zero
        ALU0  addil %r44,%r40,0xffeff000  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffeff000
        ;;
        LSU   st [%r26],%r40 ; sel=28
        ALU1  rdsr3 %r45,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  or %r43,%r40,%zero
        BRU   br.ne 0x0a5b80 {t=5}                   ; taken on the compare two groups above
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
