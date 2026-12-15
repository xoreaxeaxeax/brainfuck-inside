; Calls through a register and branches through a module table, beside a call to a fixed address
;
; CMS 4.5.2, 0x08eae0-0x08eb40.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08eae0-0x08eb40 --dialect listing --out isa/indirect-branch.asm
;     python3 tools/cms-asm build isa/indirect-branch.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two of the four branch words here carry no target: a call through %r29, and a branch through
; module 0's table at slot 164. The register the first goes through is set above this window, and
; a module table is a run of eight-byte slots based at 0x1863a0, so what either word reaches is a
; word somewhere else. The other two are direct calls to one address, and each of the three calls
; is handed a different word in %r40. Special register 17 is read into the second call's argument
; and then written back from an operation over %r25 that has no established name.

.dialect listing
.org 0x08eae0
        ALU0  andil %r40,%r27,0xfffafcff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; four bits cleared, into argument 0
        imm32 0xfffafcff
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x8280003a}           ; call %r29  ; this word has no spelling in the listing dialect, so it carries its raw value
        ;;
        ALU0  andil %r35,%r23,0xfffffeff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffffeff
        ;;
        ALU0  andil %r34,%r35,0xfffff6ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff6ff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r40,sr17  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andil %r23,%r34,0xfffdf6ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffdf6ff
        ;;
        ALU0  nop  {op=0x148}
        BRU   call 0x0960f0 {t=4}
        ;;
        ALU0  or %r40,%r24,%zero
        BRU   call 0x0960f0 {t=4}
        ;;
        ALU1  101000000 %r34,%r25,%zero  {op=0x140}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  nop  {op=0x148}
        ;;
        ALU1  wrsr sr17,%r34  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r11,%r34,4
        ALU0  101000000 %r24,%r26,%zero  {op=0x140}
        BRU   op         {word=0x808000a4}           ; br.m module=0,slot=164  ; slot 164 is 0x1868c0, eight bytes a slot from the table at 0x1863a0
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
