# Running code of your choosing in System Management Mode

The SMRAM carve-out sits at a fixed offset above the boundary Code Morphing Software (CMS) computes from its reservation size, a 16-bit field at `00:00.0` offset `0x4c` in 64 KiB units. Shrinking that field raises the boundary [[`poc/tom-shrink/boundary-recompute.asm`](../tom-shrink/boundary-recompute.asm)], the carve-out follows it, and the bytes it used to occupy are released as ordinary guest DRAM — including the handler's entry. Writing a hook there and restoring the field puts the carve-out back on top of those bytes, and the next system management interrupt executes them: CMS enters the handler with the code segment based on the SMBASE cell and the instruction pointer at `0x8000` ([`smm/entry-state.asm`](../../smm/entry-state.asm)). That is [a critical defect](../../vulnerabilities/README.md#smm-code-execution-critical), and the [System Management Mode chapter](../../smm/README.md#code-execution-in-smm) carries the geometry it rests on.

The aperture at `+0x72` is never written. `SM_LOCK` is bit 4 of that byte and gates the aperture; the reservation size is a different register and the lock leaves it writable, so a locked configuration does not close this route. The hook executed with `SM_LOCK` set on an HP t5710 (Crusoe TM5700, CMS 4.5.2), the one platform where the lock was set before the write; two Blue Coat SG210 appliances ran the same chain with the lock clear.

```sh
$ sudo python poc/smm-exec/smm-exec
$ sudo python poc/smm-exec/smm-exec --entry
$ sudo python poc/smm-exec/smm-exec --hook --signature eb376800a8681400cb
$ sudo python poc/smm-exec/smm-exec --hook --signature eb376800a8681400cb --flag 0x0540
```

## The handler signature

`--hook` takes the handler's own first bytes and has no default for them. Which bytes a handler opens with is a property of the firmware on the part in hand: an HP t5710 opens `e9 00 00 90 ea 09 00 00 a8`, and a Blue Coat SG210 appliance (Crusoe TM5900, CMS 4.5.2) opens `eb 37 68 00 a8 68 14 00 cb`, a jump over a table and a far return into it.

`--entry` reads the address at stock before the field moves, then opens the same window `--hook` does, holds one read and no write, prints both readings and names the signature to pass back. One run therefore carries the whole comparison the [System Management Mode chapter](../../smm/README.md#code-execution-in-smm) states — all-ones at stock against the handler's bytes under the shrink — rather than leaving the stock half to a separate step. It exits 3 if all 16 bytes under the shrink are one value, which is a window holding nothing, and 4 if the address opens with those same bytes at stock, where no boundary had to move to reach them.

## What `--hook` costs

While the field is shrunk the live carve-out is aimed at DRAM no firmware has written, and an errant system-management-interrupt in that window will hang or reset the platform. The window holds one read of the entry, one write over it and one read back, and its output is buffered until the field is back.

It writes only a reservation pair a part has run through — `0x0100` → `0x0080` on the t5710, `0x0180` → `0x0080` on the SG210 — and refuses any other field value.

The entry bytes are read before the hook goes in and written back afterwards, each verified through a fresh mapping, and the restore needs a second shrink because the entry is only writable while the carve-out is elsewhere. A part that loses power in between comes back with its own entry: the handler image sits in DRAM and CMS repopulates it at boot.

## Usage

| flag | what it does |
|---|---|
| `--entry` | read the entry at stock, open the shrink window, print both readings, write no memory |
| `--hook` | plant the hook, restore the entry, raise the interrupt; requires `--signature` |
| `--signature HEX` | the bytes this part's handler opens with, which `--entry` prints; no default |
| `--control ADDR` | a below-boundary address read in the same pass, default `0x000f0000`; the run stops if it opens with one value |
| `--flag ADDR`, `--magic HEX` | where the hook stores and what it stores there; give a part that has run this before a different pair |
| `--port`, `--enable`, `--disable` | override the command port and values the firmware's own table supplies |

Exit status: 0 the hook executed, 2 the flag site is unchanged, 3 the released megabyte does not open with the signature given or holds one value throughout, 4 the address opens with the signature at stock as well, 1 the run could not proceed.

[Back to the proofs](../README.md) | [Back to the overview](../../README.md)

## AI disclaimer

LLMs generated this file from project research notes, which is what passes for documentation in this project.
