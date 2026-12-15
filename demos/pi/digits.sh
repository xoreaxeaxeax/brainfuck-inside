#!/bin/sh
# digits.sh -- the payload's port writes, as the characters they are.
#
# The run prints one line per write to the transmit register, each carrying one byte as hex:
#
#     0575e0  out 03f8 <- 00000033 '3' w1
#
# This keeps the byte and prints it, so `3.14159265` comes out of the trace the way a terminal on
# the other end of the cable would show it. The first write to that port belongs to the bring-up --
# it is the FIFO control value, not a digit -- so it is dropped.
#
# THE PACING IS A KNOB. This loop prints one character every half second so the digits can be
# watched arriving; DIGIT_DELAY sets the interval and 0 removes it, which is what you want when the
# trace is being read rather than watched.
#
#     tools/cms-emu payload demos/pi/pi.bin --base 0x57270 \
#       --max-bundles 20000000 | demos/pi/digits.sh
#
sed -n 's/.*out 03f8 <- 000000\(..\) .*/\1/p' | tail -n +2 |
while read -r h; do
    # hex to octal, because an octal escape is the one printf every /bin/sh here agrees on
    printf "\\$(printf '%o' "0x$h")"
    sleep "${DIGIT_DELAY-0.5}"
done
