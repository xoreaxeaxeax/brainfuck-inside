; Chooses between two refill handlers on the remap flag, once for paging on and once for paging off
;
; CMS 4.5.2, 0x126e88-0x126ee0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x126e88-0x126ee0 --dialect listing --out paging/vector-select-a.asm
;     python3 tools/cms-asm build paging/vector-select-a.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Two blocks, each reached from somewhere else: nothing in the window branches to the second.
; Whether paging is on is settled by which block is entered, so the only flag tested here is the
; remap one in `%r44`, which nothing in the window writes. The four addresses the two blocks
; choose among are the four refill handlers the chapter's vector patch installs.

.dialect listing
.org 0x126e88
L_126e88:

; ---- paging on: a module-space handler, or 0x120178 under the remap ----
        ALU0  addil %r38,%zero,0x04001e10  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x04001e10
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r44,%zero                   ; the remap flag, against zero
        ALU0  addil %r39,%zero,0x00120178  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00120178
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r38,%r39                  ; the pair narrowed to one address
        ALU0  nop  {op=0x148}
        BRU   br 0x126f38 {t=4}                      ; to the write, with the choice in %r40
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
L_126eb0:

; ---- paging off: 0x11fe10, or 0x11ff50 under the remap ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  addil %r38,%zero,0x0011fe10  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0011fe10
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sub %sink,%r44,%zero
        ALU0  addil %r39,%zero,0x0011ff50  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0011ff50
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r40,%r38,%r39
        ALU0  nop  {op=0x148}
        BRU   br 0x126f38 {t=4}
        cmit
        ;;
