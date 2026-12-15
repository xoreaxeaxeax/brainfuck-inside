; Takes the bit at x86's VIF position to the IF position of the flags word a redirected software interrupt pushes
;
; CMS 4.5.2, 0x0934a0-0x093520, 0x093380-0x093460, 0x096310-0x096370.
;     # one command a piece, in this order
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0934a0-0x093520 --dialect listing --out decoder/redirected-interrupt-flags-1.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x093380-0x093460 --dialect listing --out decoder/redirected-interrupt-flags-2.asm
;     python3 tools/cms-asm emit cms-4.5.2.image 0x096310-0x096370 --dialect listing --out decoder/redirected-interrupt-flags-3.asm
;     python3 tools/cms-asm build decoder/redirected-interrupt-flags.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Selector 21's indexes 64 and 65 are the guest's TSS base and limit, 102 is the offset of x86's
; I/O map base field inside the TSS, and 32 below the halfword that field holds is where x86 keeps
; the interrupt redirection bitmap. The vector arrives in `%r40`, and `%r24`, `%r11`, `%r12` and
; `%r4` are the guest's IP, CS base, SS base and ESP, which ../hardware/README.md and this
; chapter's register map give them. So the three halfword stores of the third piece land on the
; guest's stack, and the word that reaches the first of them carries bit 19 of `sr0` at bit 9.
; `sel.cK rd,ra,rb` is `cond ? ra : rb` with c2 reading equal and c3 below-or-equal, which
; ../isa/README.md establishes.

.dialect listing
.org 0x0934a0

; ---- the TSS's I/O map base field, and 32 bytes below it ----
        LSU   ldi %r44,[sel21:65]                    ; the guest's TSS limit
        ALU1  cmpacci %r13,%r60,9
        ;;                                           ; end of the group
        LSU   sti [sel14:2],%r59
        ALU1  000111011 %r13,%r44,101  {op=0x03b}    ; 13 is x86's #GP vector, raised where the limit stops short of the field below
        ;;
        LSU   ldi %r43,[sel21:64]                    ; the guest's TSS base
        ALU1  nop  {op=0x148}
        ;;
        ALU1  sari %r58,%r40,3                       ; the vector's byte in the bitmap
        ALU0  addi %r46,%r43,102                     ; x86's I/O map base field
        ;;
        ALU1  add %r59,%r58,{lo8=0xe0}  {op=0x102}   ; 32 below the field, where the redirection bitmap ends
        ALU0  nop  {op=0x148}
        ;;
        LSU   ld_2.h %r58,[%r46] ; sel=48  {op=0x040}  ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  101000000 %r41,%r58,%r59  {op=0x140}   ; kept to 16 bits, the width a TSS offset has
        ALU0  nop  {op=0x148}
        ;;
        ALU1  add %r42,%r43,%r41
        ALU0  nop  {op=0x148}
        ;;
        ALU1  000110000 %r13,%r44,%r41  {op=0x030}   ; #GP where that offset passes the limit
        ALU0  nop  {op=0x148}
        ;;

; ---- the bit this vector reads ----
        LSU   ld_2.b %r41,[%r42] ; sel=48  {op=0x040}
        ALU1  andi %r38,%r40,7                       ; the vector's bit within that byte
        ;;
        LSU   sti [sel14:2],%r39
        ALU1  001111011 %r36,%r38,15  {op=0x07b}     ; the 15 names the shift below and makes %r36 its count
        ALU0  zxtb %r35,%zero,%r41
        imm32 0x00000000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  shr %r34,%r35,%r36
        ALU0  nop  {op=0x148}
        imm32 0x00000000
        ;;
        ALU1  andi_2.c %sink,%r34,1
        ALU0  nop  {op=0x148}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.eq 0x093380 {t=5}                   ; taken where the bit reads zero, which is x86's redirect
        ;;
.org 0x093380
L_093380:

; ---- three copies of the working EFLAGS, and the real-mode vector's two words ----
        ALU1  scaled_index.w0 %r0,%r0,%r0  {op=0x050}  {t=2}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi_2 %r41,[sel6:2]
        ALU1  rdsr %r43,sr0  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the working EFLAGS copy
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  andi %r44,%r41,-13
        ALU0  andil %r39,%r43,0x00003000  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bits 12 and 13, x86's IOPL field
        imm32 0x00003000
        ;;
        ALU1  shli %r42,%r40,2                       ; the vector times four, reaching x86's real-mode vector table
        ALU0  nop  {op=0x148}
        ;;
        LSU   sti [sel14:2],%r44
        ALU1  addi %r40,%r42,2                       ; the segment half of that entry
        ;;
        ALU0  andil %r37,%r43,0xfffefcff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; every bit but 8, 9 and 16, x86's TF, IF and RF
        imm32 0xfffefcff
        ;;
        ALU0  andil %r34,%r43,0xfffffdff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; every bit but 9
        imm32 0xfffffdff
        ;;
        ALU0  andil %r36,%r43,0xfffefeff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; every bit but 8 and 16, so bit 9 stays as the guest had it
        imm32 0xfffefeff
        ;;
        LSU   ld_2.h %r33,[%r42] ; sel=48  {op=0x040}  ; the entry's offset half
        ALU1  shri %r38,%r39,12                      ; the IOPL value
        ;;
        LSU   ld_2.h %r32,[%r40] ; sel=48  {op=0x040}
        ALU1  sub_f2 %sink,%r38,{lo8=0x02}           ; against 2, so the select and the branch below both read IOPL below 3
        ;;
        LSU   sti [sel14:2],%r41
        ALU1  sel.c3 %r31,%r36,%r37  {op=0x1b8}      ; the flags the handler runs under, taking bit 9 from the guest below IOPL 3
        ;;
        ALU0  oril %r35,%r34,0x00000200  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; bit 9, x86's interrupt flag
        imm32 0x00000200
        ;;
        ALU0  andil %r23,%r23,0xfffff7ff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0xfffff7ff
        ;;
        ALU0  nop  {op=0x148}
        BRU   br.nbe L_093410 {t=5}                  ; taken at IOPL 3, which skips the group below
        ;;

; ---- below IOPL 3: bit 19 to bit 9, and bit 19 cleared ----
        ALU0  andil_2.c %sink,%r34,0x00080000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 19, x86's virtual interrupt flag position
        imm32 0x00080000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  sel.c2 %r43,%r34,%r35                  ; bit 19 clear picks the copy with bit 9 clear, set picks the copy with it set
        ALU0  andil %r31,%r31,0xfff7ffff  {op=0x1a3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 19 cleared in the flags the handler runs under
        imm32 0xfff7ffff
        ;;

; ---- IOPL 3 in the pushed word, and the frame the push takes ----
L_093410:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  oril %r40,%r43,0x00003000  {op=0x1bb}  {rb=0}  {w=0}  {imm=0x00}  ; IOPL 3 in the word the push below carries
        imm32 0x00003000
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  rdsr %r41,sr17  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}  ; the CS selector the interrupt leaves
        ALU0  or %r42,%r24,%zero                     ; the IP it leaves
        BRU   call 0x096310 {t=4}                    ; the three stores
        cmit
        ;;

; ---- the handler's CS and IP ----
        ALU1  101000000 %r34,%r32,%zero  {op=0x140}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  shli %r11,%r34,4                       ; the segment half times sixteen, x86's real-mode CS base
        ALU0  101000000 %r24,%r33,%zero  {op=0x140}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr17,%r34  {w=3}  {t=2}           ; the handler's CS selector
        ALU0  or %r40,%r31,%zero                     ; the flags word, to the routine that installs it
        BRU   op         {word=0x8280003a}           ; call %r29
        cmit
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   op         {word=0x808000a4}           ; br.m module=0,slot=164
        cmit
        ;;
.org 0x096310
L_096310:

; ---- three halfwords on the guest's stack ----
        ALU1  000001111 %r38,%r12,18  {op=0x00f}     ; the 18 is the register operand %r4, the guest's ESP
        ALU0  addi %r37,%r4,-2                       ; two below the guest's ESP
        ;;
        ALU1  rdsr %r39,sr33  {op=0x060}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r35,%r37,-2
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  000001111 %r36,%r12,-106  {op=0x00f}   ; the SS base added to %r37, which is how a guest linear address is formed
        ALU0  andil_2.c %sink,%r39,0x00800000  {op=0x1e3}  {rb=0}  {w=0}  {imm=0x00}  ; bit 23 of the context word read above
        imm32 0x00800000
        ;;
        ALU0  000001111 %r34,%r12,-114  {op=0x00f}   ; and to %r35
        BRU   br.eq 0x096370 {t=5}
        ;;
        LSU   st.h [%r38],%r40 ; sel=40  {op=0x044}  ; the flags word, at the highest of the three slots
        ALU1  010000011 %r2,%r37,1  {op=0x083}
        ;;
        LSU   st.h [%r36],%r41 ; sel=40  {op=0x044}  ; the CS selector below it
        ALU1  addi %r4,%r35,-2                       ; the guest's ESP, six lower
        ALU0  010000011 %r2,%r35,1  {op=0x083}
        imm32 0x00000000
        ;;
        LSU   st.h [%r34],%r42 ; sel=40  {op=0x044}  ; and the IP below that
        ALU1  010000011 %r2,%r4,1  {op=0x083}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        BRU   br 0x000000 {t=0}                      ; ret
        cmit
        ;;
