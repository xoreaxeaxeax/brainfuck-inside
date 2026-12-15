; Walks the guest page directory, bounds the map read and stores accessed and dirty bits back on CMS 4.4.0#3
;
; CMS 4.4.0#3, 0x11ccd8-0x11cdf0, 0x11ce50-0x11ce80, 0x11cf48-0x11cfb8, 0x11d0e8-0x11d120.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11ccd8-0x11cdf0 --dialect listing --out paging/refill-sites-4403-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11ce50-0x11ce80 --dialect listing --out paging/refill-sites-4403-2.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11cf48-0x11cfb8 --dialect listing --out paging/refill-sites-4403-3.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11d0e8-0x11d120 --dialect listing --out paging/refill-sites-4403-4.asm
;     python3 tools/cms-asm build paging/refill-sites-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The refill handler `vector-select-4403.asm` chooses for paging on with the remap active opens at
; 0x11ccd8, where `refill-walk.asm`, `install-entry.asm` and `accessed-dirty-stores.asm` open at
; 0x120178 on 4.5.2 and show these same four pieces. The present bitmap is eight words at
; 0x0022f338 against a word kept at 0x0022f204, 0x134 below it, where 4.5.2 keeps 0x002376f4 and
; 0x002375c0; the top of RAM is cell 96 of the space read at selector 21, against its 97. The three
; stores through selector 24 carry the words 0x244635d3, 0x044635d3 and 0x244631cb, and the second
; piece's store is reached only from the page-size test the first piece ends on.

.dialect listing

.org 0x11ccd8
L_11ccd8:

; ---- CR3, and the directory index ----
        LSU   ldi %r53,[sel5:157]                    ; CR3, from on-die local data at fixed index 157
        ALU1  addi %sp,%sp,-16
        ;;                                           ; end of the group
        LSU   ldi %r54,[sel5:158]
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%sp],%r50 ; sel=12                 ; sel= names the address space this access touches
        ALU1  shri %r51,%r50,22                      ; the linear address, down to the directory index
        ;;
        ALU0  addil %r55,%zero,0x0022f204  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022f204
        ;;
        ALU0  andil %r56,%r50,0xfffff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff000
        ;;
        LSU   ld %r57,[%r55] ; sel=20
        ALU1  scaled_index %r52,%r51,%r53            ; CR3 plus four times the index: the entry's address
        ;;
        ALU1  sub_2 %r54,%r52,%r57
        ALU0  000101000 %r52,%r56,%r54  {op=0x028}   ; nine opcode bits where a name would be: this encoding has none
        ;;

; ---- the bound the present bitmap's write sits behind ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r56,%r54,12                      ; that difference, down to a page index
        ALU0  subil %sink,%r54,0x000fffff  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}  ; an unsigned compare, and the branch below skips the write on one outcome
        imm32 0x000fffff
        ;;
        LSU   ldi %r50,[sel5:155]
        ALU1  shri %r53,%r56,5                       ; the word holding that page's bit, 32 pages to a word
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nbe L_11cd68 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU1  shli %r55,%r53,2                       ; four bytes to a word
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r51,%r55,0x0022f338  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0022f338
        ;;
        ALU1  001111011 %r54,%r56,11  {op=0x07b}     ; the 11 names the shift below instead of adding to the page index
        ALU0  ori %r57,%zero,1
        ;;
        LSU   ld %r54,[%r51] ; sel=20
        ALU1  shl %r56,%r57,%r54                     ; the count formed above, read before that load lands
        ;;
        ALU1  or %r57,%r56,%r54
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r51],%r57 ; sel=28                ; the present bitmap's word, written only past that compare
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
L_11cd68:

; ---- the directory entry, the page-size test, and the first write-back ----
        LSU   ld %r57,[%r52] ; sel=16                ; the entry, read guest-physical
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ldi %r55,[sel5:153]                    ; the page-size mask cell
        ALU1  andi %r56,%r57,1
        ALU0  or %r51,%r57,%zero
        imm32 0x14b00000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and %r54,%r57,%r55
        ALU0  000101000 %r14,%r56,%zero  {op=0x028}
        imm32 0x14b00000
        ;;
        ALU0  andil_2.c %sink,%r54,0x00000080  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 7 of the masked entry: the page size
        imm32 0x00000080
        ;;
        ALU0  xori %r53,%r57,32                      ; the entry with bit 5 toggled, on the 4 MiB path
        BRU   br.eq 0x11ce50 {t=5}                   ; the 4 KiB case, where the second piece opens
        ;;
        ALU1  or %r53,%r57,%r49                      ; the entry, %r49's bits set
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%r53,%r57                    ; set already: the branch below skips the store
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq L_11cdc8 {t=5}
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r52],%r53 ; sel=24                ; back where the selector-16 load read it
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
L_11cdc8:
        ALU0  addil %r52,%zero,0x0018ac5c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; this build's base for the cell the install reads, where 4.5.2 forms 0x00191f84
        imm32 0x0018ac5c
        ;;
        LSU   ld %r56,[%sp] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  andil %r54,%r51,0xffc00fff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffc00fff
        ;;
        LSU   ld %r51,[%r52] ; sel=4
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  andil %r55,%r56,0x003ff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x003ff000
        ;;

; ---- 0x11cdf0-0x11ce50 omitted: the entry masked, and a bit of a selector-20 table tested ----

.org 0x11ce50
L_11ce50:

; ---- the 4 KiB case's own write-back ----
        ALU1  rdsr2 %sink,sr53  {op=0x160}  {rb=50}  {w=3}  {imm=0xcb}  ; the condition the branch in the group below takes
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  and %r50,%r51,%r50                     ; not the condition the branch beside it takes
        BRU   br.eq 0x11cfc8 {t=5}                   ; away, past the store
        ;;
        ALU1  000100000 %r21,%r50,%zero  {op=0x020}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r52],%r53 ; sel=24
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x11cfc8 {t=4}                      ; and on to the same join
        cmit
        ;;

; ---- 0x11ce80-0x11cf48 omitted: another path's present-bitmap write, up to the map base load ----

.org 0x11cf48

; ---- the top of RAM, and the byte-per-page map behind it ----
        LSU   ldi %r50,[sel21:95]                    ; the byte-per-page map's base, in on-die local data
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r52],%r49 ; sel=13
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ldi %r57,[sel21:96]                    ; the top of RAM
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  shri %r51,%r49,12                      ; one byte to each 4 KiB page, so the index is the frame right 12
        ALU0  sub %sink,%r49,%r57                    ; the frame against it
        ;;
        ALU0  or_f1 %r57,%zero,{lo8=0x20}            ; 0x20, bit 5 set, placed before the branch
        BRU   br.nb L_11cf98 {t=5}                   ; above the top of RAM: past the map read
        ;;
        ALU1  add %r57,%r50,%r51
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld.b %r57,[%r57] ; sel=4  {op=0x050}   ; the map byte
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
L_11cf98:
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  zxtb %r50,%zero,%r57                   ; zero-extended
        ;;
        ALU1  xor %r49,%r49,%r50                     ; into the entry
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   sti [sel14:24],%r49                    ; the entry installed, at selector 14
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- 0x11cfb8-0x11d0e8 omitted: the large-page path, with a present-bitmap write of its own ----

.org 0x11d0e8
L_11d0e8:

; ---- and the large-page path's write-back ----
        LSU   ld %r57,[%r50] ; sel=16                ; the 4 MiB case's entry, guest-physical
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  or %r49,%r57,%r49                      ; %r49's bits set in it
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  sub %sink,%r57,%r49
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  andi %r52,%r57,1
        BRU   br.eq 0x11d120 {t=5}                   ; away, past the store
        ;;
        ALU1  000101000 %r14,%r52,%zero  {op=0x028}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and %r0,%r49,%r50  {t=3}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r50],%r49 ; sel=24                ; and back through the register the load read it with
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
