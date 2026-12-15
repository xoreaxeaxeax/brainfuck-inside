; Adds one to a word in CMS's own memory, in bundles of all four header types
;
; CMS 4.5.2, 0x0f9970-0x0f99b0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0f9970-0x0f99b0 --dialect listing --out isa/bundle-packing.asm
;     python3 tools/cms-asm build isa/bundle-packing.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; A word of space 4, CMS's own memory, is read through %r36, has one added to it, and goes back
; to the address it came from. Which slot's word carries the bundle header follows from the type:
; the first arithmetic slot in types 0, 2 and 3, and the load/store slot in type 1. In the two
; 128-bit groups the first word holds the branch, where a group that does not commit holds a
; 32-bit immediate there instead. Where the store through %r39 lands is not established here.
; `rdsr2` is the opcode table's name for 0x160, a bank-2 special-register read, and that reading
; fits the sites whose destination is a general register and whose `rb` field is zero; where the
; destination is `%sink` and `rb` is set, as it is here, the two source fields are general
; registers tested against each other and the printed `sr44` is `%r44`, which the shift above
; writes. That split is taken from the opcode's two populations and has not been run on a part.

.dialect listing
.org 0x0f9970

; ---- the word, and one added to it ----
        ALU1  shri %r44,%r58,12
        ALU0  nop  {op=0x148}                        ; the header is this word's top three bits, so the slot cannot be dropped
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld %r37,[%r36] ; sel=20                ; sel= names the address space this access touches
        ALU1  rdsr2 %sink,sr44  {op=0x160}  {rb=45}  {w=3}  {imm=0xb7}  ; %sink keeps only the condition, which the branch below reads
        cmit
        ;;
        ALU0  addi %r34,%r37,1                       ; the only 64-bit type with a branch brings ALU0 and nothing else
        BRU   br.ne 0x0f9a30 {t=5}
        cmit
        ;;

; ---- another store, then the word back ----
        LSU   st [%r39],%r38 ; sel=28                ; the load's selector plus eight, that space's store side
        ALU1  sub %sink,%r35,%zero                   ; a test of %r35 against zero, since %zero reads as zero
        cmit
        ;;
        LSU   st [%r36],%r34 ; sel=28  {t=4}         ; the word the load read, back at the address it came from
        ALU1  nop  {op=0x148}                        ; a store beside a branch needs the 128-bit type, which has both arithmetic slots
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0f9a90 {t=5}
        cmit
        cmit2
        ;;

; ---- the call out ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}  ; cmit2 is bit 31 of this word, nop or not
        ALU1  or %r41,%r26,%zero
        ALU0  nop  {op=0x148}
        BRU   call 0x0fd980 {t=4}
        cmit
        cmit2
        ;;
