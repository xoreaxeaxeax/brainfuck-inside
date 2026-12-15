; Reads one (start, end) pair out of the sixteen-entry first-megabyte region table
;
; CMS 4.4.0#3, 0x0a7c70-0x0a7cc0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0xa7c70-0xa7cc0 --dialect listing --out isa/region-table-index.asm
;     python3 tools/cms-asm build isa/region-table-index.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The table's base is a constant in the operation itself, `0x0018255c`, which is past this build's
; `data_start` — so the disassembler decodes no instruction there and the table reads as words.
; `%r40` arrives as the entry number, `%r41` as a two-bit code the rest of the routine switches on
; and `%r42` as the three-bit page class. The entry's two words are addressed twice over, by
; `scaled_index8` and by a shift of three with four added, and the two agree: the stride is eight
; bytes and the second word sits four past the first. Both loads take selector 4, CMS's own data
; space. This is the head of the routine at `0x0a7c70-0x0a8080` that calls the per-page setter
; `page-class-range.asm` covers.

.dialect listing
.org 0x0a7c70
L_0a7c70:

; ---- the table's base, and the caller's two codes ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %sp,%sp,-16
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r41,%r41,3                       ; the caller's code, kept to two bits
        ALU0  addil %r39,%zero,0x0018255c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}   ; the table base, built from %zero
        imm32 0x0018255c
        ;;

; ---- the entry's two words, addressed twice over ----
        LSU   st [%sp],%r25 ; sel=12
        ALU1  scaled_index8 %r36,%r40,%r39           ; base + entry x 8: the first word of the pair
        ;;
        ALU1  shli %r37,%r40,3                       ; the same entry x 8, this time as a shift
        ALU0  subi %sink,%r41,1                      ; %sink discards the result and keeps the condition it sets
        ;;
        ALU1  addk %r34,%r37,%r39,+4  {op=0x009}     ; base + entry x 8 + 4: the second word, so an entry is two words
        ALU0  or %r35,%r40,%zero                     ; the entry number, kept across the loads that overwrite %r40
        ;;

; ---- both words loaded, and the class the caller passed ----
        LSU   ld %r40,[%r36] ; sel=4                 ; the range's first address
        ALU1  rdsr %r25,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ;;
        LSU   ld %r38,[%r34] ; sel=4                 ; the range's last address
        ALU1  ori %r45,%zero,8
        ALU0  andi %r42,%r42,7                       ; the page class, kept to the three bits the map byte holds
        BRU   br.eq 0x0a7ce8 {t=5}                   ; a branch cannot read a condition its own group sets; the nearest compare above is the subi at 0x0a7c98
        cmit
        ;;
