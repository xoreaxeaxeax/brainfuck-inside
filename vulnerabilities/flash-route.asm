; Carries the three call sites that take a command nibble to the flash page programmer
;
; CMS 4.4.0#3, 0x0aeb68-0x0aeb80, 0x0fbbb0-0x0fbbc0, 0x0fd8e8-0x0fd900.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aeb68-0x0aeb80 --dialect listing --out vulnerabilities/flash-route-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0fbbb0-0x0fbbc0 --dialect listing --out vulnerabilities/flash-route-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0fd8e8-0x0fd900 --dialect listing --out vulnerabilities/flash-route-3.asm
;     python3 tools/cms-asm build vulnerabilities/flash-route.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The nibble test at 0x0fd8e8 sits inside the command dispatcher at 0x0fd710, which a `WRMSR` of
; 0x80868040 enters; 0x0fbbb0 sits inside 0x0fb9b8 and 0x0aeb70 inside 0x0ae8d0, so each call site
; stands in the routine the call before it reached. The constant the nibble is compared against,
; 0xe0000000, is 0xE in a word's top four bits, and what puts it there is not shown here. No step
; on the route is indirect and no step reads a pointer out of memory; the programmer's address
; occurs nowhere in the image as data, which rules out a stored pointer reaching it instead.

.dialect listing
.org 0x0aeb68

; ---- hop 3: into the page programmer, behind a test ----
        ALU0  or %r41,%r13,%zero
        BRU   br.eq 0x0aeb80 {t=7}                   ; the other outcome goes past the call below
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  or %r42,%r14,%zero
        BRU   call 0x0ac0c0 {t=4}
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0aead0 {t=4}
        cmit
        ;;

; ---- 0x0aeb80-0x0fbbb0 omitted: the rest of the routine that calls the programmer ----
.org 0x0fbbb0

; ---- hop 2: the middle routine's call ----
        LSU   st [%r1],%r0 ; sel=28  {t=4}           ; sel= names the address space this access touches
        ALU1  ori %r41,%zero,15                      ; 15 in the second argument
        ALU0  or %r40,%r11,%zero
        BRU   call 0x0ae8d0 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0fbbc0-0x0fd8e8 omitted: the rest of the middle routine, and the dispatcher's other paths ----
.org 0x0fd8e8

; ---- hop 1: the nibble, and the call it reaches ----
        ALU0  subil_2.c %sink,%r11,0xe0000000  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; the command nibble against 0xE
        imm32 0xe0000000
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x0fd938 {t=7}                   ; any other nibble leaves here
        cmit
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0fb9b8 {t=4}
        cmit
        ;;
