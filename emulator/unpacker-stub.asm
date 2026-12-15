; Picks each slot's word out of its own stream or a nop constant, then writes the four as one bundle
;
; CMS 4.5.2's unpacker stub, 0x280520-0x2805a0, 0x2808f0-0x280920.
;     # the stub is in neither file a reader holds, so write it out at its base
;     python3 tools/unpack452 cms.cru cms-4.5.2.image --write-stub cms-stub.image
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-stub.image 0x280520-0x2805a0 --dialect listing --out emulator/unpacker-stub-1.asm
;     python3 tools/cms-asm emit cms-stub.image 0x2808f0-0x280920 --dialect listing --out emulator/unpacker-stub-2.asm
;     python3 tools/cms-asm build emulator/unpacker-stub.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The code that inflates a CMS image is native code inside the vendor update. A template byte
; in `%r45` is read twice over, once for the layout and then as four masks -- 8, 16, 32 and 64,
; which are bits 3 to 6 -- one presence bit a slot, so a clear bit takes a nop constant and the
; stored streams carry no nops to unpack. Two of the three stream cursors advance only when
; their own bit is set; the third, `%r13`, steps by four whatever its bit says. The streams are
; read and the four words written through selectors 20 and 28, which are one space
; (`../isa/README.md`: a store selector is its load selector plus eight) -- CMS's private
; memory. No inflater recombines per-slot streams, which is why rebuilding the image takes an
; emulator rather than a decompressor.

.dialect listing
.org 0x280520
L_280520:

; ---- the kind bits, and the block each kind takes ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  andi %r44,%r45,7                       ; the template byte's low three bits: which layout this bundle has
        ALU0  addi %r15,%r15,-1
        imm32 0x00000000
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ld %r38,[%r14] ; sel=20  {t=4}         ; a word from one stream; sel= names the address space this access touches
        ALU1  subi %sink,%r44,3                      ; kind 3?
        ALU0  oril %r39,%zero,0x14800003  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; an ALU slot's nop word, taken when a presence bit is clear
        imm32 0x14800003
        cmit2
        ;;
        ALU0  addi %r37,%r14,4
        BRU   br.eq 0x280640 {t=5}                   ; its own block
        cmit
        ;;
        ALU0  subi %sink,%r44,1                      ; kind 1 or above?
        BRU   br.nbe 0x2806f0 {t=5}
        cmit
        ;;
        ALU0  addi %r34,%r7,4
        BRU   br.eq 0x280720 {t=5}                   ; kind 1's block
        cmit
        ;;
        ALU0  andi_2.c %sink,%r45,16                 ; one presence bit of the template byte
        BRU   br.nbe 0x2807e0 {t=5}
        cmit
        ;;

; ---- the presence bits, and a word or a nop per slot ----
        LSU   ld %r9,[%r13] ; sel=20                 ; and one from another
        ALU1  sel.c2 %r5,%r38,%r39                   ; set: the stream's word; clear: the nop
        cmit
        ;;
        ALU1  sel.c2 %r14,%r37,%r14                  ; and the stream's cursor advances only in the same case
        ALU0  andi_2.c %sink,%r45,8
        cmit
        ;;
        LSU   ld %r35,[%r7] ; sel=20  {t=4}          ; and a third
        ALU1  andi_2.c %sink,%r45,32
        ALU0  addi %r13,%r13,4                       ; this cursor steps whatever the presence bit says
        BRU   br.ne 0x2808b0 {t=5}
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  sel.c2 %r0,%r35,%r39                   ; the same pair for the next slot
        ALU0  oril %r40,%zero,0x03b00600  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; and the LSU slot's
        imm32 0x03b00600
        cmit2
        ;;
        ALU1  sel.c2 %r7,%r34,%r7                    ; cursor and all
        ALU0  andi_2.c %sink,%r45,64
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.ne 0x2808f0 {t=5}
        cmit
        ;;

; ---- 0x2805a0-0x2808f0 omitted: the blocks for the other kinds ----
.org 0x2808f0
L_2808f0:

; ---- the emitter: one bundle written, the pointer stepped ----
        ALU1  addi %r35,%r3,8
        ALU0  addi %r36,%r3,4                        ; four bytes into the bundle being written
        cmit
        ;;
        LSU   st [%r3],%r9 ; sel=28                  ; the first word of the bundle
        ALU1  addi %r34,%r3,12
        cmit
        ;;
        LSU   st [%r35],%r0 ; sel=28                 ; and written as the second
        ALU1  or %r0,%r40,%r17                       ; the header word, or-ed together here
        cmit
        ;;
        LSU   st [%r36],%r5 ; sel=28                 ; the third
        ALU1  subi %sink,%r6,7
        cmit
        ;;
        LSU   st [%r34],%r0 ; sel=28  {t=4}          ; and the fourth
        ALU1  addi %r3,%r3,16                        ; one 16-byte bundle on
        ALU0  nop  {op=0x148}
        BRU   br.nbe 0x280ca0 {t=5}
        cmit
        cmit2
        ;;
