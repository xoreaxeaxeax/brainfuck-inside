; Compares the command nibble against its constants and branches away on each
;
; CMS 4.5.2, 0x100c58-0x100d58.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x100c58-0x100d58 --dialect listing --out ptt/command-doors-b.asm
;     python3 tools/cms-asm build ptt/command-doors-b.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The address all three doors in `command-doors-a.asm` branch to. Every constant the dispatcher
; at 0x100b20-0x100e40 compares the nibble in `%r11` against -- 0x20000000, zero, 0x10000000,
; 0x50000000 and 0xe0000000 -- is tested in this window, and a nibble matching none of them
; reaches 0x100d58. Nothing here writes `%r11`, so every test reads the word
; `command-doors-a.asm` copied into it, the command word the dispatcher takes from the guest's
; EDX.

.dialect listing
.org 0x100c58
L_100c58:

; ---- the nibble against 0x20000000 ----
        ALU0  oril %r1,%zero,0x20000000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x20000000
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r11,%r1                 ; the nibble, against 0x20000000
        ALU0  addil %r0,%zero,0x001af77c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the same word the first door reads
        imm32 0x001af77c
        cmit2
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_100cc8 {t=7}                   ; nibble 2
        cmit
        ;;

; ---- the zero test, and the branch that reaches the loader ----
        ALU0  sub %sink,%r11,%zero                   ; and against zero
        BRU   br.nbe L_100cf8 {t=7}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x100d28 {t=5}                   ; the zero nibble's own door, below
        cmit
        ;;

; ---- and against 0x10000000 ----
        ALU0  subil_2.c %sink,%r11,0x10000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; and against 0x10000000
        imm32 0x10000000
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x100d58 {t=7}                   ; 0x100d58, reached from five branches in this window
        cmit
        ;;

; ---- what a match runs: three calls, then the exit ----
        ALU0  nop  {op=0x148}
        BRU   call 0x0fed40 {t=4}                    ; 0x100d28 and 0x100d80 open with this same call
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r13,%zero                     ; the value %r41 held at the dispatcher's entry, saved at 0x100b60
        ALU0  addil %r42,%zero,0x00184460  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x100d28 passes 0x00184440 here instead
        imm32 0x00184460
        cmit2
        ;;
        ALU0  or %r41,%r12,%zero
        BRU   call 0x0ffe50 {t=4}                    ; this window holds 0x0ffe50's only call site
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   call 0x0fed90 {t=4}                    ; 0x100d48 and 0x100dd0 close with this same call
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x100c10 {t=4}                      ; 0x100c10 restores the saved registers and returns
        cmit
        ;;
L_100cc8:

; ---- one branch reads the word the first door read ----
        LSU   ld %r0,[%r0] ; sel=20                  ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  subil_2.c %sink,%r0,0x50000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; that word against 0x50000000
        imm32 0x50000000
        cmit
        ;;
        ALU0  sub %sink,%r12,%zero                   ; the value %r42 arrived with, against zero
        BRU   br.ne 0x100d58 {t=7}
        cmit
        ;;
        ALU0  sub_2.c %sink,%r13,%zero               ; and the value %r41 arrived with
        BRU   br.ne 0x100d58 {t=5}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x100c10 {t=7}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x100d58 {t=4}
        cmit
        ;;
L_100cf8:

; ---- two more constants, 0x50000000 and 0xe0000000 ----
        ALU0  subil %sink,%r11,0x50000000  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; the nibble against 0x50000000
        imm32 0x50000000
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x100e30 {t=5}                   ; 0x100e30 calls 0x1008e0
        cmit
        ;;
        ALU0  subil_2.c %sink,%r11,0xe0000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; and against 0xE
        imm32 0xe0000000
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x100d58 {t=7}                   ; equal falls through to the 0xE door below
        cmit
        ;;

; ---- what the 0xE nibble runs, which nothing branches to ----
        ALU0  nop  {op=0x148}
        BRU   call 0x0fedd8 {t=4}                    ; the image's only call of 0x0fedd8
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x100c10 {t=4}
        cmit
        ;;
L_100d28:

; ---- what the zero nibble runs: the loader, between the same two calls ----
        ALU0  nop  {op=0x148}
        BRU   call 0x0fed40 {t=4}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%r13,%zero
        ALU0  addil %r42,%zero,0x00184440  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 32 below the 0x184460 the 0x10000000 door passes
        imm32 0x00184440
        cmit2
        ;;
        ALU0  or %r41,%r12,%zero
        BRU   call 0x0ff790 {t=4}                    ; the loader's only call site, where the other door calls 0x0ffe50
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   call 0x0fed90 {t=4}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x100c10 {t=4}
        cmit
        ;;
