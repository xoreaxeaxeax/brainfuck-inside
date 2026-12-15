; Walks the guest page directory, writes a present bitmap only past a bound, and tests the page size
;
; CMS 4.5.2, 0x120178-0x120290.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x120178-0x120290 --dialect listing --out paging/refill-walk.asm
;     python3 tools/cms-asm build paging/refill-walk.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; 0x120178, where this window opens, is the refill handler the chapter's vector patch installs for
; paging on with the remap active. The present bitmap's word address is the entry's address less a
; word read from 0x002375c0, that difference shifted right 17 and scaled by four onto 0x002376f4,
; so one word covers 32 pages of 4 KiB and a difference inside the 0x000fffff it is compared
; against indexes eight words from there. Which bit of that word a page reaches is formed by an
; encoding this project has not named, whose low byte names the shift beside it rather than
; carrying a value; the sweep at 0x0a16f0 reads the same eight words and takes each one's bits from
; bit 0 upward, a 4 KiB page to a bit and 0x20000 to a word, so bit n of word w stands for page
; 32w + n. The store at the end of the window puts the word back at the address the selector-16
; load read the entry from, through 24, that space's store side; the chapter names it as the first
; of the refill path's six accessed/dirty write-back sites.

.dialect listing
.org 0x120178

; ---- CR3, and the directory index ----
        LSU   ldi %r53,[sel5:155]                    ; CR3, from on-die local data at fixed index 155
        ALU1  addi %sp,%sp,-16
        ;;                                           ; end of the group
        LSU   ldi %r54,[sel5:156]
        ALU1  nop  {op=0x148}
        ;;
        LSU   st [%sp],%r50 ; sel=12                 ; sel= names the address space this access touches
        ALU1  shri %r51,%r50,22                      ; the linear address, down to the directory index
        ;;
        ALU0  addil %r55,%zero,0x002375c0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002375c0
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
        LSU   ldi %r50,[sel5:153]
        ALU1  shri %r53,%r56,5                       ; the word holding that page's bit, 32 pages to a word
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_120208 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        ALU1  shli %r55,%r53,2                       ; four bytes to a word
        ALU0  nop  {op=0x148}
        ;;
        ALU0  addil %r51,%r55,0x002376f4  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x002376f4
        ;;
        ALU1  001111011 %r54,%r56,11  {op=0x07b}     ; the 11 names the shift below instead of adding to the page index
        ALU0  ori %r57,%zero,1
        ;;
        LSU   ld %r54,[%r51] ; sel=20
        ALU1  shl %r56,%r57,%r54                     ; the count formed above, read before that load lands
        ;;
        ALU1  or %r57,%r56,%r54
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r51],%r57 ; sel=28                ; the present bitmap's word, written only past that compare
        ALU1  nop  {op=0x148}
        ;;
L_120208:

; ---- the directory entry, and the page-size test ----
        LSU   ld %r57,[%r52] ; sel=16                ; the entry, read guest-physical
        ALU1  nop  {op=0x148}
        ;;
        LSU   ldi %r55,[sel5:151]                    ; the page-size mask cell
        ALU1  andi %r56,%r57,1
        ALU0  or %r51,%r57,%zero
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and %r54,%r57,%r55                     ; the permission bits against it
        ALU0  000101000 %r14,%r56,%zero  {op=0x028}
        imm32 0x00000000
        ;;
        ALU0  andil_2.c %sink,%r54,0x00000080  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 7, with the value discarded and only the condition kept
        imm32 0x00000080
        ;;
        ALU0  xori %r53,%r57,32
        BRU   br.eq 0x1202f0 {t=5}
        ;;
        ALU1  or %r53,%r57,%r49
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sub %sink,%r53,%r57
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq L_120268 {t=5}
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r52],%r53 ; sel=24
        ALU1  nop  {op=0x148}
        ;;
L_120268:
        ALU0  addil %r52,%zero,0x00191f84  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00191f84
        ;;
        LSU   ld %r56,[%sp] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  andil %r54,%r51,0xffc00fff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffc00fff
        ;;
        LSU   ld %r51,[%r52] ; sel=4
        ALU1  nop  {op=0x148}
        ALU0  andil %r55,%r56,0x003ff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x003ff000
        ;;
