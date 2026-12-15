; Abandons a guest write to the SMRAM control registers when the stored word already has the lock bit set
;
; CMS 4.4.0#3, 0x0a2f20-0x0a2fa0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a2f20-0x0a2fa0 --dialect listing --out vulnerabilities/lock-test-sites.asm
;     python3 tools/cms-asm build vulnerabilities/lock-test-sites.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The stored word arrives in `%r25`, the guest's data in `%r27` and the byte enables in `%r28`,
; and none of the three is written here. The renderer names opcode 0x160 after a bank-2
; special-register read and prints no `rb` operand for it, so at both of its sites here the
; constant being tested reaches the reader only through the brace group, and the printed `sr25`
; and `sr40` are `%r25` and `%r40`. Each branch answers the test one group above it rather than
; the operation beside it. CMS 4.5.2 runs the same shape at 0x0a3690-0x0a3730 with the lock bit
; in `%r43` [`poc/smram-sentinel/smram-control.asm`].

.dialect listing
.org 0x0a2f20

; ---- the bits a guest write reaches ----
L_0a2f20:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi_2.c %sink,%r28,12                 ; the byte enables that reach 0x72 and 0x73
        ALU0  andil %r45,%r26,0x80580000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 31, 22, 20 and 19
        imm32 0x80580000
        ;;                                           ; end of the group
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andn %r43,%r25,%r45                    ; the stored word with those four cleared
        ALU0  oril %r42,%zero,0x00100000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 20, the lock bit
        imm32 0x00100000
        ;;

; ---- the two tests against the lock bit ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  and %r44,%r27,%r45                     ; the guest's data reduced to those four
        ALU0  rdsr2 %sink,sr25  {op=0x160}  {rb=42}  {w=3}  {imm=0xab}  ; `rb` is 42, so this reads the stored word against bit 20
        BRU   br.eq 0x0a2940 {t=5}                   ; answers the byte-enable test
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r40,%r43,%r44                      ; the two merged
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.ne 0x0a2940 {t=5}                   ; a stored lock bit abandons the write
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr2 %sink,sr40  {op=0x160}  {rb=42}  {w=3}  {imm=0xab}  ; the same read over the merged word
        ALU0  andil %r41,%r40,0xffbfffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; the merged word with bit 22 cleared
        imm32 0xffbfffff
        ;;

; ---- the word that reaches the store ----
        ALU1  sel.c2 %r25,%r40,%r41                  ; the merged word, or the cleared one
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   st [%r29],%r25 ; sel=28                ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0a5550 {t=4}
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a2940 {t=4}                      ; the same shared epilogue the two tests leave for
        cmit
        ;;
