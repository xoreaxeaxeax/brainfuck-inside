# Eight programs for `0f 37`

Programs a reader will recognize, run on the instruction rather than on an interpreter written for
them. Where [`stress/`](../stress/README.md) drives the edges of the contract -- the cell wrap,
both ends of the tape, bracket depth, a command count past 2^32 -- these do ordinary work and are
checked against a second implementation of the same computation.

- [`sierpinski.b`](sierpinski.b): Rule 90 draws the Sierpinski triangle from one live cell
- [`rule110.b`](rule110.b): Rule 110, the automaton that is Turing complete on its own
- [`dragon.b`](dragon.b): the paperfolding sequence that traces the Heighway dragon
- [`life.b`](life.b): a glider crossing a bounded board under Conway's rules
- [`bottles.b`](bottles.b): ninety-nine bottles of beer, counted down by a decimal counter
- [`fizzbuzz.b`](fizzbuzz.b): Fizz, Buzz and the numbers between, divided by two counters
- [`bubble.b`](bubble.b): digits sorted by exchange, printed before and after
- [`bfbf.b`](bfbf.b): a Brainfuck interpreter, in Brainfuck, running a Brainfuck program

[`expected.tsv`](expected.tsv) carries a row per program: the byte count, the tape cells it
touches, the command count, the output length and the output's sha256, as the reference
interpreter inside [`bf.c`](../bf.c) produces them. The same `bf.c` runs any of these on a part
and compares `0f 37` against that reference.

## The model beside each program

Every program here is emitted by a generator that also carries a model of the same computation
written in Python. The model never emits Brainfuck and the program never consults the model; the
two meet only where their outputs are compared.

## Holding data on the tape

A one-dimensional automaton needs no addressing at all, because a neighbor is an adjacent cell.
`sierpinski.b` and `rule110.b` come off one generator at the same 25 cells and 13 generations and
differ in the rule table and the seed, which puts them 8,919 bytes apart. Conway's Life pays for
the second dimension instead: a vertical neighbor is a whole row away, and the pointer runs that
reach the three cells above and the three below are most of `life.b`, which is 101,000 bytes
longer than `rule110.b` over the same count of generations.

Every program here clears a cell with `,` rather than `[-]`, 36,242 times between them. The
instruction has no input stream and stores zero for that command, so a clear is one byte and one
command where the loop is three bytes and two per unit held in the cell. `rule110.b` and
`sierpinski.b` go further on the character a dead cell prints: 46 as a run of `+` is 48 bytes with
the clear and the move that reach it, and as a quotient counted down over the cell group's own
scratch it is 25, the scratch being the cheap cell because it sits one step away.

How big a file is says little about how much it does. `bottles.b` holds the song's ninety-nine
verses as one loop over one verse over one noun phrase, so 1,311 bytes execute 359,397 commands
and print 11,885: the song's closing two lines are the hundredth verse, reached with the counter
at zero. Its text prints out of eight cells parked at `N`, `a`, `o`, `t`, a space, `e`, a comma
and a newline, each character stepped from whichever of them is nearest. `bubble.b` holds one
exchange pass the same way, and in the rest a command in the file corresponds to work the program
does.

Each cell is one byte and wraps at 256, so no value here is allowed near that boundary. A decimal
number is held one digit per cell and a digit is normalized after each single increment, which
keeps every intermediate under ten. Two carry cells are needed rather than one, holding what the
digit below passed up and what this digit passes on.

## The interpreter in `bfbf.b`

Neither a program counter nor a data pointer can index the tape, because a loop reads the one cell
under the pointer. The counter is resolved by one guarded block per position: the block for
counter value k reads the command at k, which is a fixed cell inside that block. One command runs
per pass, which a completion flag enforces -- without it, a block that advanced the counter would
be re-entered by the block it advanced into.

The data pointer is resolved by a walk over every tape cell, and a pass runs one command, so the
walk happens twice a pass rather than once per command that reads the cell. The walk before the
blocks reads whether the cell is zero, which is all either bracket asks and which nothing in the
pass has yet changed; the walk after them applies what the block decided, each block stating its
effect in one of four flag cells that a pass matching no block clears on the way in.

Brackets are matched when the program is written down and the targets travel with it as tape data,
which is how an interpreter that runs at any speed does it. The resume convention is the one
`bf.c` states: a taken bracket sets the counter to its partner, and the step past that partner is
the ordinary advance.

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in
this project.
