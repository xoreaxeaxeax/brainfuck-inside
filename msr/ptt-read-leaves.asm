; Reaches one persistent-translation read by a tail branch and the other by a call
;
; CMS 4.4.0#3, 0x0a7bb0-0x0a7c00.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0a7bb0-0x0a7c00 --dialect listing --out msr/ptt-read-leaves.asm
;     python3 tools/cms-asm build msr/ptt-read-leaves.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; These are the read leaves for the command port and the data port, and they leave the read
; dispatch two different ways. The first puts `%r25` back into `sr58`, reloads `%r25` from the
; stack, unwinds the stack pointer and branches to 0x0fda20, so 0x0fda20 returns to whoever called
; the read dispatch and this leaf is the whole of what the chapter attributes to the command port's
; read. The second calls 0x0f2200, keeps the link register, moves the answer out of `%r40` into the
; register the guest reads as EAX, zeroes EDX and leaves through the shared exit at 0x0a7758.
; 0x0f2200 and 0x0f2220, the routine `write-entry-flag.asm` reaches for the data port's write, are
; 32 bytes apart.

.dialect listing
.org 0x0a7bb0

; ---- 0x8086_8040's read, which does not return here ----
L_0a7bb0:
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  wrsr sr58,%r25  {w=3}  {t=2}           ; the caller's link register, restored before the tail branch
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x14b00000
        ;;                                           ; end of the group
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        LSU   ld %r25,[%sp] ; sel=4                  ; sel= names the address space this access touches
        ALU1  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        ;;
        ALU0  addi %sp,%sp,16
        BRU   br 0x0fda20 {t=4}                      ; the command port's routine returns past this leaf
        ;;

; ---- 0x8086_8042's read, which does ----
L_0a7be8:
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        BRU   call 0x0f2200 {t=4}                    ; 32 bytes below the data port's write routine
        ;;
        LSU   nop.lsu  {op=0x03b}  {rd=0}  {ra=6}  {rb=0}  {w=0}  {imm=0x00}
        ALU1  or %r0,%r40,%zero                      ; the answer into EAX
        ALU0  or %r2,%zero,%zero                     ; and EDX zeroed, so the port answers in 32 bits
        BRU   br 0x0a7758 {t=4}
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;
