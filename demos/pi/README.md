# Pi in native VLIW

[`pi.asm`](pi.asm) computes pi to eight decimals in a Transmeta CPU's own native
VLIW instruction set and prints `3.14159265` out of the serial port. No x86
instruction executes anywhere in it: the arithmetic, the decimal conversion and
the port writes are all native operations, assembled by
[`cms-asm`](../../tools/cms-asm), checked by [`cms-dis`](../../tools/cms-dis),
and can be emulated with [`cms-emu`](../../tools/cms-emu) without a Transmeta CPU.

![the payload assembling, its divide chain decoded, and 3.14159265 arriving one character at a time](demo.webp)

## The arithmetic

Machin's formula, in Q28 fixed point — twenty-eight fraction bits in a 32-bit register:

```text
pi = 16*atan(1/5) - 4*atan(1/239),   atan(1/x) = 1/x - 1/(3x^3) + 1/(5x^5) - ...
```

The `1/5` series reaches its last nonzero term in six terms and the `1/239` series in two, two terms per
pass of the loop so the alternating sign is the loop's structure rather than a flag it carries.
Each division rounds by adding half the divisor to the dividend first, which costs one shift and
one add and buys the last decimal: rounded, the two series combine to `0x3243f6a8`, the true Q28
value of pi to the bit, and the digit loop then prints `3.14159265`.

Printing the fraction needs a multiply by ten, which the payload does as `(x << 3) + (x << 1)`.

## The division

The Transmeta VLIW apparently does not have a native instruction for divide; instead the ISA
has a two-slot per-bit step, and this routine is 32 of them.

`divstep` in the ALU1 slot computes `t = (ra << 1) + carry` at 33 bits and keeps `t - rb` where that
subtraction does not borrow, `t` otherwise. Whether it fired is the quotient bit, and it crosses
inside the bundle to the ALU0 shift sharing it, arriving at that shift's bit 0 — so the remainder
climbs in one register while the quotient fills the other from the bottom. The carry into each step
is the bit the preceding bundle's shift published, bit 31 of its source, which is why an opener
shifts the dividend by one ahead of the first step and why the last shift carries opcode bit 2
clear: nothing follows it to read a published bit, and it writes the finished quotient out.

x86's `DIV` divides the same way, its worker at `0x0985a0` in the CMS 4.4.0#3
image spending 56 of 149 operation slots on the step
[[`emulator/divide-worker-4403.asm`](../../emulator/divide-worker-4403.asm)].

A chain of 32 steps runs on the part. Planted into the firmware and entered from a guest
instruction on CMS 4.5.2, it returned `0x24924924` for
`0xffffffff / 7`, `0x40000000` for `0x80000000 / 2`, and `0x0a0d97bb` for `0x3243f6a8 / 5` — the
quotient of this program's Q28 value of pi by the divisor of its first arctangent. A bundle that carries a
branch in the 128-bit form has to start on a 16-byte boundary, which the one such bundle here
does; a planted chain whose return sat at 8 mod 16 halted the processor instead.

Nineteen divisions run per invocation, and the first is `0xffffffff / 7`, whose quotient and
remainder reach the trace before any digit is printed.

## Example: Assembling it

`build` opens no image, so the whole program comes from its source:

```sh
$ python3 tools/cms-asm build demos/pi/pi.asm --expect demos/pi/pi.bin
```

```text
build: identical to demos/pi/pi.bin, 1608 bytes
```

## Example: Running it

```sh
$ python3 tools/cms-emu payload demos/pi/pi.bin --base 0x57270 --inf
```

`--inf` is what carries the run to the end, because a payload decides its own end: bundles are
fetched until a branch leaves the planted region, and the default budget of 100,000 is exhausted
inside the serial port's settling delay. This run is 2,101,208 bundles and 2,097,152 of them are
that one delay loop. The program branches out of its region when the last digit is on the wire,
which is the stop `--inf` leaves in place.

```text
  057298  st sel28 00200000 -> 3eb00000 = 24924924
  0572a0  st sel28 00200000 -> 3eb00000 = 00000003
  057308  st sel28 00200000 -> 3eb00000 = 3243f6a8
  0575e0  out 03f8 <- 00000033 '3' w1
  0575e0  out 03f8 <- 0000002e '.' w1
  0575e0  out 03f8 <- 00000031 '1' w1
  0575e0  out 03f8 <- 00000034 '4' w1
  0575e0  out 03f8 <- 00000031 '1' w1
  0575e0  out 03f8 <- 00000035 '5' w1
  0575e0  out 03f8 <- 00000039 '9' w1
  0575e0  out 03f8 <- 00000032 '2' w1
  0575e0  out 03f8 <- 00000036 '6' w1
  0575e0  out 03f8 <- 00000035 '5' w1
  0575e0  out 03f8 <- 0000000d '.' w1
  0575e0  out 03f8 <- 0000000a '.' w1
          exit -> 050040, outside the planted region
registers (hex):
  %r29 = 3243f6a8  %r30 = 00200000  %r34 = 00448d48
```

[`digits.sh`](digits.sh) keeps the byte out of each write to the transmit register and prints it,
so the same twelve writes read as the characters a terminal on the other end of the cable receives:

```sh
$ tools/cms-emu payload demos/pi/pi.bin --base 0x57270 --inf | demos/pi/digits.sh
```

```text
3.14159265
```

Four results are in the trace. `0x24924924` and `0x00000003` are the quotient and remainder of
`0xffffffff / 7`. `0x3243f6a8` is pi in Q28, also left in `%r29` at exit. And the
twelve bytes to port `0x3f8` are the characters `3`, `.`, `1`, `4`, `1`, `5`, `9`, `2`, `6`, `5`,
carriage return and line feed — `3.14159265` on the wire, one byte per write, in the order a
terminal receives them.

Every write reports the same address because the byte goes out through one subroutine.

## Example: Reading the division back out of the binary

The address column is the offset in the file, and a branch target is the absolute address the
payload is planted at [`pi.asm`](pi.asm):

```sh
$ python3 tools/cms-dis demos/pi/pi.bin 0x240-0x260 --code-start 0x0 --data-start 0x1000 --no-words
```

```asm
000240  ALU1  ori        %r45,%zero,0         ; the remainder starts empty
000248  ALU1  shli.c     %r46,%r38,1          ; the opener publishes bit 31
000250  ALU0  shl1s.c    %r46,%r46,1          ; quotient bit in, dividend bit out
000250  ALU1  divstep    %r45,%r45,%r39       ; one bit of the quotient
000258  ALU0  shl1s.c    %r46,%r46,1
000258  ALU1  divstep    %r45,%r45,%r39
```

Twenty-nine of those pairs follow, the same two operation words `4d7bae01` and `068b6d9f` at every one, and at offset `0x348` the
last shift is the bit-2-clear form writing `%r37`, where the quotient leaves the chain.

## The output path

The source ends with the UART bring-up from
[`serial/hello.asm`](../../serial/hello.asm), unchanged: the Super I/O unlock, the 9600 8N1 divisor,
FIFO control, and the delay loop in front of every port write that the part's shipped
configuration requires. This program's code is the series, the digit loop, and a `putc`
subroutine that waits and then stores one byte to the port register.

[Back to the demos](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
