; The ALU1 operation sharing the store-DMA opcode's nine bits, which no name is carried to
;
; CMS 4.5.2, 0x09c758-0x09c760.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x09c758-0x09c760 --dialect listing --out dma/opcode-064-alu1.asm
;     python3 tools/cms-asm build dma/opcode-064-alu1.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One bundle, one operation. Opcode `0x064` occurs exactly once in the image as an LSU operation,
; the store-DMA at `0x1873b0`; here the same nine bits sit in ALU1, where the renderer prints the
; bits rather than a name because the name was measured over LSU sites alone. The slot's operands
; are `%r16,%r0,%r30` and its type field reads 3.
;
; What the ALU1 form computes is UNKNOWN from one site. The bundle's other slot is a `nop`, and
; `cms-dis --xrefs 0x09c758` reports no bundle branching or calling here among the image's 10,814
; recorded targets, so the operation is reached by fall-through from `0x09c750`, whose
; `br.eq 0x09c7a0` leaves on the other pole.

.dialect listing
.org 0x09c758
        ALU1  001100100.w0 %r16,%r0,%r30  {op=0x064}  {t=3}
        ALU0  nop  {op=0x148}
        ;;
