; Raises #GP unless the guest is at privilege level 3 with the CR4 bit its mode requires, and otherwise clears or sets the bit at x86's VIF position
;
; CMS 4.5.2, 0x08e328-0x08e380, 0x08e3d0-0x08e430.
;     # one command a piece, in this order
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e328-0x08e380 --dialect listing --out decoder/virtual-interrupt-flags-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08e3d0-0x08e430 --dialect listing --out decoder/virtual-interrupt-flags-2.asm
;     python3 tools/cms-asm build decoder/virtual-interrupt-flags.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each piece opens at the target of a `br.b` in one of the two handler bodies, taken where the
; IOPL field reads below the privilege level, and the group that branch falls through to returns
; instead. The cell at selector 21 index 38 is the guest's CR4, which the POPF handlers read at
; the same index, and the two bits the shift cuts out of the constant 9 are its bits 0 and 1,
; x86's VME and PVI. Which of those two a given value of sr33's low two bits selects is not
; settled, because what the shift count is computed from is unresolved. `%r58` is sr0 as the
; handler body read it, before that body's write to bit 9, and nothing between writes it, so
; each piece's write to sr0 puts bit 9 back as the guest had it. Clearing bit 19 on CLI, setting it
; on STI, and the fault on bit 20 are together what x86 gives VIF and VIP under those two CR4 bits,
; and `redirected-interrupt-flags.asm` holds the site that reads bit 19 back at x86's interrupt
; flag position. Nothing sets bit 20 of this copy: of the 23 operations in the image that set that
; bit in a register, the six that write a special register within six lines write sr33 five times
; and sr24 once, and the other seventeen write none nearby. Two other sites read it: `0x0bc8b0`
; tests it on a fresh `rdsr sr0` and leaves for the raise at `0x0912a0` where it and bit 19 both
; stand, which `vip-pending-fault.asm` covers, and the merge at `0x097ac0` holds it back along with
; bits 17 and 19, which `vif-flag-select.asm` covers. So what nothing does is SET it,
; and whether anything makes it pending is unsettled rather than ruled out -- a value reaching
; `wrsr sr0` through more groups, or through memory, falls outside that six-line window.

.dialect listing
.org 0x08e328
L_08e328:

; ---- the CR4 bit the guest's mode requires ----
        ALU1  rdsr %r43,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  ori %r40,%zero,9                       ; the shift and the mask below keep two bits of this constant
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r42,%r43,3                       ; sr33's low two bits, the same field the POPF sites test
        ALU0  oril %r59,%zero,0xc0000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; sr33 bits 30-31, the guest's privilege level
        imm32 0xc0000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  001111011 %r41,%r42,7  {op=0x07b}      ; the 7 names the shift below and makes %r41 its count
        ALU0  andil %r34,%r58,0xfff7ffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; every bit but 19, x86's virtual interrupt flag position
        imm32 0xfff7ffff
        ;;
        ALU1  sar %r39,%r40,%r41
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r38,[sel21:38]                    ; the guest's CR4
        ALU1  rdsr %r60,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        ALU1  and %r36,%r39,%r38
        ALU0  and %r44,%r60,%r59
        ;;

; ---- #GP on the privilege level, #GP on that bit, and bit 19 cleared ----
        ALU1  andi %r35,%r36,3
        ALU0  000100000 %r13,%r44,%r59  {op=0x020}   ; #GP where the two differ, so at any level but 3
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr0,%r34  {w=3}  {t=2}            ; issues with the fault beside it, not after it
        ALU0  000101000 %r13,%r35,%zero  {op=0x028}  ; #GP where the selected CR4 bit reads zero
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

.org 0x08e3d0
L_08e3d0:

; ---- the CR4 bit the guest's mode requires ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r41,%zero,9
        ALU0  oril %r60,%zero,0xc0000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xc0000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r44,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andil %r35,%r58,0x00100000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20 alone, x86's virtual interrupt pending position
        imm32 0x00100000
        ;;
        ALU1  rdsr %r34,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi %r43,%r44,3
        ;;
        ALU1  001111011 %r42,%r43,7  {op=0x07b}
        ALU0  and %r59,%r34,%r60
        ;;
        LSU   ldi %r39,[sel21:38]
        ALU1  sar %r40,%r41,%r42
        ALU0  oril %r34,%r58,0x00080000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 19 set in the word the write below carries
        imm32 0x00080000
        ;;

; ---- #GP on the privilege level, on bit 20, on that bit, and bit 19 set ----
        ALU1  and %r37,%r40,%r39
        ALU0  000100000 %r13,%r59,%r60  {op=0x020}
        ;;
        ALU1  wrsr sr0,%r34  {w=3}  {t=2}
        ALU0  andi %r36,%r37,3
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000100000 %r13,%r35,%zero  {op=0x020}  ; #GP where bit 20 is set
        ALU0  000101000 %r13,%r36,%zero  {op=0x028}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
