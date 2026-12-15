; Walks one array of 224-byte records against each of the guest's two words and stores a count for each walk
;
; CMS 4.4.0#3, 0x12aaa0-0x12ac38.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x12aaa0-0x12ac38 --dialect listing --out msr/longrun-level-counts.asm
;     python3 tools/cms-asm build msr/longrun-level-counts.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The LongRun write gate branches here with the guest's two words in `%r0` and `%r2`, each already
; held to at most 100 (`longrun-window-bounds.asm`). Two walks run over one array: both start at
; 0x0022f4b4, both add 0xe0 to their pointer, and both load the record's first byte and put it
; against a guest word. The first puts it against `%r0` and counts in `%r42`, bounded by the cell
; at 0x00226d0c; the second puts it against `%r2` and counts in `%r43`, which held that bound and
; is set to zero before the second walk starts, bounded by the same cell read again. A second cell
; at 0x00217678 is put against the first walk's counter. What leaves is `%r42` stored at 0x0021772c
; and `%r43` at 0x00250fe4, so the two counts reach memory and neither guest word does. No
; operation here masks either word to seven bits or extracts a field from it. Each walk's exit
; answers one of two comparisons issued in the same group, and which of the two decides a given exit
; is not settled from this window. The five cells named above sit past the 4.4.0#3 extract's last
; byte, 0x1b2261, and are run-time memory.

.dialect listing
.org 0x12aaa0

; ---- the cells and the stride both walks use ----
L_12aaa0:
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU1  rdsr %r36,sr58  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the return the gate was entered with
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r35,%zero,0x00226d0c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the cell that bounds each walk
        imm32 0x00226d0c
        ;;
        ALU0  addil %r45,%zero,0x00217678  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a second cell, put against the first walk's counter
        imm32 0x00217678
        ;;
        LSU   ld %r43,[%r35] ; sel=4                 ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  addil %r44,%zero,0x0022f4b4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the array's base, the first walk's pointer
        imm32 0x0022f4b4
        ;;
        LSU   ld %r41,[%r45] ; sel=4
        ALU1  sub %sink,%zero,%r43
        ALU0  or %r42,%zero,%zero                    ; the first walk's counter, at zero
        imm32 0x14b00000
        ;;
        ALU0  011001011 %r40,%zero,0xe0  {op=0x0cb}  ; 0xe0, what each walk adds to its pointer
        BRU   br.lt.s L_12ab68 {t=5}
        ;;

; ---- the second walk's setup, against the word the guest wrote as EDX ----
L_12aae8:
        ALU0  addil %r40,%zero,0x00226d0c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00226d0c
        ;;
        ALU0  addil %r60,%zero,0x0022f3f0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0xc4 below the array's base
        imm32 0x0022f3f0
        ;;
        LSU   ld %r35,[%r40] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%zero,%r35
        ALU0  001110000 %r31,%r43,%r42  {op=0x070}
        ;;
        ALU0  or %r43,%zero,%zero                    ; the bound's register, now the second walk's counter
        BRU   br.ge.s L_12ab98 {t=5}
        ;;
        ALU0  addil %r34,%r60,0x000000c4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the array's base, reached from the address above
        imm32 0x000000c4
        ;;
        ALU1  or %r45,%zero,%zero
        ALU0  011001011 %r40,%zero,0xe0  {op=0x0cb}
        ;;
        LSU   ld.b %r45,[%r34] ; sel=4  {op=0x050}   ; the first record's first byte
        ALU1  or %r41,%r35,%zero
        ;;
        ALU1  add %r35,%r34,%r40                     ; the next record
        ALU0  sub %sink,%r2,%r45                     ; the word the guest wrote as EDX against that byte
        ;;
        ALU0  or %r44,%r34,%zero
        BRU   br.nb L_12ab98 {t=5}
        ;;

; ---- the second walk's loop ----
L_12ab38:
        ALU1  or %r45,%zero,%zero
        ALU0  addi %r43,%r43,1                       ; the second walk's counter steps
        ;;
        LSU   ld.b %r45,[%r35] ; sel=4  {op=0x050}
        ALU1  sub %sink,%r43,%r41
        ALU0  or %r44,%r35,%zero
        imm32 0x14b00000
        ;;
        ALU0  sub %sink,%r2,%r45
        BRU   br.ge.s L_12ab98 {t=5}
        ;;
        ALU0  add %r35,%r35,%r40                     ; and its pointer, by the stride
        BRU   br.b L_12ab38 {t=5}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br L_12ab98 {t=4}
        ;;

; ---- the first walk's body, against the word the guest wrote as EAX ----
L_12ab68:
        ALU1  or %r45,%zero,%zero
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld.b %r45,[%r44] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%r0,%r45                     ; the word the guest wrote as EAX against that byte
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  sub %sink,%r42,%r41                    ; and the counter against the second cell
        BRU   br.b L_12ac10 {t=5}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb L_12aae8 {t=5}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br L_12ac10 {t=4}
        ;;

; ---- the two counts stored, and the return ----
L_12ab98:
        ALU0  addil %r41,%zero,0x00226d0c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00226d0c
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r40,[%r41] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  rdsr3 %r35,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  001110000 %r31,%r40,%r43  {op=0x070}
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r41,%zero,0x0021772c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; where the first walk's count goes
        imm32 0x0021772c
        ;;
        ALU0  addil %r40,%zero,0x00250fe4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and where the second's goes
        imm32 0x00250fe4
        ;;
        LSU   st [%r41],%r42 ; sel=12                ; the first walk's count
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r40],%r43 ; sel=12                ; the second walk's count
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x12a670 {t=4}
        ;;
        ALU1  sbb %r0,%r0,%r0  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  wrsr sr58,%r36  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr3 sr55,%r35  {op=0x1e8}  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   op         {word=0x80800075}           ; ret %lr0,b0
        cmit
        ;;

; ---- the first walk's step ----
L_12ac10:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  addi %r42,%r42,1                       ; the first walk's counter steps
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;
        ALU1  sub %sink,%r42,%r43
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ge.s L_12aae8 {t=5}
        ;;
        ALU0  add %r44,%r44,%r40                     ; and its pointer, by the stride
        BRU   br L_12ab68 {t=4}
        ;;
