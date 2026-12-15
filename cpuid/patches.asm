; The words a plant changes, beside the words they replace
;
; CMS 4.5.2, 0x0a8448-0x0a8458, 0x0a8478-0x0a8488, 0x0a8498-0x0a84a8.
;     # the read and write cells, and the words they replace, come out of
;     python3 tools/cms-map cms-4.5.2.image --patches
;     # the stride and floor cells, in the form the image holds them, out of
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a8478-0x0a8488 --dialect listing
;     python3 tools/cms-asm build cpuid/patches.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each group is one of the stock handler's with a single word replaced, so this file assembles
; to the planted code rather than to what the image holds at these addresses; the comment on
; each changed line carries the word it replaced. The widened top and the fall-through together
; admit leaves the stock brackets refused. The replaced load's selector 4 reaches CMS's private
; memory, 16 reaches guest physical memory, and 28 is the store side of that private space, so
; one changed word takes a read out of CMS memory and the other puts a write into it. The middle
; piece holds the two cells that decide which address a leaf names, and with both planted the
; leaf number carries the address shifted right two.

.dialect listing
.org 0x0a8448
        ALU0  subil %sink,%r0,0x9085ffff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00} ; planted: the same test, now against the widened top
        imm32 0x9085ffff                             ; planted: the top of the leaf range, widened
                                                     ; was 0x80860007
        ;;
        ALU0  addi %r41,%r25,4
        BRU   br 0x0a8458 {t=4}                      ; planted: falls through to the next group instead of rejecting
                                                     ; was 0xae0150ac
        ;;

; ---- 0x0a8458-0x0a8478 omitted: the range base's test, a call, and the leaf's rebasing ----
.org 0x0a8478
        ALU1  shli %r35,%r60,2                       ; planted: four bytes a record, where the stock stride is sixteen
                                                     ; was 0x0938fc04
        ALU0  addi %r25,%r25,-112
        ;;
        ALU1  addi %r34,%r35,0                       ; planted: the record's address, with no table base under it
                                                     ; was 0x1008a367
        ALU0  nop  {op=0x148}
        ;;

; ---- 0x0a8488-0x0a8498 omitted: the handler's own work between the cells ----
.org 0x0a8498
        LSU   ld %r0,[%r34] ; sel=16                 ; planted: the same load, reading selector 16
                                                     ; was 0x2500048b
        ALU1  addi %r38,%r34,8
        ;;
        LSU   st [%r34],%r3 ; sel=28                 ; planted: a store, which is what writes
                                                     ; was 0x2500c4a3
        ALU1  sub %sink,%r26,%zero
        ;;
