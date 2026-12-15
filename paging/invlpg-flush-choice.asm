; Tests one bit of a control cell and either invalidates one entry or calls the array-wide flush
;
; CMS 4.5.2, 0x08efe0-0x08f040.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x08efe0-0x08f040 --dialect listing --out paging/invlpg-flush-choice.asm
;     python3 tools/cms-asm build paging/invlpg-flush-choice.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r40` is the linear address the privilege check builds at `0x103840`, and nothing in this window
; writes it. Bit 4 of the cell at index 38 is CR4's page-size extension, the same bit the refill
; dispatch takes as one of its arguments. This block's only entry is the branch at `0x103850` and
; all three of its exits go to `0x0b8c30`.

.dialect listing
.org 0x08efe0
L_08efe0:

; ---- the control bit, and the branch on it ----
        LSU   ldi %r34,[sel21:38]                    ; cell 38, from on-die local data
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU1  andi_2.c %sink,%r34,16                 ; bit 4, with only the condition kept
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x02c}
        ALU1  wrsr sr59,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        BRU   br.eq L_08f010 {t=5}
        cmit
        ;;

; ---- the array-wide flush ----
        ALU0  nop  {op=0x148}
        BRU   call 0x138090 {t=4}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0b8c30 {t=4}
        ;;
L_08f010:

; ---- the probe, and the exit when it finds nothing ----
        LSU   probe_x86.b %r34,[%r40] ; sel=48  {op=0x008}  ; selector 48 is guest memory through the x86 TLB; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  sub %sink,%r34,%zero                   ; the probe's result, not the cell read above
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0b8c30 {t=5}
        ;;

; ---- the one entry invalidated ----
        LSU   sti [sel14:24],%zero                   ; the cell a refill installs its entry in
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0b8c30 {t=4}
        ;;
