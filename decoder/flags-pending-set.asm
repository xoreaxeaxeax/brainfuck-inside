; Sets one bit in each of two cells of on-die local data where an EFLAGS word has bit 8 or bit 16 set
;
; CMS 4.5.2, 0x090a50-0x090aa0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x90a50-0x90aa0 --dialect listing --out decoder/flags-pending-set.asm
;     python3 tools/cms-asm build decoder/flags-pending-set.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The word in %r40 is the one `flags-change-test.asm` installs into sr0 in the group above its
; branch here, and this is that branch's only caller. One mask covers bits 8 and 16 together, so
; either reaches the same two stores and neither cell records which. The two cells are read back
; elsewhere: index 170 through selector 5, index 49 through selector 21. Which architectural flag
; sits at bit 8 and which at bit 16 is not shown here, nor is what the rest of either cell holds,
; nor is whether a guest `POPF` reaches this site or the other one at 0x114650.

.dialect listing
.org 0x090a50
L_090a50:

; ---- the two bits, against the word about to take effect ----
        LSU   ldi %r36,[sel5:170]                    ; selector 5 reads on-die local data, at fixed index 170
        ALU1  or %r58,%r40,%zero
        ALU0  andil_2.c %sink,%r40,0x00010100  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 8 and 16
        imm32 0x00010100
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r38,sr59  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  ori %r34,%r36,1                        ; bit 0 over the word the group above loaded
        BRU   br.eq 0x090ae8 {t=5}                   ; past both stores where neither bit is set
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the two cells, each with one bit set ----
        LSU   ldi %r37,[sel21:49]                    ; selector 21 reads the same space, at fixed index 49
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  000100000 %r30,%r38,%zero  {op=0x020}
        imm32 0x00000000
        ;;
        LSU   sti [sel13:170],%r34                   ; selector 13 is the store side of selector 5
        ALU1  ori %r35,%r37,2                        ; bit 1 over the word two groups above
        ;;
        ALU0  andil_2.c %sink,%r41,0x00040000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00040000
        ;;
        LSU   sti [sel29:49],%r35                    ; selector 29 is the store side of selector 21
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x090af8 {t=5}
        cmit
        ;;
