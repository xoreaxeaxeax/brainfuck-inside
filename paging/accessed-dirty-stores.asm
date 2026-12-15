; Stores a walked page-table entry back through selector 24, the store side of the space its load read
;
; CMS 4.5.2, 0x1202f0-0x120320, 0x120588-0x1205c0, 0x1881b0-0x188338.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1202f0-0x120320 --dialect listing --out paging/accessed-dirty-stores-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x120588-0x1205c0 --dialect listing --out paging/accessed-dirty-stores-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1881b0-0x188338 --dialect listing --out paging/accessed-dirty-stores-3.asm
;     python3 tools/cms-asm build paging/accessed-dirty-stores.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Five of the six accessed/dirty write-back sites the refill path holds; `refill-walk.asm` holds
; 0x120260. The page-size test that file ends on sends the 4 KiB case to 0x1202f0, where
; `%r52` and `%r53` arrive from its window and nothing here writes them, so the store puts back the
; word that window or-ed with `%r49`, and it sends the 4 MiB case to 0x120588 with the entry
; address in `%r50`. The third window belongs to another walk of the same tables: the directory
; entry loaded at 0x1881d0 reaches the store at 0x188230 as the `xori` leaves it, with bit 5
; toggled, the table entry loaded at 0x188210 reaches the store at 0x188268 or-ed with `%r49`, and
; that walk's large-page path stores the directory entry through `%r51` again at 0x1882f0, with
; `%r49`'s bits set in place of the toggle. Every store here names
; selector 24 against the selector 16 its load names, and each sits beside an `and` whose
; destination field holds `%r0`.
;
; That second walk is the refill handler for paging on with the legacy-window remap off, entered at
; 0x1881b0, which the chapter's vector patch installs as the module-space address 0x04001e10. Both
; of the conversions `vector-select-b.asm` publishes reach the same place: shifted right three the
; immediate is 0x8003c2, module 0 slot 962, and module 0 is 0x1863a0, so slot 962 is 0x1881b0; and
; the 0xfc1863a0 that file adds to a module-space slot address carries 0x04001e10 to 0x1881b0 as
; well. The third window opens there: 0x1881b0 reads CR3 from [sel21:154], indexes the guest page
; directory with the linear address and loads the directory entry guest-physical, and each of the
; handler's two paths then reads the byte-per-page map, stores the entry CMS keeps and installs the
; TLB entry before returning. `module-0-refill-4403.asm` is the same handler on 4.4.0#3.

.dialect listing

.org 0x1202f0
L_1202f0:

; ---- the 4 KiB case's own write-back ----
        ALU1  rdsr2 %sink,sr53  {op=0x160}  {rb=50}  {w=3}  {imm=0xcb}  ; the condition the branch in the group below takes
        ALU0  nop  {op=0x148}
        ;;                                           ; end of the group
        ALU0  and %r50,%r51,%r50                     ; not the condition the branch beside it takes
        BRU   br.eq 0x120468 {t=5}                   ; away, past the store
        ;;
        ALU1  000100000 %r21,%r50,%zero  {op=0x020}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r52],%r53 ; sel=24                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x120468 {t=4}                      ; and on to the same join
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;

; ---- 0x120320-0x120588 omitted: the rest of the 4 KiB case with the install block, and the large-page path up to its entry load ----

.org 0x120588
L_120588:
        LSU   ld %r57,[%r50] ; sel=16                ; the 4 MiB case's entry, guest-physical
        ALU1  nop  {op=0x148}
        ;;
        ALU1  or %r49,%r57,%r49                      ; %r49's bits set in it
        ALU0  nop  {op=0x148}
        ;;
        ALU1  sub %sink,%r57,%r49
        ALU0  nop  {op=0x148}
        ;;
        ALU0  andi %r52,%r57,1
        BRU   br.eq 0x1205c0 {t=5}                   ; away, past the store
        ;;
        ALU1  000101000 %r14,%r52,%zero  {op=0x028}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  and %r0,%r49,%r50  {t=3}
        ALU0  nop  {op=0x148}
        ;;
        LSU   st [%r50],%r49 ; sel=24                ; and back through the register the load read it with
        ALU1  nop  {op=0x148}
        ;;

; ---- 0x1205c0-0x1881b0 omitted: the rest of this routine, and everything between it and the second walk ----

.org 0x1881b0

; ---- the second walk: CR3, and the directory entry ----
        LSU   ldi_2 %r51,[sel21:154]                 ; CR3, from on-die local data at fixed index 154
        ALU1  shri %r53,%r50,22                      ; the linear address, down to the directory index
        ALU0  andil %r52,%r50,0xfffff000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff000
        ;;
        LSU   ldi_2 %r54,[sel21:152]
        ALU1  scaled_index %r51,%r53,%r51            ; CR3 plus four times the index: the entry's address
        ;;
        LSU   ldi_2 %r56,[sel21:156]
        ALU1  shli %r53,%r50,10
        ;;
        LSU   ld_2 %r53,[%r51] ; sel=16              ; the directory entry, guest-physical
        ALU1  shri %r55,%r53,22
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r54,[sel21:151]
        ALU1  and %r52,%r53,%r54
        ALU0  000101000 %r52,%r52,%r56  {op=0x028}
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r55,[sel21:153]
        ALU1  scaled_index %r52,%r55,%r52            ; and the table index onto the frame
        ALU0  rdsr2 %r54,sr53  {op=0x160}  {rb=54}  {w=1}  {imm=0xd9}
        imm32 0x00000000
        ;;

; ---- the page-size test, then the table entry ----
        LSU   ldi_2 %r56,[sel21:149]
        ALU1  xori %r54,%r53,32                      ; the directory entry, bit 5 toggled
        ALU0  000101001 %r14,%r54,{lo8=0x00}  {op=0x029}
        BRU   op         {word=0xb08003e2}           ; br.s.m module=0,slot=994
        cmit
        ;;
        LSU   ld_2 %r55,[%r52] ; sel=16              ; the table entry, guest-physical
        ALU1  rdsr2 %r50,sr54  {op=0x160}  {rb=55}  {w=3}  {imm=0xdf}
        ;;
        ALU1  and %r56,%r55,%r56
        ALU0  or %r53,%r55,%r49                      ; the table entry, %r49's bits set
        ;;
        LSU   ldi_2 %sink,[sel21:96]
        ALU1  shri %r56,%r56,12
        ALU0  or %r57,%r56,%r49
        BRU   op         {word=0xa88003d4}           ; br.eq.m module=0,slot=980
        cmit
        ;;
        LSU   st [%r51],%r54 ; sel=24                ; the directory entry, back where it was read
        ALU1  and %r0,%r54,%r51  {t=3}
        ALU0  cmpacci %r21,%r50,32
        imm32 0x00000000
        ;;
        LSU   ldi_2 %r50,[sel21:97]
        ALU1  sub %r51,%r53,%r55
        ;;
        ALU1  add %r56,%sink,%r56
        ALU0  or %r51,%r57,%r49
        ;;
        LSU   ldi_2 %r50,[sel6:168]
        ALU1  sub %r57,%r51,%r50
        ALU0  ori %r54,%r54,-7
        BRU   op         {word=0xa88003da}           ; br.eq.m module=0,slot=986
        cmit
        ;;
        ALU1  and %r0,%r53,%r52  {t=3}
        ALU0  andi %r55,%r55,1
        ;;
        LSU   st [%r52],%r53 ; sel=24                ; and the table entry, the same way
        ALU1  cmpacci %r14,%r55,1
        ;;

; ---- the 4 KiB path's map read, install and return ----
        LSU   ld_2.b %r49,[%r56] ; sel=20  {op=0x040}  ; the byte-per-page map, read inside the handler
        ALU1  and %r52,%r51,%r54
        ;;
        LSU   ldi_2 %r49,[sel5:150]
        ALU1  xor %r55,%r52,%r49
        ;;
        LSU   st [%r50],%r52 ; sel=13
        ALU1  and %r51,%r53,%r49
        ALU0  subi %r49,%zero,-32
        BRU   op         {word=0xa68003ee}           ; br.nb.m module=0,slot=1006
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
        LSU   ldi_2 %r54,[sel21:96]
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
        LSU   ldi_2 %r53,[sel5:97]
        ALU1  shri %r56,%r52,12
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  add %r54,%r54,%r56
        ALU0  000101001 %r14,%r57,{lo8=0x00}  {op=0x029}
        BRU   op         {word=0xa88003ec}           ; br.eq.m module=0,slot=1004
        cmit
        ;;
        LSU   st [%r51],%r55 ; sel=24                ; the large-page path's write-back, the same way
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
        BRU   op         {word=0xa68003ee}           ; br.nb.m module=0,slot=1006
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
