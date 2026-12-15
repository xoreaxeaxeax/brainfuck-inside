; Writes a counter, a tag stepping by 0x4000 and a zero into three device cells
;
; CMS 4.5.2, 0x138090-0x1380e8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x138090-0x1380e8 --dialect listing --out paging/bulk-flush.asm
;     python3 tools/cms-asm build paging/bulk-flush.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; What the cell at index 32 selects is not settled here. The outer counter's difference goes to
; `%sink`, which is how the condition a branch reads is written here, so the outer back-edge tests
; that counter against zero; nothing in the inner loop writes a condition the same way, so how
; many passes it runs is not readable from this window. `%r16` is written by an unnamed encoding
; inside the inner loop and read below the window, by the two stores at 0x138108 and 0x138110.

.dialect listing
.org 0x138090
L_138090:

; ---- the constants ----
        ALU1  ori %r41,%zero,1
        ALU0  ori %r42,%zero,3                       ; the outer counter
        ;;                                           ; end of the group
        ALU0  oril %r38,%zero,0x00004000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the tag's stride
        imm32 0x00004000
        ;;
L_1380a0:

; ---- the outer pass, and the inner count ----
        LSU   sti [sel14:32],%r42                    ; selector 14 is the store side of the device-cell space, at index 32
        ALU1  subi_2 %r42,%r42,1
        ALU0  ori %r39,%zero,16                      ; the inner count
        imm32 0x00000000
        ;;
L_1380b0:

; ---- the tag, and the entry zeroed ----
        LSU   sti [sel14:16],%r41                    ; index 16, the tag
        ALU1  add %r41,%r41,%r38
        ;;
        LSU   sti [sel14:24],%zero                   ; index 24, where a refill installs its entry
        ALU1  subi %r39,%r39,1
        ;;
        LSU   sti [sel14:16],%r41
        ALU1  010000000.w0 %r16,%r0,%r0  {op=0x080}  {t=5}  ; nine opcode bits where a name would be: this encoding has none
        ALU0  add %r41,%r41,%r38
        imm32 0x00000000
        ;;
        LSU   sti [sel14:24],%zero
        ALU1  subi %sink,%r42,0                      ; the outer counter, with its difference discarded
        ALU0  nop  {op=0x148}
        BRU   br.ne L_1380b0 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ge.s L_1380a0 {t=5}
        ;;
