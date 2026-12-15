; Tests bit 0 of a byte 0x578 past a static slot before each LongRun read reaches the routine for its number
;
; CMS 4.4.0#3, 0x0a7950-0x0a79d8, 0x0a7b10-0x0a7b50.
;     # one command a piece, joined in this order with the line that names
;     # what is left out between them
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7950-0x0a79d8 --dialect listing --out msr/longrun-read-gate-1.asm
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7b10-0x0a7b50 --dialect listing --out msr/longrun-read-gate-2.asm
;     python3 tools/cms-asm build msr/longrun-read-gate.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; The three blocks open on the same five operations over the same byte, which they reach by taking
; a word out of static slot 162 and adding 0x578 to it. What that slot holds is not established
; here. Bit 0 of the byte decides: base 0o05 with 13 in its destination field traps when its two
; sources agree and writes nothing when they differ, measured on a part at word width in both ALU
; slots, and here it is the byte-wide form over a value the and has already reduced to 0 or 1, so a
; cleared bit leaves `#GP` and a set one reaches the call. The three callees are one per register
; number, 0x12aa90 being the load `mode-cell-port.asm` holds. The first two blocks leave the answer
; in `%r40` for a shared exit to move, while the third moves it into the registers the guest reads
; as EAX and EDX itself and leaves through a different one.

.dialect listing
.org 0x0a7950

; ---- 0x8086_8011 ----
L_0a7950:
        LSU   ldi %r37,[sel20:162]                   ; static slot 162, through the load selector 20
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;                                           ; end of the group
        ALU0  addil %r36,%r37,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; 0x578 past whatever that slot holds
        imm32 0x00000578
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld.b %r35,[%r36] ; sel=4  {op=0x050}   ; sel= names the address space this access touches; one byte of it
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and_f1 %r34,%r35,{lo8=0x01}            ; bit 0, and nothing else in the byte
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  000101000.b %r13,%r34,%zero  {op=0x028}  ; traps when that bit is clear; 13 is x86's #GP vector
        BRU   call 0x12aa30 {t=4}                    ; 0x8086_8011's read
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a76b8 {t=4}                      ; the exit that moves the answer into the guest's registers
        ;;

; ---- the comparison group for the number above them ----
L_0a7988:
        ALU0  subil %sink,%r1,0x80868012  {op=0x1f3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x80868012
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br.eq 0x0a7b10 {t=5}
        ;;
        ALU1  000101000 %r13,%zero,%zero  {op=0x028}  ; always raises, since its two sources agree
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;

; ---- 0x8086_8010 ----
L_0a79a0:
        LSU   ldi %r37,[sel20:162]
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r36,%r37,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000578
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld.b %r35,[%r36] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and_f1 %r34,%r35,{lo8=0x01}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  000101000.b %r13,%r34,%zero  {op=0x028}
        BRU   call 0x12ac38 {t=4}                    ; 0x8086_8010's read
        ;;
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   br 0x0a76b8 {t=4}
        ;;

; ---- 0x0a79d8-0x0a7b10 omitted: the update-interface reads and the rest of the read tree ----
.org 0x0a7b10

; ---- 0x8086_8012 ----
L_0a7b10:
        LSU   ldi %r37,[sel20:162]
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addil %r36,%r37,0x00000578  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x00000578
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld.b %r35,[%r36] ; sel=4  {op=0x050}
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  and_f1 %r34,%r35,{lo8=0x01}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  000101000.b %r13,%r34,%zero  {op=0x028}
        BRU   call 0x12aa90 {t=4}                    ; the load mode-cell-port.asm holds
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r2,%zero,%zero
        ALU0  or %r0,%r40,%zero                      ; this block moves the answer itself
        BRU   br 0x0a7758 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
