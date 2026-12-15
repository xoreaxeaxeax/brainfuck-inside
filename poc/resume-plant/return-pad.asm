; Returns through the link register at the end of a run of nops the loader branches into
;
; Boot ROM bank 0, stage 4, copied to 0x0521c8 and run there; the windows are 0x052f60-0x052f70, 0x057278-0x057298.
; The loader copies stage 4 from window +0x5414 to 0x0521c4, so bank +0x761b0 runs at 0x052f60
; and bank +0x7a4c8 at 0x057278, which is where `bootchain --stage 4` prints these two groups.
;     # `bootchain --list` gives each stage's offset in the 64 KiB window
;     dd if=rom.bin of=w1.bin bs=1 skip=$((0x761b0)) count=$((0x10))   # the site that branches in
;     python3 tools/cms-asm emit w1.bin --base 0x052f60 --dialect listing --out poc/resume-plant/return-pad-1.asm
;     dd if=rom.bin of=w2.bin bs=1 skip=$((0x7a4c8)) count=$((0x20))   # the pad
;     python3 tools/cms-asm emit w2.bin --base 0x057278 --dialect listing --out poc/resume-plant/return-pad-2.asm
;     python3 tools/cms-asm build poc/resume-plant/return-pad.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `sr58` is the link register (`../../hardware/README.md`), and nothing in the pad writes it, so a
; transfer into any of the pad's groups leaves through whatever `sr58` held on entry. The site in
; the first range writes `sr58` and branches into the pad in one group, and the stack word the load
; in that group brings in is not what `sr58` takes: all of a group's slots issue together and an
; operand read takes the value the register held before the group (`../../isa/README.md`).
; `reset/trampoline.asm` holds another site that writes `sr58` and branches here, and the word it
; writes is the guest-written resume address.

.dialect listing
.org 0x052f60

; ---- the site that sets the link register and branches in ----
        LSU   ld %r25,[%sp] ; sel=20  {t=4}          ; sel= names the address space this access touches, here CMS's private memory
        ALU1  wrsr sr58,%r25  {w=3}  {t=2}           ; the link register takes the %r25 the group started with
        ALU0  addi %sp,%sp,16
        BRU   br 0x057270 {t=4}                      ; into the pad, at the nop group one
                                                     ; bundle ahead of the second range below
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;                                           ; end of the group

; ---- 0x052f70-0x057278 omitted: the rest of stage 4, ending in the nop group at 0x057270
;      that the branch above enters at, one bundle ahead of the range below ----
.org 0x057278

; ---- the pad, and the return at its end ----
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret  ; leaves through sr58
        cmit
        ;;
