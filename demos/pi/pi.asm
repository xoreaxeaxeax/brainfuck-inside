; pi to eight decimals, in a Transmeta CPU's own instruction set.
;
; WHAT IT DOES. Machin's formula in Q28 fixed point -- 28 fraction bits in a 32-bit
; register -- then the digits out of the serial port:
;
;     pi = 16*atan(1/5) - 4*atan(1/239),   atan(1/x) = 1/x - 1/(3x^3) + 1/(5x^5) - ...
;
; Six terms for the 1/5 arctangent and two for the 1/239 reach the last term Q28 can hold.
; Each division rounds by adding half the divisor to the dividend first, which is one
; shift and one add and buys the last decimal: rounded, the two combine to 0x3243f6a8,
; the true Q28 value of pi to the bit, and the digit loop then prints 3.14159265.
;
; HOW TO BUILD AND RUN IT, from the published tree's root:
;
;     python3 tools/cms-asm  build demos/pi/pi.asm --expect demos/pi/pi.bin
;     python3 tools/cms-emu  payload demos/pi/pi.bin --base 0x57270 --inf
;
; READING ORDER. The program is the first page; the serial port's bring-up is a
; subroutine at the end, copied unchanged from the serial payload, and a reader who
; wants the arithmetic can stop at `L_uart`.
;
; REGISTERS. %r34 the running sum, %r35 the power term, %r36 the odd divisor,
; %r37 a quotient, %r38 a dividend, %r39 a divisor, %r45 a remainder, %r46 scratch,
; %r26 the first arctangent's sum, %r27 x squared, %r28 the digits left to print,
; %r29 pi itself, %r30 the address the trace stores through, %r41 the fraction,
; %r42 one digit, %r25 the byte going to the port, %r43 the port, %r44 a delay count.
;
; One operation per bundle, every field explicit, and four bundle layouts carry the
; whole program: ALU0 with a long immediate, ALU1 with an ALU0 filler, ALU0 with a
; branch, and LSU with an ALU1 filler.
.org 0x057270

; ----------------------------------------------------------------------------
; The serial port comes up first.
; Super I/O unlock, a 9600 8N1 divisor, FIFO control, and the delay loop in front of
; every port write that the part's shipped configuration needs. It leaves %r43
; holding 0x3f8, the transmit register every later write goes to.
; ----------------------------------------------------------------------------
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_uart {t=4}
        cmit
        ;;

; ----------------------------------------------------------------------------
; A fixed division, before any digit: 0xffffffff / 7.
; The quotient and the remainder both reach the trace through selector 28, so a
; broken quotient shows up as a wrong word rather than as a plausible pi.
; ----------------------------------------------------------------------------
        ALU0  addil      %r30,%zero,0
        imm32 0x00200000
        cmit
        ;;
        ALU0  addil      %r38,%zero,0
        imm32 0xffffffff
        cmit
        ;;
        ALU0  addil      %r39,%zero,0
        imm32 0x00000007
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        LSU   st         [%r37],%r28  ; sel=243
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r45],%r28  ; sel=243
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;

; ----------------------------------------------------------------------------
; atan(1/5), the first arctangent.
; Three registers say which one this is: x squared, the rounded first term 1/x,
; and x itself. `L_atan` returns the sum in %r34, and it is kept in %r26 while the
; second one runs.
; ----------------------------------------------------------------------------
        ALU0  addil      %r27,%zero,0
        imm32 0x00000019
        cmit
        ;;
        ALU0  addil      %r38,%zero,0
        imm32 0x10000002
        cmit
        ;;
        ALU0  addil      %r39,%zero,0
        imm32 0x00000005
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_atan {t=4}
        cmit
        ;;
        ALU1  or         %r26,%r34,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;

; ----------------------------------------------------------------------------
; atan(1/239), the second arctangent, through the same subroutine.
; ----------------------------------------------------------------------------
        ALU0  addil      %r27,%zero,0
        imm32 0x0000df21
        cmit
        ;;
        ALU0  addil      %r38,%zero,0
        imm32 0x10000077
        cmit
        ;;
        ALU0  addil      %r39,%zero,0
        imm32 0x000000ef
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_atan {t=4}
        cmit
        ;;

; ----------------------------------------------------------------------------
; pi = 16*atan(1/5) - 4*atan(1/239).
; Both coefficients are powers of two, so they are shifts. The result is 0x3243f6a8,
; stored through selector 28 so the trace carries it on its own line.
; ----------------------------------------------------------------------------
        ALU1  shli       %r26,%r26,4
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shli       %r34,%r34,2
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %r29,%r26,%r34
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r29],%r28  ; sel=243
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;

; ----------------------------------------------------------------------------
; The integer part and the point.
; Q28 puts the integer part in the top four bits, so one shift reads it, and adding
; 0x30 turns a digit into its ASCII byte.
; ----------------------------------------------------------------------------
        ALU1  shri       %r42,%r29,28
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r25,%r42,0
        imm32 0x00000030
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_putc {t=4}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000002e
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_putc {t=4}
        cmit
        ;;

; ----------------------------------------------------------------------------
; Eight fraction digits.
; Each pass multiplies the fraction by ten and takes what crosses the point. Ten is
; (x << 3) + (x << 1), so no multiply is wanted; the digit is then subtracted away
; and the next pass carries on with what remains.
; ----------------------------------------------------------------------------
        ALU1  shli       %r42,%r42,28
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %r41,%r29,%r42
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r28,%zero,0
        imm32 0x00000008
        cmit
        ;;
L_digit:
        ALU1  shli       %r45,%r41,3
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shli       %r46,%r41,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r41,%r45,%r46
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shri       %r42,%r41,28
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r25,%r42,0
        imm32 0x00000030
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_putc {t=4}
        cmit
        ;;
        ALU1  shli       %r42,%r42,28
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  sub        %r41,%r41,%r42
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  subi       %r28,%r28,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_digit {t=5}
        cmit
        ;;

; ----------------------------------------------------------------------------
; Carriage return, line feed, and back to the loader.
; What follows are the three subroutines and then the bring-up.
; ----------------------------------------------------------------------------
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000d
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_putc {t=4}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000a
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_putc {t=4}
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br 0x050040 {t=4}
        cmit
        ;;

; ----------------------------------------------------------------------------
; L_atan: one arctangent, two terms per pass.
; The 1/5 and 1/239 arctangents differ only in the three registers the caller loads,
; so this body serves both. Each term is one division by the odd denominator and one
; by x squared, the sign alternating because the pass does two terms; the loop ends
; when the power term reaches zero, which Q28 forces after six terms for 1/5 and two
; for 1/239. The call nests: this body calls the division chain.
; ----------------------------------------------------------------------------
L_atan:
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        ALU1  or         %r35,%r37,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  ori        %r34,%zero,0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r36,%zero,0
        imm32 0x00000001
        cmit
        ;;
L_pair:
        ALU1  shri       %r46,%r36,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r38,%r35,%r46
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r39,%r36,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        ALU1  add        %r34,%r34,%r37
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shri       %r46,%r27,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r38,%r35,%r46
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r39,%r27,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        ALU1  or         %r35,%r37,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r36,%r36,0
        imm32 0x00000002
        cmit
        ;;
        ALU1  shri       %r46,%r36,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r38,%r35,%r46
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r39,%r36,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        ALU1  sub        %r34,%r34,%r37
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shri       %r46,%r27,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  add        %r38,%r35,%r46
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  or         %r39,%r27,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   call L_div {t=4}
        cmit
        ;;
        ALU1  or         %r35,%r37,%zero
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r36,%r36,0
        imm32 0x00000002
        cmit
        ;;
        ALU1  subi       %sink,%r35,0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_pair {t=5}
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   ret {t=0}
        cmit
        ;;

; ----------------------------------------------------------------------------
; L_div: %r38 / %r39, with the hardware's own divide step.
; No single instruction takes a dividend and a divisor and yields a quotient, so this
; is 32 bundles of the step x86's own DIV is built from. Each bundle pairs `divstep`
; in ALU1 with the accumulator's shift in ALU0: the step keeps t - rb where that
; subtraction does not borrow and t otherwise, and whether it fired is the quotient
; bit, which crosses inside the bundle to the shift's bit 0. The carry into a step is
; the bit the preceding bundle's shift published, which is why an opener shifts the
; dividend ahead of the first step and why the last shift has opcode bit 2 clear:
; nothing follows it to read a published bit, and it writes the quotient out.
; Both ALU slots are busy in every bundle, so there is no slot for a loop counter --
; the chain is 32 bundles by construction rather than by choice.
; ----------------------------------------------------------------------------
L_div:
        ALU1  ori        %r45,%zero,0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  shli.c     %r46,%r38,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s.c    %r46,%r46,1
        ;;
        ALU1  divstep    %r45,%r45,%r39 {op=0x068}
        ALU0  shl1s      %r37,%r46,1
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   ret {t=0}
        cmit
        ;;

; ----------------------------------------------------------------------------
; L_putc: the byte in %r25 to the port in %r43.
; The delay in front of the write is what the part's shipped configuration needs;
; unpaced, the machine stops booting after about thirteen port writes.
; ----------------------------------------------------------------------------
L_putc:
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_putc_delay:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_putc_delay {t=5}
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   ret {t=0}
        cmit
        ;;

; ----------------------------------------------------------------------------
; The serial port's bring-up, from the serial payload, unchanged.
; Nothing below this line is about pi. The one line added to it is the return.
; ----------------------------------------------------------------------------
L_uart:
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_01:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_01 {t=5}
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r39,%zero,0
        imm32 0x11111111
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f0
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000051
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_02:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_02 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000023
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_03:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_03 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000007
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_04:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_04 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f1
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000004
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_05:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_05 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f0
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000030
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_06:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_06 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f1
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000001
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_07:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_07 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f0
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x000000bb
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_08:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_08 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fb
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000080
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_09:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_09 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f8
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000c
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_10:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_10 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f9
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000000
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_11:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_11 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fb
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000003
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_bringup_12:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_12 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fa
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000007
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00100000
        cmit
        ;;
L_bringup_13:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_bringup_13 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f8
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   ret {t=0}
        cmit
        ;;
