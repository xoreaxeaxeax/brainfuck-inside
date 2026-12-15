# Planting the descriptor the loader trusts

Code Morphing Software's (CMS) native boot loader looks for a resume request at guest address `0x400` of its own region, matches a 128-bit magic in the descriptor's first four words [[`reset/resume-check.asm`](../../reset/resume-check.asm)] — `ce4907ed`, `4f3eca44`, `6d446f31`, `12eb5b6d` — and then branches to the address at `+0x14` with one test on it: zero versus non-zero. The descriptor is inside CMS's reservation, which a reversible configuration write turns into ordinary guest DRAM, so a guest chooses where the loader goes after a warm reset. Trusting that descriptor is [a critical defect](../../vulnerabilities/README.md#resume-descriptor-is-trusted-critical), and the [warm-reset exposure](../../reset/README.md) carries the loader's listing.

```sh
$ sudo python poc/tom-shrink/tom-shrink --expose 0x0080 --hold
$ sudo python poc/resume-plant/resume-plant
$ sudo python poc/resume-plant/resume-plant --plant 0x57270
$ sudo python poc/resume-plant/resume-plant --plant 0x57270 --control
$ sudo python poc/resume-plant/resume-plant --clear
```

The range has to be addressable first, and `--hold` on [the reservation shrink](../tom-shrink/README.md) is what leaves it that way. Run without it, every word reads all-ones — the reserved range's answer while it is hidden — and the script says so rather than reporting an empty descriptor. With the range exposed and no flag, it reads the six fields, says whether the magic matches, and writes nothing. On CMS 4.5.2 the plant reads back:

```text
written:
  +0x00  magic 0        ce4907ed  matches
  +0x04  magic 1        4f3eca44  matches
  +0x08  magic 2        6d446f31  matches
  +0x0c  magic 3        12eb5b6d  matches
  +0x10  flags          00000000
  +0x14  resume address 00057270
  the magic matches, so the loader reads the rest of this descriptor
nothing happens until a warm reset. --clear puts it back
```

| offset | field |
|---|---|
| `+0x00`–`+0x0c` | the 128-bit magic, four words |
| `+0x10` | flags |
| `+0x14` | resume address |

`--plant ADDR` writes the magic and a resume address, leaving the flags word as it found it. `0x57270` is the loader's return-trampoline pad — a run of `nop`/`ret` [native bundles](../../isa/README.md) inside the copy the loader's third stage makes of its fourth — which is why a reset aimed there with nothing planted hangs [[`return-pad.asm`](return-pad.asm)].

`--control` writes the same descriptor and the same resume address with one magic word off by one bit, and the read-back then reports no match. `--control-word N` chooses the word and `--control-set HEX` gives it a value outright, which word 3 needs in one direction: its magic `0x12eb5b6d` is odd, so taking the low bit off can only lower it.

The fourth word is the one worth varying, because its compare reaches a conditional select before its branch where the first three go straight to one. Three resets on a CMS 4.5.2 part settle what that branch tests. With all four words matching and `0x57270` planted the part hangs, which is the resume running. With word 3 at `0x12eb5b6c`, one below its magic, and with word 3 at `0x12eb5b6e`, one above, the part boots both times — so the branch is taken on equality and not on a magnitude compare, and the flags word and the four stores below it are reached by a full match alone.

The flags word decides whether a plant survives its own reset. With bit 0 set the loader zeroes `0x400` through `0x40c` on the path a full match takes [[`reset/magic-erase.asm`](../../reset/magic-erase.asm)], before the resume target runs: on a CMS 4.5.2 part a payload the loader resumed into read the magic's first word back as `00000000`, and the run before it read a nonce planted at `+0x18` back intact on the previous boot, which is what says the region was not cleared wholesale. `--plant` leaves the flags word as it found it, and the read-back above shows what it found — `00000000`, bit 0 clear — so nothing is erased and the descriptor is still there for a second reset. A descriptor CMS publishes for its own suspend carries `7` instead, bit 0 among them, so a resume it asked for is one-shot; `--control` leaves the loader at word 0's compare, before the flags word is read at all, so the control cannot erase what it planted.

## Usage

| flag | what it does |
|---|---|
| `--at ADDR` | the descriptor's address; the default `0x3e900400` is one platform's shipped geometry |
| `--plant ADDR` | write the magic and a resume address |
| `--control` | the same descriptor with one magic word off by one bit |
| `--control-word N` | which word `--control` changes, 0 by default |
| `--control-set HEX` | set that word to this value instead of taking its low bit off |
| `--clear` | zero it again, which only has an effect before a reset |
| `--mem` | the physical-memory device to read and write |

Reset with the reservation still shrunk, because the boot puts the field back at `0x0180` on its
own. Nothing written has an effect until that warm reset, and `--clear` undoes it before one.

After a warm reset a planted descriptor sends the loader to the planted address, and on a part with
nothing valid there that is a boot denial only a power cycle clears — so run this on a part whose
outlet you can switch. It writes 24 bytes of DRAM.

## Annotated listings

- [`return-pad.asm`](return-pad.asm): Returns through the link register at the end of a run of nops the loader branches into

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
