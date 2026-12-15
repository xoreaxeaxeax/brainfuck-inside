; Stores the ROM-control register's low byte into the shadow at `+0xA1`
;
; CMS 4.3.4, 0x0a3f10-0x0a3f40.
;     # cms-4.3.4-padded.image, NOT cms-4.3.4.image: both names are files in the evidence tree,
;     # and only the padded one identifies as 4.3.4. The unpadded extract is 1,200,769 bytes
;     # against 1,782,401, reports `build UNKNOWN` with 4.4.03 default bounds, and decodes
;     # this address as `ld.b %r60,[%r5] sel=20` -- a different operation in a different
;     # routine. The padded image's code_start is 0x7d000 where the default is 0x8e000, so an
;     # offset-equals-address read of the extract lands 0x11000 away from the named address.
;     python3 tools/cms-asm emit cms-4.3.4-padded.image 0x0a3f10-0x0a3f40 --dialect listing --out vulnerabilities/rom-control-copy.asm
;     python3 tools/cms-asm build vulnerabilities/rom-control-copy.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `sr54` is the ROM-control register, the same special register the 4.5.2 routine reads, and the
; destination 0x0023001d is +0xA1 of the shadow base 0x0022ff7c that the dispatcher forms at
; 0x0a3ce8 before branching here on a requested offset of 0xA0. The register's low eight bits are
; stored whole: no mask reduces them and no second composition runs, so the shadow byte a read of
; that offset returns is what the register held. CMS 4.5.2 keeps six bits at the same offset and
; composes a second byte under one test [`bank-select-read.asm`].

.dialect listing
.org 0x0a3f10

; ---- the register, and where its byte goes ----
L_0a3f10:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr2 %r40,sr54  {op=0x160}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the ROM-control register
        ALU0  addil %r41,%zero,0x0023001d  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; +0xA1 of the shadow
        imm32 0x0023001d
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;

; ---- the store ----
        LSU   st.b [%r41],%r40 ; sel=28  {op=0x044}  ; sel= names the address space this access touches
        ALU1  addi %sp,%sp,48
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
