; Stores a walked page-table entry back through selector 24 in the handler at module 0 slot 960 on CMS 4.4.0#3
;
; CMS 4.4.0#3, 0x17fcb0-0x17fe38.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x17fcb0-0x17fe38 --dialect listing --out paging/module-0-refill-4403.asm
;     python3 tools/cms-asm build paging/module-0-refill-4403.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The handler `accessed-dirty-stores.asm` opens at 0x1881b0 on 4.5.2, here at 0x17fcb0, which is
; module 0 slot 960 against slot 962 there, so every module-relative branch inside it names a slot
; two lower. The entry takes CR3 from cell 156 of the space read at selector 21, where that build
; reads 154, and the byte-per-page map's base from cell 95 against its 96. The directory entry is
; loaded guest-physical at selector 16 before the page-size test, the 4 KiB path loads the table
; entry the same way, and each path stores what it read back at 24, reads the byte-per-page map at
; 20 and installs the TLB entry at selector 14, index 24. The three
; stores carry the words 0x044636cf, 0x244635d3 and 0x044637cf, which are the words at this
; handler's counterpart sites on 4.5.2.

.dialect listing
.org 0x17fcb0

; ---- CR3, and the directory index ----
        LSU   ldi_2 %r51,[sel21:156]                 ; CR3, from on-die local data at fixed index 156
        ALU1  shri %r53,%r50,22                      ; the linear address's directory index
        ALU0  andil %r52,%r50,0xfffff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff000
        ;;                                           ; end of the group
        LSU   ldi_2 %r54,[sel21:154]
        ALU1  scaled_index %r51,%r53,%r51            ; index register times four onto CR3
        ;;
        LSU   ldi_2 %r56,[sel21:158]
        ALU1  shli %r53,%r50,10
        ;;
        LSU   ld_2 %r53,[%r51] ; sel=16              ; the directory entry, guest-physical
        ALU1  shri %r55,%r53,22
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r54,[sel21:153]
        ALU1  and %r52,%r53,%r54
        ALU0  000101000 %r52,%r52,%r56  {op=0x028}
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r55,[sel21:155]
        ALU1  scaled_index %r52,%r55,%r52            ; and the table index onto the frame
        ALU0  rdsr2 %r54,sr53  {op=0x160}  {rb=54}  {w=1}  {imm=0xd9}
        imm32 0x00000000
        ;;

; ---- the page-size test, then the table entry ----
        LSU   ldi_2 %r56,[sel21:151]
        ALU1  xori %r54,%r53,32                      ; the directory entry, bit 5 toggled
        ALU0  000101001 %r14,%r54,{lo8=0x00}  {op=0x029}
        BRU   op         {word=0xb08003e0}           ; br.s.m module=0,slot=992: the large-page path
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   ld_2 %r55,[%r52] ; sel=16              ; the table entry, guest-physical
        ALU1  rdsr2 %r50,sr54  {op=0x160}  {rb=55}  {w=3}  {imm=0xdf}
        ;;
        ALU1  and %r56,%r55,%r56
        ALU0  or %r53,%r55,%r49                      ; the table entry, %r49's bits set
        ;;
        LSU   ldi_2 %sink,[sel21:95]
        ALU1  shri %r56,%r56,12
        ALU0  or %r57,%r56,%r49
        BRU   op         {word=0xa88003d2}           ; br.eq.m module=0,slot=978
        cmit
        ;;

; ---- the two write-backs on the 4 KiB path ----
        LSU   st [%r51],%r54 ; sel=24                ; sel= names the address space this access touches
        ALU1  and %r0,%r54,%r51  {t=3}
        ALU0  cmpacci %r21,%r50,32
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r50,[sel21:96]                  ; the top of RAM, which 4.5.2 keeps at 97
        ALU1  sub %r51,%r53,%r55
        ;;
        ALU1  add %r56,%sink,%r56
        ALU0  or %r51,%r57,%r49
        ;;
        LSU   ldi_2 %r50,[sel6:168]
        ALU1  sub %r57,%r51,%r50
        ALU0  ori %r54,%r54,-7
        BRU   op         {word=0xa88003d8}           ; br.eq.m module=0,slot=984
        cmit
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  andi %r55,%r55,1
        ;;
        LSU   st [%r52],%r53 ; sel=24                ; and the table entry, the same way
        ALU1  cmpacci %r14,%r55,1
        ;;

; ---- that path's map read, install and return ----
        LSU   ld_2.b %r49,[%r56] ; sel=20  {op=0x040}  ; the byte-per-page map, read inside the handler
        ALU1  and %r52,%r51,%r54
        ;;
        LSU   ldi_2 %r49,[sel5:152]
        ALU1  xor %r55,%r52,%r49
        ;;
        LSU   st [%r50],%r52 ; sel=13
        ALU1  and %r51,%r53,%r49
        ALU0  subi %r49,%zero,-32
        BRU   op         {word=0xa68003ec}           ; br.nb.m module=0,slot=1004
        cmit
        ;;
        LSU   sti [sel14:24],%r55                    ; the TLB entry, installed on the 4 KiB path
        ALU1  nop  {op=0x148}
        ;;
        ALU1  wrsr sr1,%r48  {w=3}  {t=2}
        ALU0  cmpacci %r21,%r51,0
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x04800000}           ; ret.c2
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- the large-page path, and the write-back on it ----
        LSU   ldi_2 %r54,[sel21:95]
        ALU1  or %r55,%r53,%r49                      ; the directory entry again, %r49's bits set
        ALU0  andil %r50,%r50,0x003ff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x003ff000
        ;;
        LSU   ldi_2 %r50,[sel6:168]
        ALU1  or %r52,%r55,%r50
        ALU0  sub %r57,%r55,%r53
        imm32 0x00000000
        ;;
        ALU1  and_f1 %r57,%r53,{lo8=0x01}
        ALU0  and %r52,%r52,%r56
        ;;
        LSU   ldi_2 %r53,[sel5:96]
        ALU1  shri %r56,%r52,12
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  add %r54,%r54,%r56
        ALU0  000101001 %r14,%r57,{lo8=0x00}  {op=0x029}
        BRU   op         {word=0xa88003ea}           ; br.eq.m module=0,slot=1002
        cmit
        ;;
        LSU   st [%r51],%r55 ; sel=24                ; the large-page path's write-back
        ALU1  and %r0,%r55,%r51  {t=3}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        ALU0  andil %r51,%r55,0x003ff100  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x003ff100
        ;;
        LSU   ld_2.b %r49,[%r54] ; sel=20  {op=0x040}
        ALU1  sub %r53,%r52,%r53
        ;;
        LSU   st [%r50],%r52 ; sel=13
        ALU1  xor %r53,%r49,%r52
        ;;
        ALU0  subi %r49,%zero,-32
        BRU   op         {word=0xa68003ec}           ; br.nb.m module=0,slot=1004
        ;;
        LSU   sti [sel14:24],%r53                    ; and the install on that path
        ALU1  nop  {op=0x148}
        ;;
        ALU1  wrsr sr1,%r48  {w=3}  {t=2}
        ALU0  cmpacci %r21,%r51,0
        ;;
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x04800000}           ; ret.c2
        ;;
