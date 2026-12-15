; Clears one bit of a page's class byte and walks 128 table entries against a tag from sr55
;
; CMS 4.4.0#3, 0x0f4200-0x0f4240, 0x130550-0x1305f0.
;     # one command a piece, joined in this order with the lines that name
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0f4200-0x0f4240 --dialect listing --out isa/page-class-write-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x130550-0x1305f0 --dialect listing --out isa/page-class-write-2.asm
;     python3 tools/cms-asm build isa/page-class-write.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; One of the three sites that clear this bit, which are the only callers of the routine below.
; The map's base is not loaded here: it reaches `%r38` from the group above the window, which
; takes it from the local-data cell at index 95, and index 96 is where
; `paging/install-entry.asm` finds the base in CMS 4.5.2. The byte 0x20 that paging's default
; supplies above the top of RAM is bit 5 alone, so this write clears exactly the bit that
; default sets. The entries the callee walks are at selector 21, on-die local data, while the
; byte this site rewrites is in CMS's private memory at selectors 20 and 28.

.dialect listing
.org 0x0f4200

; ---- the index, the byte, and the bit cleared ----
        ALU1  shri %r37,%r40,12                      ; the address down to one byte for each 4 KiB page
        ALU0  andi %r39,%r41,1
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
        LSU   ldi %r36,[sel21:96]                    ; not the index base, which arrives in %r38 from above
        ALU1  add %r35,%r37,%r38
        cmit
        ;;
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  cmpacci %r31,%r39,1
        cmit
        ;;
        LSU   ld.b %r36,[%r35] ; sel=20  {op=0x050}  ; this page's byte; sel= names the address space this access touches
        ALU1  000111000 %r31,%r36,%r40  {op=0x038}   ; nine opcode bits where a name would be: this encoding has none
        cmit
        ;;
        ALU0  andil %r34,%r36,0x000000df  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 5 cleared, which takes a field of 4 to 7 down to 0 to 3
        imm32 0x000000df
        cmit
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        LSU   st.b [%r35],%r34 ; sel=28  {op=0x044}  {t=4}  ; and written back over the byte it read
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x130550 {t=4}
        cmit
        cmit2
        ;;

; ---- 0x0f4240-0x130550 omitted: the rest of the write site, and the two other sites that call the same routine ----
.org 0x130550
L_130550:

; ---- the tag, the cursor and the bound ----
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr3 %r38,sr55  {op=0x1e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; sr55, whose value becomes the tag
        ALU0  oril %r39,%zero,0x00000c00  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the cursor's first entry
        imm32 0x00000c00
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shli %r42,%r38,19                      ; shifted left 19
        ALU0  oril %r41,%zero,0x00000fff  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000fff
        ;;
        ALU0  addil %r38,%r39,0x000003f0  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; and 0x3f0 above it, the bound the walk stops at
        imm32 0x000003f0
        ;;
        ALU1  001100011 %r31,%r42,0  {op=0x063}
        ALU0  100010000 %r42,%r40,%r41  {op=0x110}
        ;;
L_130580:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  addi %r45,%r39,4
        imm32 0x00000000
        ;;
L_130590:

; ---- the walk, four entries to an iteration ----
        LSU   ld_2 %r43,[%r39] ; sel=21              ; one entry
        ALU1  sub %sink,%r39,%r38
        ALU0  addi %r39,%r39,8                       ; and eight bytes on
        imm32 0x00000000
        ;;
        LSU   ld_2 %r44,[%r45] ; sel=21
        ALU1  xor %r43,%r43,%r42                     ; xor-ed against the tag
        ALU0  addi %r45,%r45,8
        imm32 0x00000000
        ;;
        LSU   ld_2 %r44,[%r39] ; sel=21
        ALU1  000111000 %r29,%r43,%r41  {op=0x038}
        ALU0  xor %r58,%r44,%r42
        imm32 0x00000000
        ;;
        LSU   ld_2 %r58,[%r45] ; sel=21
        ALU1  000111000 %r29,%r58,%r41  {op=0x038}
        ALU0  addi %r39,%r39,8
        imm32 0x00000000
        ;;
        ALU1  addi %r45,%r45,8
        ALU0  xor %r43,%r44,%r42
        ;;
        ALU1  xor %r58,%r58,%r42
        ALU0  000111000 %r29,%r43,%r41  {op=0x038}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  000111000 %r29,%r58,%r41  {op=0x038}
        BRU   br.b L_130590 {t=5}
        cmit
        ;;
