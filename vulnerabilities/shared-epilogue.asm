; Restores the registers the config-space routine saved and leaves -1 in `%r40` with no store on the way
;
; CMS 4.5.2, 0x0a2d50-0x0a2dd0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a2d50-0x0a2dd0 --dialect listing --out vulnerabilities/shared-epilogue.asm
;     python3 tools/cms-asm build vulnerabilities/shared-epilogue.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; This is where the routine serving guest reads and writes of configuration space ends: 91 branches
; target 0x0a2d50, all of them between 0x0a2a88 and 0x0a4470 and inside that one routine, and two of
; the 91 are the lock-bit tests on the `+0x72` write path
; (`poc/smram-sentinel/smram-control.asm`). The groups here load `%r25` through `%r46` back from the
; frame, put 80 bytes back on the stack pointer and leave -1 in `%r40`; the link register takes the
; first word loaded, which is why the return four groups later goes where the caller left it. No
; operation in the window stores, so a path that branches here has already made whatever write it
; was going to make.

.dialect listing
.org 0x0a2d50

; ---- the frame, and the link register out of its first word ----
L_0a2d50:
        ALU1  addi %r36,%sp,16
        ALU0  nop  {op=0x148}
        ;;
        ALU1  addi %r59,%sp,36
        ALU0  addi %r60,%sp,32
        ;;
        LSU   ld %r25,[%r36] ; sel=4                 ; sel= names the address space this access touches
        ALU1  addi %r58,%sp,40
        ;;
        LSU   ld %r46,[%r60] ; sel=4
        ALU1  wrsr sr58,%r25  {w=3}  {t=2}           ; the link register, from the word loaded two groups up
        ;;
        LSU   ld %r35,[%r59] ; sel=4
        ALU1  addi %r45,%sp,44
        ;;
        LSU   ld %r34,[%r58] ; sel=4
        ALU1  addi %r44,%sp,48
        ;;
        LSU   ld %r33,[%r45] ; sel=4
        ALU1  addi %r43,%sp,52
        ;;
        LSU   ld %r32,[%r44] ; sel=4
        ALU1  addi %r42,%sp,56
        ;;
        LSU   ld %r31,[%r43] ; sel=4
        ALU1  addi %r41,%sp,60
        ;;
        LSU   ld %r30,[%r42] ; sel=4
        ALU1  addi %r39,%sp,64
        ;;
        LSU   ld %r29,[%r41] ; sel=4
        ALU1  addi %r38,%sp,68
        ;;
        LSU   ld %r28,[%r39] ; sel=4
        ALU1  addi %r37,%sp,72
        ;;
        LSU   ld %r27,[%r38] ; sel=4
        ALU1  addi %r36,%sp,76
        ;;
        LSU   ld %r26,[%r37] ; sel=4
        ALU1  nop  {op=0x148}
        ;;
        LSU   ld %r25,[%r36] ; sel=4
        ALU1  addi %sp,%sp,80                        ; the 80 bytes the prologue took
        ALU0  ori %r40,%zero,-1                      ; and -1, which every path through here returns
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
