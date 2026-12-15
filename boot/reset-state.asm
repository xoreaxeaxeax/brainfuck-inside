; Clears the privilege field in the context word and writes four neighboring cells of on-die local data
;
; CMS 4.5.2, 0x0b79b0-0x0b7a20.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b79b0-0x0b7a20 --dialect listing --out boot/reset-state.asm
;     python3 tools/cms-asm build boot/reset-state.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x60000010, the word the first of the four stores carries, is built from `%zero` in the group
; above this window, and it is the value an x86 part holds in CR0 at reset; nothing in the stores
; themselves names a cell. Nothing in the window writes `%r31` at all: the operation at 0x0b79f0
; names 31 where a destination would go, and on base 0o04 that field is the x86 exception vector
; -- the operation traps when its two sources differ and leaves the register alone when they
; agree, measured on a part in this slot. `%r44` is read nowhere in the window either.

.dialect listing
.org 0x0b79b0

; ---- the reads, and the privilege field taken out of the context word ----
        LSU   ldi %r34,[sel21:40]  {t=4}             ; cell 40, from on-die local data
        ALU1  rdsr3 %r59,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  oril %r24,%zero,0x0000fff0  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the reset offset, which the group above builds into %r8
        imm32 0x0000fff0
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  rdsr %r42,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the context word
        ALU0  andi %r44,%r34,2                       ; bit 1 of cell 40
        imm32 0x00000000
        cmit2
        ;;
        LSU   ldi %r40,[sel21:58]  {t=4}
        ALU1  shri %r58,%r59,12
        ALU0  andil %r43,%r42,0x3fffffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 31 and 30 are the current privilege level
        imm32 0x3fffffff
        cmit2
        ;;
        ALU1  rdsr %r39,sr59  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi %r45,%r58,1
        cmit
        ;;
        ALU1  wrsr sr33,%r43  {w=3}  {t=2}
        ALU0  or %r38,%r39,%r45
        cmit
        ;;

; ---- the four cells ----
        LSU   sti [sel29:35],%r35  {t=4}             ; 0x60000010, built in the group above this window
        ALU1  rdsr3 %r37,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  000100000 %r31,%r38,%zero  {op=0x020}   ; traps when %r38 differs from %zero; the 31 is a vector field
        imm32 0x00000000
        cmit2
        ;;
        LSU   sti [sel29:36],%zero
        ALU1  ori %r36,%r37,120
        cmit
        ;;
        LSU   sti [sel29:37],%zero
        ALU1  or %r42,%zero,%zero
        cmit
        ;;
        LSU   sti [sel29:38],%zero  {t=4}            ; the cell the INVLPG path masks for bit 4
        ALU1  wrsr3 sr55,%r36  {op=0x1e8}  {w=3}  {t=2}
        ALU0  or %r43,%zero,%zero
        BRU   call 0x126d50 {t=4}
        cmit
        cmit2
        ;;
