; Copies a caller's exception vector and error code out of the two registers they arrive in and branches on the vector
;
; CMS 4.5.2, 0x0912a0-0x091320.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x912a0-0x91320 --dialect listing --out decoder/exception-entry.asm
;     python3 tools/cms-asm build decoder/exception-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Seven sites reach this address to deliver an x86 exception, and the two registers they set are a
; vector and its error code. The vector is what the comparisons read: against 1 and against 10
; here, and against 3, 0 and 1 again in the block the window ends at, so a different branch leaves
; for each. Four cells of on-die local data are cleared along the way, at indexes 111, 49, 46 and
; 45, three of them past the second branch.

.dialect listing
.org 0x0912a0

; ---- the vector and the error code a caller sets ----
L_0912a0:
        LSU   ldi %r29,[sel5:142]
        ALU1  or %r28,%r41,%zero                     ; the error code
        ALU0  or %r27,%r40,%zero                     ; the vector, and what every test below reads
        imm32 0x00000000
        ;;                                           ; end of the group

; ---- a field of sr55, and one cell cleared ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr3 %r36,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  andi_2.c %sink,%r29,8
        imm32 0x00000000
        ;;
        ALU1  ori %r34,%zero,17
        ALU0  andi %r35,%r36,120
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  000100000 %r31,%r35,%zero  {op=0x020}  ; nine opcode bits where a name would be: this encoding has none
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x02c}
        ALU1  or %r30,%zero,%zero
        ;;
        LSU   sti [sel29:111],%zero                  ; selector 29 writes on-die local data, at fixed index 111
        ALU1  ori %r25,%zero,1
        ;;

; ---- the pair into two operations with no name ----
        ALU1  000101011 %r31,%r28,-1  {op=0x02b}
        ALU0  000110000 %r31,%r34,%r27  {op=0x030}
        ;;

; ---- the vector tested ----
        ALU0  subi %sink,%r27,1                      ; against 1, x86's #DB vector
        BRU   br.ne 0x0911e0 {t=5}
        ;;
        ALU0  or %r24,%r8,%zero
        BRU   br.eq 0x091358 {t=5}
        ;;

; ---- three more cells cleared ----
        LSU   sti [sel29:49],%zero                   ; index 49, the cell `pending-handoff.asm` tests bit 1 of
        ALU1  nop  {op=0x148}
        ;;
        LSU   sti [sel29:46],%zero
        ALU1  subi %sink,%r27,10                     ; the vector against 10
        ALU0  andil %r23,%r23,0xfffdffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffdffff
        ;;
        LSU   sti [sel29:45],%zero
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x091368 {t=5}
        cmit
        ;;
