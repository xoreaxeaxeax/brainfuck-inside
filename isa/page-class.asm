; Folds four pages' three-bit class into one attribute word and writes each entry
;
; CMS 4.4.0#3, 0x11c970-0x11cab0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x11c970-0x11cab0 --dialect listing --out isa/page-class.asm
;     python3 tools/cms-asm build isa/page-class.asm
;
; The assembly format is described in README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The routine the software TLB fill calls to set a page's class. One word of a table in CMS's
; own memory covers four 4 KiB pages at a byte each, so the index is the address shifted right
; 14. Below the top of RAM that word is loaded from the table; at or above it the load is
; skipped and the constant 0x20202020 set before the branch stands instead, which holds 4 in
; each of its four bytes.

.dialect listing
.org 0x11c970
L_11c970:

; ---- the address, and the table index ----
        LSU   ldi %r56,[sel5:151]                    ; on-die local data, at fixed index 151: selector 5
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  oril %r52,%zero,0xffffc000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffffc000
        ;;                                           ; end of the group
        LSU   ldi %r49,[sel5:158]
        ALU1  and %r51,%r50,%r56
        ALU0  oril %r54,%zero,0xffffcfff  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xffffcfff
        ;;
        LSU   ldi_2 %r55,[sel6:16]
        ALU1  and %r49,%r51,%r52
        ALU0  and %r53,%r49,%r54
        imm32 0x14b00000
        ;;
        LSU   ldi_2 %r56,[sel6:168]
        ALU1  ori %r50,%r49,103
        ALU0  and %r57,%r50,%r52
        imm32 0x14b00000
        ;;
        LSU   ldi %r57,[sel21:96]
        ALU1  and %r53,%r55,%r54
        ALU0  000101000 %r52,%r57,%r53  {op=0x028}
        imm32 0x14b00000
        ;;
        LSU   ldi %r55,[sel21:95]
        ALU1  shri %r54,%r50,14                      ; four pages to a word, so the index is the address shifted right 14
        ;;
        ALU1  scaled_index %r49,%r54,%r55
        ALU0  andi %r52,%r56,-13
        ;;

; ---- the constant that stands above the top of RAM ----
        LSU   sti [sel14:16],%r53                    ; a store to a device cell, at index 16
        ALU1  sub %sink,%r50,%r57                    ; %sink discards the result and keeps the condition it sets
        ALU0  oril %r51,%zero,0x20202020  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; three bits of 4 in each of its four bytes
        imm32 0x20202020
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.nb L_11c9f0 {t=5}
        ;;

; ---- and the table word that stands below it ----
        LSU   ld %r51,[%r49] ; sel=4                 ; the table in CMS's own memory; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
L_11c9f0:

; ---- the four rounds, their operations interleaved ----
        LSU   st [%r52],%r50 ; sel=13                ; and the address into on-die local data, at a cursor stepping by four
        ALU1  andi %r54,%r51,56                      ; bits 3 to 5: this byte's three-bit field
        ALU0  oril %r56,%zero,0x00001000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; the step from one page to the next
        imm32 0x00001000
        ;;
        ALU1  xor %r57,%r50,%r54                     ; folded into the attribute word
        ALU0  andi %r55,%r53,-2
        ;;
        ALU1  shri %r52,%r51,8                       ; the word shifted down to the next byte
        ALU0  addi %r53,%r52,4
        ;;
        LSU   sti [sel14:24],%r57                    ; the fold's result, into the device cell at index 24
        ALU1  add %r54,%r55,%r56                     ; the address stepped by 0x1000
        ALU0  add %r49,%r50,%r56
        imm32 0x14b00000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shri %r57,%r52,8
        ALU0  andi %r55,%r52,56
        imm32 0x14b00000
        ;;
        LSU   sti [sel14:16],%r54
        ALU1  add %r51,%r49,%r56
        ALU0  xor %r50,%r49,%r55
        imm32 0x14b00000
        ;;
        LSU   st [%r53],%r49 ; sel=13
        ALU1  andi %r49,%r57,56
        ALU0  add %r55,%r54,%r56
        imm32 0x14b00000
        ;;
        LSU   sti [sel14:24],%r50
        ALU1  addi %r52,%r53,4
        ;;
        LSU   sti [sel14:16],%r55
        ALU1  shri %r53,%r57,8
        ;;
        ALU1  andi %r57,%r53,56
        ALU0  xor %r54,%r51,%r49
        ;;
        LSU   st [%r52],%r51 ; sel=13
        ALU1  add %r53,%r55,%r56
        ;;
        LSU   sti [sel14:24],%r54
        ALU1  add %r50,%r51,%r56
        ;;
        ALU1  addi %r51,%r52,4
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   sti [sel14:16],%r53
        ALU1  xor %r49,%r50,%r57
        ;;
        LSU   st [%r51],%r50 ; sel=13
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   sti [sel14:24],%r49
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  wrsr sr1,%r48  {w=3}  {t=2}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   op         {word=0x04800000}           ; ret  ; this word has no spelling in the listing dialect, so it carries its raw value
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
