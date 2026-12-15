# A new x86 instruction

The previously undefined opcode `0f 37` now decodes to a complete Brainfuck interpreter that runs on the Transmeta CPU's native core. With a read and write of the Code Morphing Software's (CMS) private memory, a program stores one word into the x86 decode table so `0f 37` points at code of its choosing, then writes that code into the running firmware.

## The language

Brainfuck is an eight-command language over a byte array (the "tape") with a moving cell pointer. The commands are:

| command | effect |
|---|---|
| `>` `<` | move the cell pointer right / left |
| `+` `-` | increment / decrement the current cell (8-bit, wrapping) |
| `.` | output the current cell as a byte |
| `,` | read one input byte into the current cell |
| `[` | if the current cell is zero, jump past the matching `]` |
| `]` | if the current cell is nonzero, jump back to the matching `[` |

A program is a string of those bytes; every other byte is ignored. The interpreter here has no input stream, so `,` stores zero.

## The instruction

`0f 37` reads the program, the tape, and the output buffer from x86 registers and returns a step count:

| register | role |
|---|---|
| ESI | pointer to the Brainfuck program (NUL-terminated) |
| EBX | pointer to the tape |
| EDI | pointer to the output buffer |
| ECX | step budget; `0` runs the program to completion |
| EAX | on return, the number of Brainfuck commands executed |

The tape load and the output store use the DS and ES segment bases respectively, so the instruction requires `DS == ES`.

## Calling it

From x86 the new instruction is two bytes, invoked like any other:

```asm
; bf   esi=program  ebx=tape  edi=output  ecx=budget  ->  eax=steps   (requires DS == ES)
    lea   esi, [hello_bf]      ; the Brainfuck source, NUL-terminated
    lea   ebx, [tape]          ; 30000 zeroed cells
    lea   edi, [outbuf]
    xor   ecx, ecx             ; 0 = run to completion
    bf                         ; the new instruction — assembles to 0f 37
    ; outbuf now holds "Hello World!\n", and eax = 906
```

The program was the standard Brainfuck `Hello World`, in [`hello.b`](hello.b):

```brainfuck
++++++++[>++++[>++>+++>+++>+<<<<-]>+>+>->>+[<]<-]>>.>---.+++++++..+++.>>.<-.<.+++.------.--------.>>+.>++.
```

[`bf.c`](bf.c) issues the `bf` machine instruction from C. It can also run the same program
through a reference interpreter and compares the output, the step count and the first four tape
cells. The comparison is the default, and `--no-check` turns it off.

## The handler

The `bf` handler is native VLIW (very long instruction word) code. It ships as source,
[`handler.asm`](handler.asm), which the [assembler](../assembler/README.md) turns into
[`handler.bin`](handler.bin):

```sh
$ python3 tools/cms-asm build bf/handler.asm --expect bf/handler.bin
```

```text
build: identical to bf/handler.bin, 1096 bytes
```

The handler runs from `0x1b2f00`, so padding the binary out to that base disassembles it at the
addresses it will have once planted:

```sh
python3 -c "f=open('handler-at-base.bin','wb'); f.truncate(0x1b2f00); f.seek(0x1b2f00); f.write(open('bf/handler.bin','rb').read())"
python3 tools/cms-dis handler-at-base.bin 0x1b2f48-0x1b3348 --code-start 0x1b2f00 --data-start 0x1b3348
```

The handler copies the four guest registers into native scratch (program pointer `%r43`, tape `%r35`, output `%r44`, budget `%r45`, and a flag `%r46` set only when ECX is nonzero), fetches a program byte through the DS base `%r25`, masks it to its low 8 bits, and dispatches on the result [[`handler.asm`](handler.asm)]:

```asm
1b2f68  nop | add   %r41,%r43,%r25    ; address = program pointer + DS base
1b2f78  ld_2.b %r40,[%r41]            ; the next Brainfuck byte
1b2f88  zxtb   %r39,%zero,%r40        ; keep its low 8 bits
1b2f90  nop | sub   %sink,%r39,%zero  ; NUL terminator?
1b2f98  nop | br.eq 0x1b3340          ; yes -> done
1b2fa0  nop | addi  %r43,%r43,1       ; advance the program pointer
1b2fa8  nop | subi  %sink,%r39,43     ; '+' ?
1b2fb0  nop | br.eq 0x1b3030          ; -> the '+' handler
```

The dispatch continues with one compare-and-branch per command (`-` is 45, `>` 62, `<` 60, `.` 46, `,` 44, `[` 91, `]` 93); a byte matching none of them falls through and is not counted [[`handler.asm`](handler.asm)]:

```asm
1b3018  nop | subi  %sink,%r39,93  ; ']' ?
1b3020  nop | br.eq 0x1b3238
1b3028  nop | br    0x1b2f48       ; none of the eight: back to the loop head, no step counted
```

`+` loads the current cell, masks it to a byte, adds one, and stores it back — the mask is what makes the cell 8-bit and wrapping — then branches to the step counter [[`handler.asm`](handler.asm)]:

```asm
1b3030  nop | add   %r41,%r35,%r25  ; address = tape pointer + DS base
1b3040  ld_2.b %r39,[%r41]          ; the current cell
1b3050  zxtb   %r40,%zero,%r39      ; the 8-bit cell value
1b3058  nop | addi  %r40,%r40,1     ; cell + 1
1b3070  st.b   [%r41],%r40          ; store it back
1b3078  nop | br    0x1b3318        ; -> count one step
```

`.` loads the cell through the DS base and stores the output byte through the ES base `%r10`, which is where the `DS == ES` requirement comes from [[`handler.asm`](handler.asm)]:

```asm
1b30f0  nop | add   %r41,%r35,%r25  ; address = tape pointer + DS base
1b3100  ld_2.b %r39,[%r41]          ; the current cell
1b3110  zxtb   %r40,%zero,%r39      ; the 8-bit value
1b3118  nop | add   %r41,%r44,%r10  ; address = output pointer + ES base
1b3128  st.b   [%r41],%r40          ; emit the byte
1b3130  nop | addi  %r44,%r44,1     ; advance the output pointer
```

`[` tests the current cell; when it is zero the handler scans forward to the matching `]`, counting bracket depth in `%r31` so nested loops match correctly (`]` scans backward the same way) [[`handler.asm`](handler.asm)]:

```asm
1b3168  nop | add   %r41,%r35,%r25    ; address = tape pointer + DS base
1b3178  ld_2.b %r39,[%r41]            ; the current cell
1b3188  zxtb   %r40,%zero,%r39        ; the 8-bit value
1b3190  nop | sub   %sink,%r40,%zero  ; cell == 0 ?
1b3198  nop | br.ne 0x1b3318          ; nonzero -> enter the loop body
```

The scan reads program bytes the way the dispatch does, and `%r31`, set to one at the opening
bracket, is what makes a nested `[` deepen the search instead of ending it
[[`handler.asm`](handler.asm)]:

```asm
1b31e8  nop | subi  %sink,%r39,91     ; '[' ?
1b31f0  nop | br.eq 0x1b3228          ; a nested one: deeper
1b31f8  nop | subi  %sink,%r39,93     ; ']' ?
1b3200  nop | br.ne 0x1b31a8          ; neither: on to the next byte
1b3208  nop | addi  %r31,%r31,-1      ; a ']': one level off
1b3210  nop | sub   %sink,%r31,%zero
1b3218  nop | br.eq 0x1b3318          ; depth zero: past the matching ']'
1b3220  nop | br    0x1b31a8          ; deeper still: on to the next byte
1b3228  nop | addi  %r31,%r31,1       ; the nested '[': one level on
1b3230  nop | br    0x1b31a8
```

Every command that does work reaches the step counter, which also enforces the ECX budget before fetching the next byte [[`handler.asm`](handler.asm)]:

```asm
1b3318  nop | addi  %r38,%r38,1       ; one Brainfuck command executed
1b3320  nop | sub   %sink,%r46,%zero  ; is a step budget set?
1b3328  nop | br.eq 0x1b2f48          ; no -> next command
1b3330  nop | addi  %r45,%r45,-1      ; yes -> spend one
```

The loop head it branches back to is where a spent budget ends the run, before the next program
byte is read [[`handler.asm`](handler.asm)]:

```asm
1b2f48  nop | sub   %sink,%r46,%zero  ; is a step budget set?
1b2f50  nop | br.eq 0x1b2f68          ; no -> fetch the next byte
1b2f58  nop | sub   %sink,%r45,%zero  ; the budget, against zero
1b2f60  nop | br.eq 0x1b3340          ; spent -> done
```

At the NUL terminator the handler returns the step count in EAX and branches back to the CMS interpreter's dispatch-loop return, so `0f 37` leaves the machine exactly as any other instruction does [[`handler.asm`](handler.asm)]:

```asm
1b3340  or %r0,%r38,%zero | br 0x114700  ; EAX = step count; return
```

`handler.asm` carries one line per slot, with every bundle written out — the spacing bundles
between each address calculation and its access included.

## Planting it

The CPUID read/write primitive (see the [overview](../README.md)) is used to redirect `0f 37` to the handler. The `cpuid` primitive is built from the warm-boot descriptor [`poc/resume-plant`](../poc/resume-plant/README.md) writes. First the handler is written into CMS memory at `0x1b2f00`. Then the handler's base is written to the `0f 37` decode-table slot, which the [decoder](../decoder/README.md) locates at `0x18e5d0` on CMS 4.5.2, where it holds the `#UD` handler `0x00101228` [[`decoder/ud-handler.asm`](../decoder/ud-handler.asm)]:

```asm
; point 0f 37 at the planted handler
    mov   eax, 0x808c3974      ; leaf for CMS 0x18e5d0  =  0x80860000 + (0x18e5d0 >> 2)
    mov   ebx, 0x001b2f00      ; the handler's base
    cpuid                      ; 0f a2  ->  [0x18e5d0] = ebx
```

## End to end, from a stock part

```sh
# on the part -- read its own ROM
cc -O1 -o rom-banks tools/rom-banks.c                        # the window is above RAM, so mmap, so C
sudo ./rom-banks --out rom --loader loader.bin               # four banks, and bank 0's top 64 KiB

# on your own machine -- compose the plant; nothing here touches a part
cat rom.bank?.bin > rom.bin                                  # the banks in order
python3 tools/unpack452 rom.bin cms.image                    # finds its own container, inflates twice
python3 tools/cms-plant blocks --image cms.image \
    --loader loader.bin --hook 0x052950 \
    --patch write > blocks.manifest                          # the ladder that arms CPUID
python3 tools/build-payload from-binary bf/handler.bin \
    --base 0x1b2f00 > engine.manifest                        # the handler, one word per line

# on the part -- deliver it and reset into it
sudo python poc/tom-shrink/tom-shrink --expose 0x0080 --hold # CMS's own memory becomes addressable
sudo python tools/band-write commit blocks.manifest          # the ladder goes into the band
sudo python poc/resume-plant/resume-plant --plant 0x57270    # the descriptor the loader trusts
sudo reboot                                                  # the ladder runs before CMS does

# on the part -- plant the handler and call it; CPUID is unprivileged, so no root
cc -O1 -o cms-mem tools/cms-mem.c                            # one CPUID per call
cc -O1 -o bf bf/bf.c                                         # the caller
./cms-mem --plant engine.manifest                            # the handler, word by word
./cms-mem --plant engine.manifest --verify                   # read back, with the aim guard
./cms-mem 0x18e5d0 --write 0x001b2f00                        # one word points 0f 37 at it
./bf bf/hello.b                                              # "Hello World!\n", 906 steps
```

```text
bf: program 106 byte(s) from bf/hello.b, tape 30000 zeroed cell(s), budget 0, output sentinel a5
bf: returned, EAX = 906 step(s)
bf: output 13 byte(s): "Hello World!\n"
bf: tape[0..3] = 00 00 48 64
bf: agrees with the reference interpreter on the output, the step count and the first four tape cells
```

## The stress corpus

[`stress/`](stress/README.md) is a series of validation programs to ensure the translator is working correctly:

- [`move-idiom.b`](stress/move-idiom.b): nine moved one cell right and emitted, the smallest program here
- [`wrap-add.b`](stress/wrap-add.b): every byte 0-255 built by `+` and emitted from the next cell
- [`wrap-sub.b`](stress/wrap-sub.b): every byte reached by decrementing from zero, the wrap the other way
- [`tape-walk.b`](stress/tape-walk.b): the cell pointer to the last of the 30000 cells and back to the first
- [`tape-right-edge.b`](stress/tape-right-edge.b): one move past the last cell, where the run stops and the `.` after it never happens
- [`tape-left-edge.b`](stress/tape-left-edge.b): one move left of the first cell, where the run stops
- [`nest-0008.b`](stress/nest-0008.b): 8 brackets deep, each level entered once and emitting on the way out
- [`nest-0064.b`](stress/nest-0064.b): 64 brackets deep
- [`nest-0512.b`](stress/nest-0512.b): 512 brackets deep
- [`nest-2048.b`](stress/nest-2048.b): 2048 brackets deep
- [`nest-4095.b`](stress/nest-4095.b): 4095 brackets deep, the deepest `bf.c` will check
- [`counter-L0.b`](stress/counter-L0.b): one `+`, the smallest counter
- [`counter-L1.b`](stress/counter-L1.b): 255 iterations on one cell
- [`counter-L2.b`](stress/counter-L2.b): 255 iterations at each of two levels
- [`counter-L3.b`](stress/counter-L3.b): three levels, and the deepest one that runs to completion here
- [`counter-L4.b`](stress/counter-L4.b): four levels, whose command count passes 2^32
- [`counter-L5.b`](stress/counter-L5.b): five levels

## The programs

[`programs/`](programs/README.md) is a series of complete brainfuck programs to
illustrate the complete approach:

- [`sierpinski.b`](programs/sierpinski.b): Rule 90 draws the Sierpinski triangle from one live cell
- [`rule110.b`](programs/rule110.b): Rule 110, the automaton that is Turing complete on its own
- [`dragon.b`](programs/dragon.b): the paperfolding sequence that traces the Heighway dragon
- [`life.b`](programs/life.b): a glider crossing a bounded board under Conway's rules
- [`bottles.b`](programs/bottles.b): ninety-nine bottles of beer, counted down by a decimal counter
- [`fizzbuzz.b`](programs/fizzbuzz.b): Fizz, Buzz and the numbers between, divided by two counters
- [`bubble.b`](programs/bubble.b): digits sorted by exchange, printed before and after
- [`bfbf.b`](programs/bfbf.b): a Brainfuck interpreter, in Brainfuck, running a Brainfuck program

[Back to the overview](../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
