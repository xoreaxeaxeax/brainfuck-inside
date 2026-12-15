; Links one record into a bucket, the index the low ten bits of the record's key
;
; CMS 4.5.2, 0x0fe058-0x0fe0c0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0fe058-0x0fe0c0 --dialect listing --out ptt/bucket-insert.asm
;     python3 tools/cms-asm build ptt/bucket-insert.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The address a record arrives at in `%r40` is one nothing in this window writes, and the base
; at 0x001aee68 reads zero in the image itself. The unnamed encoding beside the first store
; traps when its two source registers hold the same value, measured on silicon in both
; arithmetic slots at this width, so a base still zero traps there instead of indexing. The
; head that lands at +0 is loaded at selector 20, CMS's private memory, so what a record keeps
; from this routine is a CMS heap address.

.dialect listing
.org 0x0fe058
L_0fe058:

; ---- the key, and the table's base ----
        ALU1  addi %r5,%r40,16                       ; sixteen into the record, where the key sits
        ALU0  nop  {op=0x148}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  addil %r6,%zero,0x001aee68  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; where the bucket table's base is kept
        imm32 0x001aee68
        cmit
        ;;
        LSU   ld %r4,[%r5] ; sel=20                  ; the key; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   ld %r3,[%r6] ; sel=20  {t=4}           ; the table's base
        ALU1  nop  {op=0x148}
        ALU0  andil %r2,%r4,0x000003ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the key's low ten bits, so one of 1,024 buckets
        imm32 0x000003ff
        cmit2
        ;;

; ---- the index, scaled into the slot's address ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r0,%r2,%r3               ; the slot's address
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        cmit2
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the record to the front of the bucket ----
        LSU   ld %r1,[%r0] ; sel=20                  ; the head the bucket had
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        LSU   st [%r40],%r1 ; sel=28                 ; which goes into the record's first word
        ALU1  000101000 %r31,%r3,%zero  {op=0x028}   ; nine opcode bits where a name would be: this encoding has none
        cmit
        ;;
        LSU   st [%r0],%r40 ; sel=28  {t=4}          ; and the record becomes the head
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret  ; the two callers are 0x0f69c0 and 0x0fbb90
        cmit
        cmit2
        ;;
