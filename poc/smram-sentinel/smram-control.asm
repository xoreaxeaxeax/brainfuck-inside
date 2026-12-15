; Keeps four bits of a guest write to the SMRAM control registers and clears the window-open bit under one test
;
; CMS 4.5.2, 0x0a3690-0x0a3730.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a3690-0x0a3730 --dialect listing --out poc/smram-sentinel/smram-control.asm
;     python3 tools/cms-asm build poc/smram-sentinel/smram-control.asm
;
; The assembly format is described in ../../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Bit 22 of this word is `SM_OPEN`, bit 20 is `SM_LOCK`, bit 19 is the SMRAM window's enable and
; bit 31 belongs to the register above them, so those four are the whole of what a guest write
; reaches and the rest of both bytes keeps what it held. `%r45` carries the configuration offset,
; tested against 92 by the branch that reaches this window, and is then written over with the
; masked data, so the second compare reads the offset and not the value beside it. The word the
; select takes instead of the merged one is that word with bit 22 cleared, and the condition it
; reads has one producer on every path into its group. That producer tests bit 20 -- the lock bit --
; of the merged word against the constant one group above it, so a write that sets the lock is the
; write whose stored value loses `SM_OPEN`. The two tests read general registers against that
; constant rather than special registers, which is the register form of the operation and not the
; `rdsr2` its rendering shows. The routine the store calls has one other caller, at 0x0a3860 in the write
; path for offset 0x10, and what it does with the stored word is not read here.

.dialect listing
.org 0x0a3690
L_0a3690:

; ---- the merge, and the offset it is gated on ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  subi %sink,%r45,100
        ALU0  andil %r58,%r26,0x80580000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the only bits of this word a write reaches
        imm32 0x80580000
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andn %r44,%r25,%r58                    ; the stored word with those bits cleared
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x0a2d50 {t=5}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and %r45,%r27,%r58                     ; and the guest's data reduced to them
        ALU0  subi %sink,%r45,112                    ; 0x70, the word SM_RAM_CR's byte sits in
        BRU   br.le.s 0x0a2d50 {t=5}                 ; answers the same compare as the branch above it
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r41,%r44,%r45
        ALU0  andi_2.c %sink,%r28,12                 ; the byte enables that reach 0x72 and 0x73
        BRU   br.ne 0x0a2d50 {t=5}
        cmit
        ;;

; ---- two special-register tests ----
        ALU0  oril %r43,%zero,0x00100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00100000
        ;;
        ALU0  rdsr2 %sink,sr25  {op=0x160}  {rb=43}  {w=3}  {imm=0xaf}
        BRU   br.eq 0x0a2d50 {t=5}
        ;;
        ALU0  rdsr2 %sink,sr41  {op=0x160}  {rb=43}  {w=3}  {imm=0xaf}
        BRU   br.ne 0x0a2d50 {t=5}
        ;;

; ---- the window-open bit ----
        ALU0  andil %r42,%r41,0xffbfffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the merged word with bit 22 clear
        imm32 0xffbfffff
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r25,%r41,%r42                  ; the merged word, or the cleared one, on the test above
        ALU0  addil %r40,%r31,0x002371b8  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; the shadow this device's configuration space is read from
        imm32 0x002371b8
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;

; ---- the store, and the call that follows it ----
        LSU   st [%r40],%r25 ; sel=28                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   call 0x0a6030 {t=4}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x0a2d50 {t=4}
        cmit
        ;;
