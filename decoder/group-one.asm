; Picks one of a group's operations by testing the ModRM reg field one bit at a time
;
; CMS 4.5.2, 0x109680-0x1096e0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x109680-0x1096e0 --dialect listing --out decoder/group-one.asm
;     python3 tools/cms-asm build decoder/group-one.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The handler the table names for two x86 opcodes at once. %r32 is the ModRM reg field, extracted
; before this window, and the four tests over it are an equality against 7 and then bits 2, 1 and
; 0, with a branch away for each; what sits at the three fixed targets is outside the window. The byte fetched here comes through %r34, the x86 instruction pointer, which the add
; beside it advances. The register the last branch goes through is written in the group below it,
; so that branch takes the value this code was entered with. Nothing branches or calls to
; 0x109680, so the table entry is the only thing that reaches it.

.dialect listing
.org 0x109680

; ---- the byte, and reg against 7 ----
        ALU1  subi %sink,%r32,7                      ; reg against 7; %sink discards the difference and keeps the condition
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}   ; nine opcode bits where a name would be: this encoding has none
        ;;                                           ; end of the group
        LSU   ld_2.b %r46,[%r34] ; sel=49  {op=0x040}  ; a byte of the instruction stream; sel= names the address space this access touches
        ALU1  addi %r24,%r24,1
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or.b %r27,%r46,%zero  {op=0x138}
        ALU0  addi %r34,%r34,1
        BRU   br.eq 0x1096e0 {t=5}                   ; a reg of 7 leaves here, on the condition the subtraction above set
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- one bit of reg at a time ----
        ALU0  nop  {op=0x148}
        BRU   call 0x101570 {t=4}                    ; reached for every other value of reg
        ;;
        ALU1  andi_2.c %sink,%r32,4                  ; bit 2 of reg
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andi_2.c %sink,%r32,2
        BRU   br.eq 0x1096f8 {t=5}                   ; on the bit-2 test above, not on the test beside it
        ;;
        ALU0  andi_2.c %sink,%r32,1
        BRU   br.eq 0x109720 {t=5}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0xaa800048}           ; br.ne %r36  ; this word has no spelling in the listing dialect, so it carries its raw value
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  xor.c.b %r36,%r28,%r27  {op=0x11c}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
