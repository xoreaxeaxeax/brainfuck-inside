; Tests one record's thirteen-bit field and sends that record's index and the caller's address to a shared routine
;
; CMS 4.5.2, 0x0907f0-0x090850.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0907f0-0x090850 --dialect listing --out decoder/record-index.asm
;     python3 tools/cms-asm build decoder/record-index.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The listing cannot tie the constant 14 to the address 0x002380b8 the load reads: the records
; those two describe are sixteen bytes apart from a base of 0x00237fd8, which this window never
; names, and the shift and add that turn the index back into an address sit at the ten loads of
; cell 229 at selector 5, none of them in this routine. The two stores write neighboring cells of
; on-die local data, and nothing in the window reads either back. Nothing writes %r40 either, so
; the address stored first is the one the caller left there. The branch below those stores goes to
; a routine reached from ten sites, and what the thirteen bits count is not visible here.

.dialect listing
.org 0x0907f0

; ---- the record, and the field the mask keeps ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  addil %r60,%zero,0x002380b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; record 14
        imm32 0x002380b8
        ;;                                           ; end of the group
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld %r60,[%r60] ; sel=4                 ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU0  andil %r60,%r60,0x00001fff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00001fff
        ;;

; ---- the compare, and the return it feeds ----
        ALU1  sub %sink,%r60,%zero
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  ori %r60,%zero,14                      ; the index of the record read above
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x000000 {t=1}                   ; ret.eq
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- the two cells, then the shared routine ----
        LSU   sti [sel13:230],%r40
        ALU1  nop  {op=0x148}
        ;;
        LSU   sti [sel13:229],%r60
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0e7d88 {t=4}
        ;;
