; Calls one of two routines on which bit of the pending cell is set, and clears that bit when it returns
;
; CMS 4.5.2, 0x0ba530-0x0ba5e8.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0ba530-0x0ba5e8 --dialect listing --out decoder/pending-bit-service.asm
;     python3 tools/cms-asm build decoder/pending-bit-service.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The pending cell is index 170 of on-die local data, read through selector 5 and written through
; selector 13, the same cell `pending-handoff.asm` clears bit 0 of. One branch reaches 0x0ba530,
; the `br` at 0x0b91f8, and `cms-dis --xrefs 0x0ba530` reports that one and no other; the group
; before it masks the cell's word with 0x0000000a into %r40 and leaves for 0x0ba360 when the
; result is zero, so what arrives here is bit 1, bit 3, or both.
;
; THE TWO TESTS AND WHICH PATH EACH PICKS. The group at 0x0ba540 compares %r25 against 2 and the
; group below it against 8, and each `br.eq` takes the compare of the group ABOVE it rather than
; the one beside it: equal-to-2 leaves for 0x0ba578 and equal-to-8 for 0x0ba5c8. Read the other
; way both branches would read the compare against 8 and 0x0ba5c8 would be unreachable, and
; `cms-dis --xrefs 0x0ba5c8` reports exactly one reference, the branch at 0x0ba560 in this window.
; The two paths agree with that reading independently: the one the 2 compare picks clears bit 1 of
; the cell (`andi %r45,%r16,-3`) and the one the 8 compare picks clears bit 3 (`andi
; %r45,%r16,-9`), each the bit that selected it. Swapped, the equal-to-8 path would clear bit 1 and
; leave bit 3 set [CONFIRMED].
;
; BOTH BITS SET TAKES THE BIT-1 PATH. %r25 is 0x0a there, neither compare is equal, and the last
; group of the test carries no branch slot, so it falls into 0x0ba578 and bit 3 is still set when
; the cell is written back [CONFIRMED, from the slots the group holds].
;
; Each path reloads the cell AFTER its call returns, so the word it clears a bit of is the one the
; service left, not the one the test read. Both rejoin at 0x0ba5a8, which stores that word,
; zeroes sr59, calls 0x0b9280 and branches to 0x0ba360.
;
; 0x0b9370 at the top and 0x0b9280 at the join are a save and a restore of the same register set:
; 0x0b9370 stores 21 words to selector-29 indices 0-7, 31-34 and 75-83, and 0x0b9280 reads the
; same indices back through selector 21, which is selector 29's load side. Sixteen references
; reach the first and seventeen the second.
;
; What the two services do is UNKNOWN and not shown here. The bit-1 path hands 0x0dc458 the word at
; the run-time address 0x00237fcc, which is past this image's end, and 0x00236b58 in %r41; the
; bit-3 path calls 0x0f4ba8 with neither.

.dialect listing
.org 0x0ba530

; ---- the bits that arrive, and the register save ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  or %r25,%r40,%zero                   ; the cell's word masked with 0x0000000a
        ALU0  nop  {op=0x148}
        BRU   call 0x0b9370 {t=4}                  ; saves the register set 0x0b9280 reads back
        cmit
        cmit2
        ;;

; ---- the two tests: 2 picks the bit-1 path, 8 the bit-3 path ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  subi %sink,%r25,2                    ; bit 1 alone, the compare the group below reads
        ALU0  addil %r34,%zero,0x00237fcc  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00237fcc
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  wrsri %r0,%r59,16  {t=2}
        ALU0  subi %sink,%r25,8                    ; bit 3 alone, read by the group below this one
        BRU   br.eq L_0ba578 {t=5}                 ; taken on the compare against 2 above
        cmit
        cmit2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br.eq L_0ba5c8 {t=5}                 ; taken on the compare against 8 above
        cmit
        cmit2
        ;;

; ---- no branch slot here, so both bits set fall into the path below ----
        ALU1  000101000 %r31,%zero,%zero  {op=0x028}  ; nine opcode bits where a name would be
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the bit-1 path ----
L_0ba578:
        ALU0  addil %r41,%zero,0x00236b58  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00236b58
        cmit
        ;;
        LSU   ld %r40,[%r34] ; sel=20  {t=4}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   call 0x0dc458 {t=4}
        cmit
        cmit2
        ;;
        LSU   ldi %r16,[sel5:170]                  ; the cell again, after the call returned
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  andi %r45,%r16,-3                    ; bit 1 out of it
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        cmit
        ;;

; ---- the write-back and the exit the two paths share ----
L_0ba5a8:
        LSU   sti [sel13:170],%r45                 ; selector 13 is the store side of selector 5
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  wrsr sr59,%zero  {w=3}  {t=2}
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   call 0x0b9280 {t=4}                  ; reads the saved register set back
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0ba360 {t=4}
        cmit
        ;;

; ---- the bit-3 path, which joins the write-back above ----
L_0ba5c8:
        ALU0  nop  {op=0x148}
        BRU   call 0x0f4ba8 {t=4}
        cmit
        ;;
        LSU   ldi %r16,[sel5:170]                  ; the cell again, after the call returned
        ALU1  nop  {op=0x148}
        cmit
        ;;
        ALU1  andi %r45,%r16,-9                    ; bit 3 out of it
        ALU0  nop  {op=0x148}
        cmit
        ;;
        ALU0  nop  {op=0x148}
        BRU   br L_0ba5a8 {t=4}
        cmit
        ;;
