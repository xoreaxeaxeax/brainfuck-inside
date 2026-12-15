; Reads one x86 opcode byte and jumps to the handler word the table holds for it
;
; CMS 4.5.2, 0x114700-0x1147a8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x114700-0x1147a8 --dialect listing --out decoder/dispatch.asm
;     python3 tools/cms-asm build decoder/dispatch.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A segment descriptor's attribute bit and an address- or operand-size prefix both reach this
; loop as a different row base rather than as a flag a handler reads, so the loop itself looks
; up one word for one byte and nothing else. The select that sets that base and the prefix
; handlers that move it are outside this window.

.dialect listing
.org 0x114700
L_114700:

; ---- the loop entry, where a handler returns ----
        LSU   ldi_2 %r44,[sel5:170]                  ; on-die local data, at fixed index 170: selector 5
        ALU1  or %r8,%zero,%r24
        ;;                                           ; end of the group
        ALU1  101111011 %r0,%r34,12  {op=0x17b}  {t=2}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index8.w0 %r0,%r0,%r0  {op=0x058}  {t=2}
        ALU0  000100000 %r29,%r44,%zero  {op=0x020}
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_114720:

; ---- the next instruction's linear address, into a call ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  add %r40,%r11,%r8
        BRU   call 0x0907f0 {t=4}
        cmit
        ;;
        LSU   ldi_2 %r38,[sel21:120]
        ALU1  rdsr %r39,sr25  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  ori %r26,%zero,3
        imm32 0x00000000
        ;;

; ---- the opcode byte, and the slot it indexes ----
        LSU   ld_2.b %r31,[%r34] ; sel=49  {op=0x040}  ; sel= names the address space this access touches
        ALU1  000110000 %r13,%r39,%r8  {op=0x030}
        ALU0  addi %r34,%r34,1                       ; the x86 instruction pointer, past the byte
        imm32 0x00000000
        ;;
        ALU1  scaled_index %r44,%r31,%r30            ; four times the byte, added to the row base
        ALU0  addi %r24,%r8,1
        ;;
        ALU1  or %r37,%zero,%r39
        ALU0  or %r25,%zero,%r13
        ;;

; ---- the handler word ----
        LSU   ld_2 %r35,[%r44] ; sel=20              ; the word the table holds for this opcode
        ALU1  rdsr %r41,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r40,%r38,96
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r44,[sel21:121]
        ALU1  wrsr sr58,%r35  {w=3}  {t=2}           ; sr58 is the link register, so the return below enters the handler
        ALU0  andi_2.c %sink,%r35,3                  ; the form tag packed into the low bits
        imm32 0x00000000
        ;;

; ---- into the handler ----
        ALU0  andi_2.c %sink,%r35,2
        BRU   br.ne 0x1147b0 {t=5}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  or %r36,%zero,%r30                     ; the row base, into the register the second dispatch point indexes with
        ;;
        LSU   sti [sel13:138],%r44
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  or_f2 %r29,%zero,{lo8=0x00}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        ;;
