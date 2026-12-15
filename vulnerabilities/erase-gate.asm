; Walks the firmware's own descriptor table and writes the slot an erase record uses
;
; CMS 4.4.0#3, 0x0aba00-0x0abb70.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0aba00-0x0abb70 --dialect listing --out vulnerabilities/erase-gate.asm
;     python3 tools/cms-asm build vulnerabilities/erase-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The descriptor records come out of per-part firmware data, copied into CMS memory through the
; flash window before this walk reads them. The slots the dispatch hands out stand at a 16-byte
; stride from 0x1c51e4, and the one a type-6 record claims, 0x1c5234, is the only one of the six
; that the copy bringing the records in does not clear. A first word that is already nonzero sends
; the walk past the record with no store, so on a build carrying no type-6 record neither the copy
; nor this walk writes 0x1c5234, and what stands there has never been read. What reads the gate
; afterward is outside this window.

.dialect listing
.org 0x0aba00

; ---- the dispatch on the record type ----
        ALU0  or %r39,%r0,%zero                      ; the record the slot will point at
        BRU   br.eq L_0aba78 {t=7}                   ; type 3, whose slot %r37 already holds
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        ALU0  subi_2.c %sink,%r60,1                  ; %r60 is the record type
        BRU   br.gt.s L_0abb00 {t=7}                 ; the types above 3 go there
        cmit
        ;;
        ALU0  addi %r37,%r37,-32                     ; back two slots, to slot 1
        BRU   br.eq L_0aba78 {t=7}                   ; and type 1 claims it
        cmit
        ;;
        ALU0  addil %r37,%zero,0x001c5204  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; descriptor slot 2
        imm32 0x001c5204
        cmit
        ;;
        ALU0  sub_2.c %sink,%r60,%zero
        BRU   br.gt.s L_0aba78 {t=7}                 ; type 2 claims that slot
        cmit
        ;;
        ALU0  addi %r37,%r37,-32                     ; back two slots again, to slot 0
        BRU   br.eq L_0aba78 {t=7}                   ; and type 0 claims it
        cmit
        ;;
L_0aba30:

; ---- stepping past a record that claims no slot ----
        ALU1  addi %r2,%r39,12                       ; the record's entry-count field, at +12
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   ld %r1,[%r2] ; sel=20                  ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  scaled_index2 %r60,%r1,%r1             ; the count times three
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  scaled_index %r38,%r60,%r38            ; twelve bytes an entry
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;

; ---- the end of the record stream, and the jump back for the next one ----
        ALU1  sub_2.c %sink,%r38,%r34                ; %r34 is the end of the record stream
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r40,%zero,%zero                    ; zero into the return register
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb 0x000000 {t=3}                   ; ret.nb
        cmit
        cmit2
        ;;
        ALU0  or %r0,%r38,%zero
        BRU   br 0x0ab9d8 {t=4}                      ; back above this window, for the next record
        cmit
        ;;
L_0aba78:

; ---- the slot's gate word, and the record's entry count ----
        ALU1  addi %r0,%r37,8                        ; the slot's +8 word
        ALU0  addi %r4,%r39,12
        cmit
        ;;
        LSU   ld %r5,[%r37] ; sel=20                 ; the word the store at the end writes
        ALU1  addi %r3,%r37,12                       ; the slot's +12 word
        cmit
        ;;
        LSU   ld %r58,[%r4] ; sel=20                 ; the record's entry count, at +12
        ALU1  sub_2.c %sink,%r5,%zero
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index2 %r2,%r58,%r58
        ALU0  or %r36,%zero,%zero                    ; the entry-length sum starts at zero
        BRU   br.ne L_0aba30 {t=7}                   ; a slot already holding a nonzero word is left alone
        cmit
        cmit2
        ;;

; ---- where the record's parameters land ----
        LSU   st [%r0],%r38 ; sel=28  {t=4}          ; the cursor, which the entry walk reads back
        ALU1  addi %r1,%r37,4                        ; the slot's +4 word
        ALU0  or %r40,%zero,%zero
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r3],%r39 ; sel=28                 ; the record's own address
        ALU1  scaled_index %r38,%r2,%r38
        cmit
        ;;
        LSU   ld %r59,[%r0] ; sel=20                 ; that cursor back, the first entry's address
        ALU1  sub %sink,%r38,%r34
        cmit
        ;;
        ALU0  sub_2.c %sink,%zero,%r58
        BRU   br.nb 0x000000 {t=1}                   ; ret.nb
        cmit
        ;;
        ALU0  or %r39,%zero,%zero                    ; the entry counter, starting at zero
        BRU   br.nb L_0abb48 {t=7}                   ; a record with no entries has nothing to sum
        cmit
        ;;
L_0abad0:

; ---- the sum over the record's entry lengths ----
        LSU   ld %r0,[%r59] ; sel=20  {t=4}          ; an entry's first word, its length
        ALU1  addi %r59,%r59,12                      ; twelve bytes to the next entry
        ALU0  addi %r39,%r39,1
        imm32 0x14b00000
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sub_2.c %sink,%r39,%r58
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        cmit2
        ;;
        ALU0  add %r36,%r36,%r0
        BRU   br.b L_0abad0 {t=7}
        cmit
        ;;
        ALU0  addi %r1,%r37,4
        BRU   br L_0abb48 {t=4}
        cmit
        ;;
L_0abb00:

; ---- the types above 3, and the list terminator ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  subi_2.c %sink,%r60,5
        ALU0  addil %r37,%zero,0x001c5224  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; descriptor slot 4
        imm32 0x001c5224
        cmit2
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq L_0aba30 {t=7}                   ; type 5 claims no slot
        cmit
        ;;
        ALU0  subi %sink,%r60,6                      ; the type-6 test, read by the branch two groups below
        BRU   br.lt.s L_0aba78 {t=7}                 ; type 4 claims slot 4
        cmit
        ;;
        ALU0  subil_2.c %sink,%r60,0x0000ffff  {op=0x1b7}  {rb=0}  {w=0}  {imm=0x00}  ; 0xffff ends the record list
        imm32 0x0000ffff
        cmit
        ;;
        ALU0  addi %r37,%r37,16                      ; one slot on, to the erase record's slot at 0x1c5234
        BRU   br.eq L_0aba78 {t=5}                   ; and type 6 claims it
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  ori %r40,%zero,1                       ; the only exit that returns nonzero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x000000 {t=3}                   ; ret.eq
        cmit
        cmit2
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br L_0aba30 {t=4}                      ; any other type steps past the record
        cmit
        ;;
L_0abb48:

; ---- the gate's value, and the two words stored into the slot ----
        ALU1  or %r60,%r1,%zero                      ; the slot's +4 address, where the record type was
        ALU0  sub_2.c %sink,%r36,%zero
        cmit
        ;;
        ALU1  sel_2.c2 %r1,%zero,1                   ; one unless the sum came out zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%r60],%r36 ; sel=28                ; the sum, into the slot at +4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st [%r37],%r1 ; sel=28  {t=4}          ; the gate, the slot's first word
        ALU1  or %r0,%r38,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0ab9d8 {t=4}
        cmit
        cmit2
        ;;
