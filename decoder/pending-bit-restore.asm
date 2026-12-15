; Sets a pending bit in one cell of on-die local data where the low four bits of the word it has just stored are nonzero
;
; CMS 4.5.2, 0x09f738-0x09f780.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x9f738-0x9f780 --dialect listing --out decoder/pending-bit-restore.asm
;     python3 tools/cms-asm build decoder/pending-bit-restore.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; This window is the tail of the routine `pending-handoff.asm` calls. The word stored into index 45
; is built by the loop above it, which sets one bit per guest debug register, and the mask here
; keeps exactly those four. Index 170 is read at selector 5 and written at selector 13, the same
; pair `flags-pending-set.asm` writes, and the bit this store puts back is bit 0 -- the bit the
; caller clears ahead of every delivery. What the caller reads as the call's return is the word
; this window leaves in %r40, and the comparison against index 49 decides whether the routine
; returns here or branches away.

.dialect listing
.org 0x09f738
L_09f738:

; ---- the walk's result, and its low four bits ----
        LSU   sti [sel29:45],%r39                    ; selector 29 is the store side of selector 21, at fixed index 45
        ALU1  andi_2.c %sink,%r39,15                 ; one bit per debug register the loop above walked
        ;;                                           ; end of the group
        LSU   ldi %r38,[sel5:170]                    ; selector 5 reads on-die local data, at fixed index 170
        ALU1  andi %r34,%r40,1
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x09f780 {t=5}                   ; past the store where all four bits are clear
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- bit 0 back into the pending cell ----
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  ori %r37,%r38,1                        ; bit 0 over the cell the group above loaded
        ;;
        LSU   ldi %r35,[sel21:49]                    ; index 49, whose bit 1 `pending-handoff.asm` tests
        ALU1  ori %r36,%r36,2
        ;;
        LSU   sti [sel13:170],%r37                   ; selector 13 is the store side of selector 5
        ALU1  sub %sink,%r35,%r36                    ; that cell against the bits this routine has or'd into %r36
        ;;

; ---- the return ----
        ALU1  sel.c2 %r40,%r34,%r40                  ; the four bits are nonzero here, so the word passes through
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x09f6f0 {t=4}
        ;;
