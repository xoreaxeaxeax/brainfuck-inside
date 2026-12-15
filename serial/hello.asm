; Brings the first UART up through the Super I/O and writes hello world out of it
;
; Hand-written rather than carved out of an image; it loads at 0x057270-0x0577b0, and `build` reads
; nothing but this file.
;     python3 tools/cms-asm build serial/hello.asm --expect serial/hello.bin
;
; This source's format, and the native instruction set it writes out, are both described in
; ../isa/README.md. A `{name=...}` group states a field the disassembler does not print, so that
; the line rebuilds to the word it came from.
;
; Two port groups carry the sequence. 0x3f0 and 0x3f1 are the Super I/O's configuration index and
; data pair, which take a configuration write only while configuration mode is open, and 0x3f8
; through 0x3fb are the first UART's own registers. Logical device 4 is UART1 on this platform, and
; index 0x30 holds the bit that activates it. A delay loop in front of every write is what carries
; the sequence through: unpaced, the part stops booting after about thirteen port writes, and the
; longer count in front of each character is what stamps the characters about 229 ms apart.
;
; THIS DIALECT'S STORE LINE IS A FIELD DUMP AND NOT THE OPERAND ROLES. `st [%r25],%r10 ; sel=345`
; carries ra in the brackets, rd after the comma, and `(rb << 3) | width` after `sel=`. In the roles
; the image supports, rb holds the address, ra the data and rd the selector number, so each store
; below writes the byte in %r25 to the port in %r43, a byte wide, at selector 10 -- which is how
; `cms-dis` renders the same word: `st.b [%r43],%r25 ; sel=10`. An `addil` line has a smaller
; version of the same gap, since it prints its immediate as 0 and the value the operation takes is
; the `imm32` word below it.
.org 0x057270

; ---- the delay loop in front of every port write, and a marker ----
        ALU0  addil      %r44,%zero,0                ; the delay count the loop below counts down
        imm32 0x00000040                             ; the operation above takes this word as its 32-bit immediate
        cmit                                         ; cmit sets the group's commit bit, and cmit2 the second bit a four-slot group has
        ;;                                           ; end of the group
L_057278:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0                 ; filler: every slot of a group carries an operation
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057278 {t=5}
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r39,%zero,0                ; a marker, so a register capture can be read against it
        imm32 0x11111111
        cmit
        ;;

; ---- the key pair that opens configuration mode ----
        ALU0  addil      %r43,%zero,0                ; the port register every store below takes its address from
        imm32 0x000003f0                             ; the Super I/O's configuration index port
        cmit
        ;;
        ALU0  addil      %r25,%zero,0                ; the byte register every store below takes its data from
        imm32 0x00000051
        cmit
        ;;
        ALU1  nop.2      %r0,%r0,%r0
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        LSU   st         [%r25],%r10  ; sel=345      ; the port write: selector 10 in the word is a store to an x86 I/O port
        ALU1  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  addil      %r44,%zero,0
        imm32 0x00000040
        cmit
        ;;
L_0572c0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0572c0 {t=5}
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
L_0572f0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0572f0 {t=5}
        cmit
        ;;

; ---- logical device 4, and the bit that activates it ----
        ALU0  addil      %r25,%zero,0
        imm32 0x00000007                             ; the index of the logical device select register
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
L_057320:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057320 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f1                             ; the data port of the same pair
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000004                             ; logical device 4, the first UART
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
L_057358:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057358 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f0
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000030                             ; the index of the activate register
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
L_057390:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057390 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f1
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000001                             ; the bit that activates the selected device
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
L_0573c8:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0573c8 {t=5}
        cmit
        ;;

; ---- the byte that closes configuration mode ----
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
L_057400:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057400 {t=5}
        cmit
        ;;

; ---- the divisor latch, then 9600 8n1 ----
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fb                             ; the line control register
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000080                             ; the divisor latch bit, which moves 0x3f8 and 0x3f9 onto the divisor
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
L_057438:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057438 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f8                             ; the divisor's low byte while that bit is set
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000c                             ; divisor 12, which is 9600 at the UART's 1.8432 MHz clock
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
L_057470:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057470 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003f9                             ; the divisor's high byte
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
L_0574a8:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0574a8 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fb
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000003                             ; 8N1, with the divisor latch closed again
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
L_0574e0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0574e0 {t=5}
        cmit
        ;;

; ---- fifo control ----
        ALU0  addil      %r43,%zero,0
        imm32 0x000003fa                             ; the FIFO control register
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000007                             ; the FIFOs on, and both of them cleared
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

; ---- the characters, each behind a longer delay ----
        ALU0  addil      %r44,%zero,0
        imm32 0x00100000                             ; the longer count every character write waits out
        cmit
        ;;
L_057518:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057518 {t=5}
        cmit
        ;;
        ALU0  addil      %r43,%zero,0                ; the port register, which no character below sets again
        imm32 0x000003f8                             ; the transmit register, now that the latch is closed
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000068                             ; 'h', the first byte of the string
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
L_057550:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057550 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000065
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
L_057580:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057580 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000006c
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
L_0575b0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0575b0 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000006c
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
L_0575e0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0575e0 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000006f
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
L_057610:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057610 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000020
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
L_057640:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057640 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000077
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
L_057670:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057670 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000006f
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
L_0576a0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0576a0 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000072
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
L_0576d0:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_0576d0 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000006c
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
L_057700:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057700 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x00000064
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
L_057730:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057730 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000d                             ; a carriage return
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
L_057760:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057760 {t=5}
        cmit
        ;;
        ALU0  addil      %r25,%zero,0
        imm32 0x0000000a                             ; a line feed, the last byte on the wire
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

; ---- a last delay, then back into the loader ----
        ALU0  addil      %r44,%zero,0
        imm32 0x00400000
        cmit
        ;;
L_057790:
        ALU1  subi       %r44,%r44,1
        ALU0  nop.2      %r0,%r0,%r0
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br.ne L_057790 {t=5}
        cmit
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br 0x050040 {t=4}                      ; the trampoline's cold path, which copies the stages in
        ;;
        ALU0  nop.2      %r0,%r0,%r0
        BRU   br 0x0506f0 {t=4}                      ; stage 2's entry, which nothing in the payload reaches
        ;;
