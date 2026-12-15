; Merges a guest write at `+0x10` into the stored word and stores its top twelve bits
;
; CMS 4.5.2, 0x0a3840-0x0a3880.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a3840-0x0a3880 --dialect listing --out vulnerabilities/offset-10-merge.asm
;     python3 tools/cms-asm build vulnerabilities/offset-10-merge.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The one branch that reaches here is at 0x0a2f30, taken where the guest's register offset equals
; 16. The stored word arrives in `%r25`, the guest's data in `%r27`, the mask in `%r26` and the
; store's address in `%r30`, and none of the four is formed in this window. The mask reduces both
; words, the two are merged, and 0xfff00000 keeps bits 20 through 31 of the result before the
; store. Nothing here reads the lock bit, and the call reaches 0x0a6030, which is also what the
; lock-tested write path at 0x0a3690-0x0a3730 calls beside its own store
; [`poc/smram-sentinel/smram-control.asm`].

.dialect listing
.org 0x0a3840

; ---- the merge ----
L_0a3840:
        ALU1  andn %r42,%r25,%r26                    ; the stored word with the reachable bits cleared
        ALU0  and %r41,%r27,%r26                     ; the guest's data reduced to them
        ;;                                           ; end of the group
        ALU1  or %r40,%r41,%r42                      ; the two merged
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andil %r25,%r40,0xfff00000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; only bits 20 through 31 of the merge survive
        imm32 0xfff00000
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- the store and the call ----
        LSU   st [%r30],%r25 ; sel=28                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   call 0x0a6030 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0a2d50 {t=4}                      ; the shared epilogue
        cmit
        ;;
