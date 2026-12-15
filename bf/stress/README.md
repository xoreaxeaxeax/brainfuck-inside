# A stress corpus for `0f 37`

Seventeen Brainfuck programs that drive the parts of the instruction's contract a `Hello World` does not reach: the 8-bit cell wrap in both directions, both edges of the tape, bracket nesting depth, the move idiom, and a counter nest whose command count passes 2^32.

[`expected.tsv`](expected.tsv) carries one row per program -- the command count, the output length, the reason the run stopped, the first eight tape cells and the output's sha256 -- as the reference interpreter inside [`bf.c`](../bf.c) produces them. That same `bf.c` runs any program here on a part and compares `0f 37` against that reference.

- [`move-idiom.b`](move-idiom.b): nine moved one cell right and emitted, the smallest program here
- [`wrap-add.b`](wrap-add.b): every byte 0-255 built by `+` and emitted from the next cell
- [`wrap-sub.b`](wrap-sub.b): every byte reached by decrementing from zero, the wrap the other way
- [`tape-walk.b`](tape-walk.b): the cell pointer to the last of the 30000 cells and back to the first
- [`tape-right-edge.b`](tape-right-edge.b): one move past the last cell, where the run stops and the `.` after it never happens
- [`tape-left-edge.b`](tape-left-edge.b): one move left of the first cell, where the run stops
- [`nest-0008.b`](nest-0008.b): 8 brackets deep, each level entered once and emitting on the way out
- [`nest-0064.b`](nest-0064.b): 64 brackets deep
- [`nest-0512.b`](nest-0512.b): 512 brackets deep
- [`nest-2048.b`](nest-2048.b): 2048 brackets deep
- [`nest-4095.b`](nest-4095.b): 4095 brackets deep, the deepest `bf.c` will check
- [`counter-L0.b`](counter-L0.b): one `+`, the smallest counter
- [`counter-L1.b`](counter-L1.b): 255 iterations on one cell
- [`counter-L2.b`](counter-L2.b): 255 iterations at each of two levels
- [`counter-L3.b`](counter-L3.b): three levels, and the deepest one that runs to completion here
- [`counter-L4.b`](counter-L4.b): four levels, whose command count passes 2^32
- [`counter-L5.b`](counter-L5.b): five levels

## Counting past 2^32

`counter-L4.b` is 1,047 bytes and executes 25,469,383,682 Brainfuck commands. EAX is 32 bits wide, so a caller reads back 3,994,547,202. The reference interpreter returns an `unsigned int` and wraps at the same point to the same value, so a run of the two against each other agrees on the wrapped figure.

Counts at levels 0 through 3 are 2, 1,532, 391,682 and 99,879,932, each read from the reference. With 255 iterations at each of `k` levels the count is `256 + 255*(count(k-1) + 4)`, which those four figures satisfy, and levels 4 and 5 follow from it at 25,469,383,682 and 6,494,692,839,932.

## Why these files hold commands alone

Brainfuck ignores any byte that is not one of its eight commands, so prose inside a program is legal. These files carry none. GitHub decides what language a `.b` file is by reading it, and its Brainfuck rule is the single pattern `(>+>|>+<)`, so a program of `+`, `-`, `[` and `]` alone is classified as no language at all. Each one here is built around the move loop `[->+<]`, which carries that substring and is also what a move test should be exercising.

## Depth stops where the checker does

`bf.c` rejects a program nested deeper than 4096 brackets by name rather than guessing at it: its bracket checker carries a 4096-entry stack. `nest-4095.b` is one inside that, and is the deepest program here.

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
