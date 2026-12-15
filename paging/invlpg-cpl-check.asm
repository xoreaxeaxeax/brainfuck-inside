; Builds the linear address INVLPG invalidates and tests the current privilege level for zero
;
; CMS 4.5.2, 0x103840-0x103858.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x103840-0x103858 --dialect listing --out paging/invlpg-cpl-check.asm
;     python3 tools/cms-asm build paging/invlpg-cpl-check.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r33` and `%r25` are set before the window and `%r40` is read after it, by the
; `probe_x86.b %r34,[%r40]` at selector 48 inside `0x08efe0`. That target reads CR4 and tests
; bit 4, which chooses between invalidating the one entry the probe selects and calling the bulk
; flush at `0x138090`, so no entry is invalidated here. Nothing in the window sets `%r13`, and
; the operation at 0x103850 does not write it either: 13 is the field a destination would occupy
; and on base 0o04 it is the x86 `#GP` vector, the operation trapping when its two sources differ
; and leaving the register alone when they agree, measured on a part in this slot. So the window
; raises `#GP` when the level is non-zero rather than leaving an answer in a register, and that is
; what x86 specifies for `INVLPG` -- `#GP(0)` outside ring 0. The vector the field names and the
; polarity it fires on were measured on a part without reference to this window, and they come out
; at the architectural rule for the instruction the window handles.
; Which member of the `0f 01` group this is was settled
; before the window as well, in that group's handler for the thread's decode row
; (`../decoder/README.md`): `0x1084b0` for rows 4 and 5, `0x108528` for rows 6 and 7, whose
; branches at `0x1084d0` and `0x108548` are the only two references to this address.

.dialect listing
.org 0x103840
L_103840:

; ---- the linear address, and the context word ----
        ALU1  rdsr %r39,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the context word CMS loads the CS selector's RPL into
        ALU0  add %r40,%r33,%r25                     ; the addressing handler's offset plus the active data segment's base
        ;;                                           ; end of the group

; ---- the privilege level ----
        ALU0  andil %r38,%r39,0xc0000000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 31 and 30 are the current privilege level
        imm32 0xc0000000
        ;;
        ALU0  000100000 %r13,%r38,%zero  {op=0x020}   ; traps when %r38 differs from %zero; 13 is x86's #GP vector
        BRU   br 0x08efe0 {t=4}                      ; taken whatever the comparison found
        ;;
