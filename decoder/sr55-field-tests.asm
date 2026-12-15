; Reads sr55 twice at a join ten branches reach, masks bit 12 and bits 3 to 6, and branches away on the result
;
; CMS 4.5.2, 0x0ba200-0x0ba240.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xba200-0xba240 --dialect listing --out decoder/sr55-field-tests.asm
;     python3 tools/cms-asm build decoder/sr55-field-tests.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Ten branches reach this bundle, seven of them from 0x0ba2b0 through 0x0ba520 and three from
; 0x186f68 through 0x186fd0. The two masks taken out of sr55 are bit 12 and bits 3 through 6,
; which together are the 0x1078 `pending-handoff.asm` builds against the same register at
; 0x0b9120. The branch's target 0x0ba188 is reached from this one site and from nowhere else in
; the image. The window stops ahead of the fall-through's first call, so what either field
; selects is not shown here.

; one line per slot, each the disassembler's own text for that operation;
; `cms-asm build` needs no image
.dialect listing
.org 0x0ba200
L_0ba200:

; ---- the join, the two reads of sr55, and the masks ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  rdsr3 %r18,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the first of the two reads
        ALU0  or %r25,%r40,%zero
        cmit
        ;;
        ALU1  rdsr3 %r20,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; and the second, into a register of its own
        ALU0  sub %sink,%r61,%zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  andi %r19,%r20,120                     ; bits 3 to 6
        ALU0  andil %r16,%r18,0x00001000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 12
        imm32 0x00001000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  000101000 %r31,%r16,%zero  {op=0x028}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  000100000 %r31,%r19,%zero  {op=0x020}
        BRU   br.ne 0x0ba188 {t=5}                   ; its only caller is this branch
        cmit
        cmit2
        ;;
