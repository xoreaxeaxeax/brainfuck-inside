; Increments or decrements one register per entry and returns to the dispatch loop
;
; CMS 4.5.2, 0x1060d0-0x1061d0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1060d0-0x1061d0 --dialect listing --out decoder/register-map.asm
;     python3 tools/cms-asm build decoder/register-map.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The x86 opcode that reaches an entry gives its register a guest name: `0x40` reaches `0x1060d8`
; and increments `%r0`, which is therefore EAX, and `0x44` reaches `0x106158` and increments
; `%r4`, ESP. Each form writes the condition and leaves the guest's `CF` as it was, which is what
; x86 `INC` and `DEC` do.

.dialect listing
.org 0x1060d0

; ---- %r0, the guest's EAX ----
        ALU0  inc16.c %r0,%r0,{lo8=0x01}             ; the upper 16 bits are left as they are
        BRU   br 0x114700 {t=4}                      ; back to the dispatch loop
        ;;                                           ; end of the group
        ALU0  inc32.c %r0,%r0,1                      ; the 32-bit form, which x86 opcode 0x40 reaches through row 3
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r0,%r0,{lo8=0x01}             ; and the two decrements, in the same order
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r0,%r0,1                      ; x86 opcode 0x48 reaches both of them
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r1, ECX ----
        ALU0  inc16.c %r1,%r1,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r1,%r1,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r1,%r1,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r1,%r1,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r2, EDX ----
        ALU0  inc16.c %r2,%r2,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r2,%r2,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r2,%r2,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r2,%r2,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r3, EBX ----
        ALU0  inc16.c %r3,%r3,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r3,%r3,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r3,%r3,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r3,%r3,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r4, ESP ----
        ALU0  inc16.c %r4,%r4,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r4,%r4,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r4,%r4,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r4,%r4,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r5, EBP ----
        ALU0  inc16.c %r5,%r5,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r5,%r5,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r5,%r5,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r5,%r5,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r6, ESI ----
        ALU0  inc16.c %r6,%r6,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r6,%r6,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r6,%r6,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r6,%r6,1
        BRU   br 0x114700 {t=4}
        ;;

; ---- %r7, EDI ----
        ALU0  inc16.c %r7,%r7,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  inc32.c %r7,%r7,1
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec16.c %r7,%r7,{lo8=0x01}
        BRU   br 0x114700 {t=4}
        ;;
        ALU0  dec32.c %r7,%r7,1
        BRU   br 0x114700 {t=4}
        ;;
