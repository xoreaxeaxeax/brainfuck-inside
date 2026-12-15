; Fetches the ModRM byte and masks its reg field for the one opcode two table rows send to the same body
;
; CMS 4.5.2, 0x1033e8-0x103440.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1033e8-0x103440 --dialect listing --out decoder/group-1a-handler.asm
;     python3 tools/cms-asm build decoder/group-1a-handler.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two entries, one body. `0x1033e8` is the word in row 3's `0x8f` entry at `0x18d730` and
; `0x103428` is the word in row 2's at `0x18d330` -- the table is based at `0x18c8f4` with 256
; four-byte entries to a row, so `0x18d330` is `0x18c8f4 + 2*0x400 + 4*0x8f`. Both words occur
; exactly once each as an aligned word in the whole image, and `cms-dis --xrefs` reports no bundle
; branching or calling to either, so the table is the only way in. The two entries differ in one
; thing: the constant `addil` puts in `%r35`, `0x00101bda` against `0x00101bd9`. Neither constant
; is a branch target in this image and the two differ by one, so they read as a tag or an index
; the shared body passes on rather than an address [INFERRED]. What they index is UNKNOWN; the
; callee at `0x101e60` is reached from at least one other site, so reading that callee's use of
; `%r35` would settle it.
;
; The body fetches one byte at selector 49 and masks it with `0x38`, bits 5:3 -- the ModRM reg
; field, which is the field x86 subdivides opcode `8f` by [INFERRED, from the mask and from the
; chapter's identification of the row]. `addi %r34,%r34,1` and `addi %r24,%r24,1` in the same
; bundle advance two cursors by one byte each. The exit at `0x103340` has exactly one reference in
; the image, the `br` in this window.

.dialect listing
.org 0x1033e8
        ALU0  addil %r35,%zero,0x00101bda  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00101bda
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br L_103400 {t=4}
        ;;
        ALU1  000110000 %r13,%r37,%r24  {op=0x030}
        ALU0  nop  {op=0x148}
        ;;
L_103400:
        LSU   ld_2.b %r46,[%r34] ; sel=49  {op=0x040}
        ALU1  addi %r34,%r34,1
        ALU0  addi %r24,%r24,1
        imm32 0x00000000
        ;;
        ALU1  and_f1 %r46,%r46,{lo8=0x38}
        ALU0  or.b %r31,%r46,%zero  {op=0x138}
        ;;
        ALU0  000100000.b %r6,%r46,%zero  {op=0x020}
        BRU   call 0x101e60 {t=4}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x103340 {t=4}
        ;;
        ALU0  addil %r35,%zero,0x00101bd9  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00101bd9
        ;;
        ALU0  000110000 %r13,%r37,%r24  {op=0x030}
        BRU   br L_103400 {t=4}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
