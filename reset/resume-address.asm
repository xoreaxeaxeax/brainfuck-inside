; Loads the descriptor's resume address and three words beside it
;
; Boot ROM bank 0, in place at 0x3ff0000; the window is 0x3ff2308-0x3ff2338.
;     # the assembler reads an address range only for a CMS image, so cut the window
;     dd if=rom.bin of=w.bin bs=1 skip=$((0x72308)) count=$((0x30))
;     python3 tools/cms-asm emit w.bin --base 0x3ff2308 --dialect listing --out reset/resume-address.asm
;     python3 tools/cms-asm build reset/resume-address.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The base is set to 0x400 at `0x3ff2100`, which is where the descriptor sits, and whether that
; assignment reaches this block is a question about the paths between them rather than about these
; loads. Off that base the offsets 24, 32 and 36 are 0x418, 0x420 and 0x424, past the last row of
; the chapter's descriptor table. Nothing in the window reads any of the four words it loads, and
; the one from offset 36 is read at `0x3ff2358`.

.dialect listing
.org 0x3ff2308

; ---- the four offsets, and the four loads ----
        ALU1  addi %r43,%r50,20                      ; descriptor offset 0x14, the resume address
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  addi %r42,%r50,32                      ; and three more offsets off the same base
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r55,[%r43] ; sel=20                ; loaded into %r55; sel= names the address space this access touches
        ALU1  addi %r41,%r50,36
        ;;
        LSU   ld %r44,[%r42] ; sel=20                ; whose words the chapter's table does not name
        ALU1  addi %r40,%r50,24
        ;;
        LSU   ld %r45,[%r41] ; sel=20
        ALU1  nop  {op=0x148}
        ;;
        LSU   ld %r46,[%r40] ; sel=20                ; and the word at offset 24
        ALU1  nop  {op=0x148}
        ;;
