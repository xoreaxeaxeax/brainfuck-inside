; Reads the signature key's descriptor table at a constant address and compares two of its length fields
;
; CMS 4.5.2, 0x0b26b0-0x0b2718.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0b26b0-0x0b2718 --dialect listing --out poc/one-key/key-table.asm
;     python3 tools/cms-asm build poc/one-key/key-table.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The immediate 0x189fe0 is the table the verifier reads its DSA parameters through, and no caller
; supplies it. Four 16-byte descriptors stand there, each holding two word counts, a one, and the
; address of one parameter's bytes. The two loads take the second count out of the first descriptor
; and out of the one sixteen bytes on, and the compare that ends the range holds those two against
; each other; what answers the compare is past the end of the range. The stores save registers the
; routine goes on to overwrite, and where a store and an `addi` into the same register share a group
; the store writes the value from before the add, since the operations of a group issue together.

.dialect listing
.org 0x0b26b0

; ---- the table's address, and the offsets into it ----
        LSU   st [%r35],%r22 ; sel=28  {t=4}         ; sel= names the address space this access touches, here CMS's private memory
        ALU1  addi %r36,%r3,4
        ALU0  addil %r22,%zero,0x00189fe0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the key's descriptor table
        imm32 0x00189fe0
        cmit2                                        ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   st [%r10],%r19 ; sel=28
        ALU1  addi %r19,%r22,16                      ; one descriptor on
        cmit
        ;;
        LSU   st [%r24],%r20 ; sel=28
        ALU1  addi %r11,%r19,4                       ; that descriptor's second count
        cmit
        ;;
        LSU   st [%r36],%r25 ; sel=28  {t=4}
        ALU1  addi %r20,%r22,4                       ; the first descriptor's
        ALU0  addi %r8,%r3,28
        imm32 0x00000000
        cmit2
        ;;

; ---- the two counts, and the compare ----
        LSU   ld %r0,[%r11] ; sel=20
        ALU1  addi %r34,%r3,12
        cmit
        ;;
        LSU   ld %r1,[%r20] ; sel=20
        ALU1  addi %r9,%r3,24
        cmit
        ;;
        LSU   st [%r34],%r21 ; sel=28
        ALU1  addi %r6,%r3,36
        cmit
        ;;
        LSU   st [%r9],%r18 ; sel=28
        ALU1  addi %r7,%r3,32
        cmit
        ;;
        LSU   st [%r8],%r17 ; sel=28
        ALU1  addi %r4,%r3,44
        cmit
        ;;
        LSU   st [%r7],%r16 ; sel=28
        ALU1  addi %r5,%r3,40
        cmit
        ;;
        LSU   st [%r6],%r15 ; sel=28
        ALU1  sub_2.c %sink,%r0,%r1
        cmit
        ;;
