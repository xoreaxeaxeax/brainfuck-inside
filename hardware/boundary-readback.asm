; Recomputes both halves of the top-of-memory configuration dword from an internal word before returning it
;
; CMS 4.5.2, 0x0a4890-0x0a4900.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa4890-0xa4900 --dialect listing --out hardware/boundary-readback.asm
;     python3 tools/cms-asm build hardware/boundary-readback.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Reached from the configuration-read dispatcher with the requested offset in `%r40`. The load reads
; the internal word at 0x002375c8, the shift takes it down to 64 KiB units, and the compare tests the
; offset for 72 -- the dword that holds 0x48 and 0x4a -- so any other offset branches past the two
; stores. Both stores write that one halfword into the shadow at 0x002371b8, at 0x48 and at 0x4a, so
; the dword the read below them loads carries it in both halves. What writes 0x002375c8 is outside
; this window, as is how `%r40` is formed and which offsets reach here.

.dialect listing
.org 0x0a4890

; ---- the internal word's address ----
L_0a4890:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  addil %r42,%zero,0x00237200  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the shadow at 0x002371b8, plus 0x48
        imm32 0x00237200
        ;;                                           ; end of the group
        ALU0  addil %r45,%r42,0x000003c8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the internal word, 0x002375c8
        imm32 0x000003c8
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r44,[%r45] ; sel=20                ; sel= names the address space this access touches
        ALU1  addi %r43,%r42,2                       ; 0x4a, the second halfword
        ;;

; ---- 64 KiB units, and the test for offset 0x48 ----
        ALU1  shri %r41,%r44,16                      ; 64 KiB units
        ALU0  subi %sink,%r40,72                     ; the requested offset against 0x48
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne L_0a48d8 {t=5}                   ; any other offset: no recompute
        ;;

; ---- both halves of the field ----
        LSU   st.h [%r43],%r41 ; sel=28  {op=0x044}
        ALU1  nop  {op=0x148}
        ;;
        LSU   st.h [%r42],%r41 ; sel=28  {op=0x044}  ; the same halfword again, at 0x48
        ALU1  nop  {op=0x148}
        ;;

; ---- the read the dispatcher's other offsets reach directly ----
L_0a48d8:
        ALU0  addil %r42,%r40,0x002371b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002371b8
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r40,[%r42] ; sel=20
        ALU1  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=40}  {rb=5}  {w=0}  {imm=0x14}  {t=3}
        ALU0  addi %sp,%sp,48
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
