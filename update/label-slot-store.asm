; Stores the low byte of its argument into the slot a counter picks, and writes the counter back one higher
;
; CMS 4.5.2, 0x138d40-0x138dc0.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x138d40-0x138dc0 --dialect listing --out update/label-slot-store.asm
;     python3 tools/cms-asm build update/label-slot-store.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x001f18cc is the address the chapter's table names 76 bytes past the arena limit, and this
; routine reaches it through `scaled_index` at 0x138d70 -- a base an index runs from, not a word
; read at a fixed offset. Three operations in this image name that base and no others do: this
; one, which stores, and two that index it and load, `scaled_index %r39,%r40,%r0` at 0x154180
; feeding `ld %r6,[%r39]` at 0x154198, and `scaled_index %r58,%r59,%r3` at 0x159f38 feeding
; `ld %r2,[%r58]` at 0x159f50, whose result goes straight into `sub_2.c %sink,%r2,%r40` at
; 0x159f58. Both load sites bound their index with the same selector slot 144 this one keeps the
; counter in. So a writer who reaches the array changes what a later comparison finds, which is a
; weaker primitive than a store through a pointer the array holds; nothing here loads a pointer
; out of it.
;
; The counter decides how far the array is written: `subi_2.c %sink,%r59,31` at 0x138d50 sets the
; condition the branch at 0x138d88 reads, so slots 0 through 31 take the store and a counter past
; 31 falls into the path at 0x138d90 instead.
;
; CMS 4.4.0#3 carries the same routine in eight bundles at 0x131128-0x131178, against this one's
; ten, over the base 0x001e9a8c and selector slot 149. The two differences are a frame and an
; inlined error path: 4.4.0#3 branches away on a counter past 31 with 0x00187928 in %r40, where
; that image holds the string "\nsch_new_label: WARNING: Out of label space.", and 4.5.2 builds a
; 16-byte frame, spills 0x001cb188 to it and branches to 0x1386b0. The name the chapter's table
; uses is 4.4.x's: 4.5.2 carries no `sch_*` symbol, and 0x001cb188 is past that image's end, so
; nothing in the 4.5.2 half names the routine. It is the same code by its shape -- the counter in
; a selector slot, the bound at 31, the two tables indexing each other -- and not by a string this
; image holds.

; one line per slot, each the disassembler's own text for that operation;
; `cms-asm build` needs no image
.dialect listing
.org 0x138d40

; ---- the counter, the argument, and the base ----
L_138d40:
        LSU   ldi %r59,[sel20:144]  {t=4}            ; the counter lives in a selector slot, not in the array
        ALU1  addi %r5,%r40,28                       ; offset 28 of the caller's argument
        ALU0  addil %r2,%zero,0x001f18cc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}   ; the array, 76 bytes past the arena limit
        imm32 0x001f18cc
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  subi_2.c %sink,%r59,31                 ; 31 is the last slot the store reaches
        ALU0  addil %r0,%zero,0x001cb188  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}   ; what the error path is handed, past this image's end
        imm32 0x001cb188
        cmit2
        ;;
        LSU   ld %r4,[%r5] ; sel=20  {t=4}           ; the word at offset 28
        ALU1  shli %r3,%r59,2                        ; the counter times four
        ALU0  addi %sp,%sp,-16                       ; a 16-byte frame, for the error path only
        imm32 0x00000000
        cmit2
        ;;

; ---- the slot's address, and the byte that goes in it ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  scaled_index %r2,%r59,%r2              ; base plus index: the slot's own address
        ALU0  zxtb %r58,%zero,%r4                    ; the low byte of that word is what is stored
        imm32 0x00000000
        cmit2
        ;;
        ALU0  addil %r1,%r58,0x001e1528  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}    ; a second table, indexed by the byte itself
        imm32 0x001e1528
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.be L_138da0 {t=7}                   ; at or below 31, take the store
        cmit
        ;;

; ---- past 31, where no slot is written ----
        LSU   st [%sp],%r0 ; sel=28  {t=4}           ; the pointer onto the frame
        ALU1  addi %r40,%r0,-36                      ; a second pointer, 36 bytes below it
        ALU0  nop  {op=0x148}
        BRU   br 0x1386b0 {t=4}                      ; and out, without storing
        cmit
        cmit2
        ;;

; ---- the store, and the counter one higher ----
L_138da0:
        LSU   st [%r2],%r58 ; sel=28                 ; slot[counter] takes the byte
        ALU1  addi %r0,%r59,1                        ; the counter, one higher
        cmit
        ;;
        LSU   st.b [%r1],%r59 ; sel=28  {op=0x044}   ; and the second table takes the counter, byte-wide
        ALU1  nop  {op=0x148}
        cmit
        ;;
        LSU   sti [sel28:144],%r0  {t=4}             ; the counter back to its slot
        ALU1  addi %sp,%sp,16
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        cmit2
        ;;
