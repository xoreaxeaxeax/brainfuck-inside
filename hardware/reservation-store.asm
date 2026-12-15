; Stores the clamped reservation size only where it differs from the one the shadow already holds
;
; CMS 4.5.2, 0x0a3818-0x0a3840.
;     python3 tools/cms-asm emit cms-4.5.2.image 0xa3818-0xa3840 --dialect listing --out hardware/reservation-store.asm
;     python3 tools/cms-asm build hardware/reservation-store.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Reached only from the clamp above it, which leaves four bounds applied in `%r36` and the same
; value shifted down by sixteen in `%r30`. The load reads the size the shadow holds and the compare
; puts the clamped value against it, so an equal pair leaves for 0x0a2d50 and never reaches the
; store or the recompute the branch below it enters. What the addresses in `%r32` and `%r31` are is
; formed above this window, and whether 0x0a2d50 reports anything to the guest is not shown here.

.dialect listing
.org 0x0a3818

; ---- the size the shadow holds, against the clamped one ----
        LSU   ld %r41,[%r32] ; sel=20                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU1  sub %sink,%r36,%r41                    ; the clamped value against the kept one
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0a2d50 {t=5}                   ; equal: no store, and no recompute
        ;;

; ---- the store, and the recompute it enters ----
        LSU   st.h [%r31],%r30 ; sel=28  {op=0x044}  ; the halfword the configuration field takes
        ALU1  or %r40,%r36,%zero
        ALU0  nop  {op=0x148}
        BRU   br 0x0a5a08 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
