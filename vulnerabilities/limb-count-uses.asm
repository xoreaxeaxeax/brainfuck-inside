; Carries the update header's two limb counts to the allocator and copies that many guest words into the block
;
; CMS 4.4.0#3, 0x0ab4d0-0x0ab4d8, 0x0ab530-0x0ab550, 0x0ab580-0x0ab5f0, 0x0ad190-0x0ad1c0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab4d0-0x0ab4d8 --dialect listing --out vulnerabilities/limb-count-uses-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab530-0x0ab550 --dialect listing --out vulnerabilities/limb-count-uses-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ab580-0x0ab5f0 --dialect listing --out vulnerabilities/limb-count-uses-3.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0ad190-0x0ad1c0 --dialect listing --out vulnerabilities/limb-count-uses-4.asm
;     python3 tools/cms-asm build vulnerabilities/limb-count-uses.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The last piece is the call site, and it loads two words out of its own frame at `%sp+0x38` and
; `%sp+0x3c`, selector 20 and so CMS's own memory, then hands them to 0x0ab4d0 in `%r42` and `%r44`.
; Those are the two offsets at which the update container's header declares its `r` and `s` limb
; counts. 0x0ab4d0 moves `%r42` into `%r18` and `%r44` into `%r19` and writes neither again, so the
; first limb count is the header's `r` and the second its `s`. `%r18` is the whole request the
; allocator receives, is stored at the returned block's +4, and is what the copy loop's counter is
; compared against, so one declared number sizes the allocation, is kept as the component's length
; and bounds the write into the block. The words copied in arrive at selector 48, the guest's own
; space, and nothing here reads one of them. Both calls reach the allocator at 0x0ab228, whose
; bound test and advance are in `arena-advance.asm`. What fills the frame the last piece reads is
; above every window here.

.dialect listing
.org 0x0ab4d0

; ---- the component routine's first group ----
L_0ab4d0:
        ALU1  addi %sp,%sp,-80
        ALU0  addi %r34,%sp,-44
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group

; ---- 0x0ab4d8-0x0ab530 omitted: the rest of the prologue, which spills the registers used below ----
.org 0x0ab530

; ---- the two arguments taken into the two count registers ----
        LSU   st [%r7],%r13 ; sel=28                 ; sel= names the address space this access touches
        ALU1  addi %r9,%r34,40
        cmit
        ;;
        LSU   st [%r8],%r12 ; sel=28
        ALU1  or %r19,%r44,%zero                     ; the second argument, kept as the second count
        cmit
        ;;
        LSU   st [%r9],%r11 ; sel=28  {t=4}
        ALU1  or %r16,%r43,%zero
        ALU0  or %r18,%r42,%zero                     ; the first argument, kept as the first count
        BRU   call 0x1310f8 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0ab550-0x0ab580 omitted: two calls that take neither count ----
.org 0x0ab580

; ---- the first allocation ----
        LSU   st [%r35],%r11 ; sel=28  {t=4}         ; sel= names the address space this access touches
        ALU1  or %r40,%r18,%zero                     ; the declared limb count, the allocator's whole request
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0ab228 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        cmit2
        ;;                                           ; end of the group
        ALU1  or %r17,%r40,%zero                     ; the block the allocator returned
        ALU0  or %r13,%zero,%zero                    ; the copy loop's counter, cleared
        cmit
        ;;
        ALU1  addi %r12,%r17,12                      ; the block's +12, where the body address sits
        ALU0  addi %r11,%r17,4                       ; the block's +4, where the length sits
        cmit
        ;;

; ---- the second allocation ----
        ALU0  or %r40,%r19,%zero                     ; the second declared count, the same request path
        BRU   call 0x0ab228 {t=4}
        cmit
        ;;
        ALU1  ori %r1,%zero,1
        ALU0  addi %r2,%r17,8
        cmit
        ;;

; ---- the count kept as the component's length ----
        LSU   st [%r11],%r18 ; sel=28                ; the same count, into the block's +4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%r2],%r1 ; sel=28
        ALU1  sub_2.c %sink,%r13,%r18                ; the counter against that same count
        cmit
        ;;
        LSU   ld %r12,[%r12] ; sel=20  {t=4}         ; the body address the allocator wrote at +12
        ALU1  addi %r0,%r17,4
        ALU0  or %r15,%r40,%zero                     ; the second block
        BRU   br.nb 0x0ab5f0 {t=7}                   ; taken when the counter already reached the count
        cmit
        cmit2
        ;;

; ---- the copy ----
L_0ab5d0:
        LSU   ld_2 %r1,[%r14] ; sel=48               ; a guest word, through the x86 TLB
        ALU1  addi %r13,%r13,1
        cmit
        ;;
        ALU1  sub_2.c %sink,%r13,%r18                ; the counter against the count again, the loop's only bound
        ALU0  addi %r14,%r14,4
        cmit
        ;;
        LSU   st [%r12],%r1 ; sel=28  {t=4}          ; into the block, four bytes at a time
        ALU1  addi %r0,%r17,4
        ALU0  addi %r12,%r12,4
        BRU   br.b L_0ab5d0 {t=7}
        cmit
        cmit2
        ;;

; ---- 0x0ab5f0-0x0ad190 omitted: the rest of the component routine and everything between it and its caller ----
.org 0x0ad190

; ---- the call site: the two header words, and the call that hands them on ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  addi %r1,%sp,56                        ; the frame's +0x38
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU1  scaled_index %r11,%r13,%r11
        ALU0  addi %r0,%sp,60                        ; and its +0x3c
        cmit
        ;;
        LSU   ld %r42,[%r1] ; sel=20                 ; the first count, out of CMS's own memory
        ALU1  or %r40,%r12,%zero
        cmit
        ;;
        LSU   ld %r44,[%r0] ; sel=20  {t=4}          ; and the second
        ALU1  scaled_index %r43,%r42,%r11
        ALU0  or %r41,%r11,%zero
        BRU   call 0x0ab4d0 {t=4}
        cmit
        cmit2
        ;;
