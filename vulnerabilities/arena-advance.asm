; Tests a limb count against the arena limit and advances the cursor by four times it plus sixteen
;
; CMS 4.4.0#3, 0x0ab240-0x0ab2a8.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab240-0x0ab2a8 --dialect listing --out vulnerabilities/arena-advance.asm
;     python3 tools/cms-asm build vulnerabilities/arena-advance.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The cursor and the limit are two adjacent words in CMS's own memory, and the request arrives in
; `%r40`. At the two call sites the DSA component routine at 0x0ab4d0 makes, that request is a limb
; count the update header declares at +0x38 and +0x3c. The bound test adds the request to the cursor
; unscaled and compares the sum against the limit. The advance adds four times the request plus
; sixteen to the same cursor and stores it back, so the quantity written is not the quantity tested.

.dialect listing
.org 0x0ab240

; ---- the arena's control pair ----
        LSU   st [%r41],%r13 ; sel=28  {t=4}         ; sel= names the address space this access touches
        ALU1  rdsr %r14,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addil %r13,%zero,0x001c526c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the control pair: the cursor, then the limit
        imm32 0x001c526c
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   st [%r39],%r12 ; sel=28
        ALU1  addi %r37,%r13,4
        cmit
        ;;

; ---- the request in limbs, and the request in bytes ----
        LSU   ld %r36,[%r13] ; sel=20                ; the cursor
        ALU1  scaled_indexi %r12,%r40,16             ; four times the limb count plus sixteen, the byte quantity
        cmit
        ;;
        LSU   ld %r35,[%r37] ; sel=20                ; the limit
        ALU1  add %r34,%r40,%r36                     ; the limb count added to that same cursor, unscaled
        cmit
        ;;

; ---- the bound test ----
        LSU   st [%r38],%r11 ; sel=28
        ALU1  sub_2.c %sink,%r34,%r35                ; the unscaled sum against the limit
        cmit
        ;;
        ALU0  or %r11,%r40,%zero
        BRU   br.be L_0ab280 {t=7}                   ; skips the failure call below
        cmit
        ;;
        ALU0  or %r40,%zero,%zero                    ; zero into the register the call below tests
        BRU   call 0x0ab200 {t=4}
        cmit
        ;;
L_0ab280:

; ---- the advance ----
        ALU1  wrsr sr58,%r14  {op=0x068}  {w=3}  {imm=0x3b}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld %r3,[%r13] ; sel=20                 ; the same cursor the test read
        ALU1  addi %r1,%sp,8
        cmit
        ;;
        LSU   ld %r14,[%sp] ; sel=20
        ALU1  add %r6,%r12,%r3                       ; and the byte quantity added to it
        cmit
        ;;
        LSU   ld %r12,[%r1] ; sel=20
        ALU1  addi %r2,%sp,4
        cmit
        ;;
        LSU   st [%r13],%r6 ; sel=28                 ; the advanced cursor, stored back
        ALU1  addi %r4,%r3,16
        cmit
        ;;
