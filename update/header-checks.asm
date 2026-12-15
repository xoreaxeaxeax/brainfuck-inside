; Rejects an update file whose header fails any of five tests
;
; CMS 4.5.2, 0x0b0170-0x0b0280.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b0170-0x0b0280 --dialect listing --out update/header-checks.asm
;     python3 tools/cms-asm build update/header-checks.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The first group loads the word the magic test compares into `%r34` off the stack frame, the four
; later tests read theirs from the same frame, and the count the last one compares against arrives
; in `%r15` from outside this window; nothing here writes the frame or that count. 0x795b6151 is the only check the
; container's head gets. The mask 27 covers bits 0, 1, 3 and 4, so requiring a field to equal it
; constrains four bits and leaves bit 2 between them free. Adding 0xe0c2a486 is subtracting
; 0x1f3d5b7a, so the field required to be at most 1 past that constant admits two values,
; 0x1f3d5b7a and 0x1f3d5b7b. Every test that fails writes status 3 and leaves through 0x0ae380,
; so a caller cannot tell which one it was.

.dialect listing
.org 0x0b0170

; ---- the container's first word ----
        LSU   ld %r34,[%sp] ; sel=20  {t=4}          ; the word every later test is compared against
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000                             ; the group's immediate word, unread by any slot in it
        cmit2
        ;;

; ---- the magic test ----
        ALU0  subil_2.c %sink,%r34,0x795b6151  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; compare against the magic
        imm32 0x795b6151
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0b0198 {t=7}                   ; match -> continue
        cmit
        ;;
        ALU0  ori %r40,%zero,3                       ; status 3
        BRU   br 0x0ae380 {t=4}                      ; the shared exit
        cmit
        ;;
L_0b0198:

; ---- a field masked, and required to equal the mask ----
        ALU1  addi %r36,%sp,16
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r35,[%r36] ; sel=20                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  andi %r34,%r35,27                      ; keep four bits
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  subi_2.c %sink,%r34,27                 ; and require all four set
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0b01d0 {t=7}                   ; all four set -> continue
        cmit
        ;;
        ALU0  ori %r40,%zero,3                       ; status 3
        BRU   br 0x0ae380 {t=4}                      ; the shared exit
        cmit
        ;;
L_0b01d0:

; ---- a field required to exceed 127 ----
        ALU1  addi %r14,%sp,8
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r34,[%r14] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  subi_2.c %sink,%r34,127                ; compare against 127
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_0b0200 {t=7}
        cmit
        ;;
        ALU0  ori %r40,%zero,3                       ; status 3
        BRU   br 0x0ae380 {t=4}                      ; the shared exit
        cmit
        ;;
L_0b0200:

; ---- a field offset by a constant, required to be at most 1 ----
        ALU1  addi %r36,%sp,48
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r35,[%r36] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU0  addil %r34,%r35,0xe0c2a486  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; offset the field
        imm32 0xe0c2a486
        cmit
        ;;
        ALU1  subi_2.c %sink,%r34,1                  ; and require at most 1
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.be L_0b0238 {t=7}
        cmit
        ;;
        ALU0  ori %r40,%zero,3                       ; status 3
        BRU   br 0x0ae380 {t=4}                      ; the shared exit
        cmit
        ;;
L_0b0238:

; ---- a byte length converted to words, against the count passed in ----
        ALU1  addi %r11,%sp,12
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r36,[%r11] ; sel=20
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  addi %r35,%r36,3                       ; round up
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  shri %r34,%r35,2                       ; bytes to words
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  sub_2.c %sink,%r15,%r34                ; against the count the caller passed in
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0b0278 {t=7}                   ; counts agree -> continue
        cmit
        ;;
        ALU0  ori %r40,%zero,3                       ; status 3
        BRU   br 0x0ae380 {t=4}                      ; the shared exit
        cmit
        ;;
L_0b0278:
        ALU1  addi %r13,%sp,64
        ALU0  nop  {op=0x148}
        cmit
        ;;
