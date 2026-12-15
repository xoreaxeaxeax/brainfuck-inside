#!/usr/bin/env bash
# cms-mem.sh -- read and write CMS's own memory on a live Transmeta CPU, one word at a time.
#
# usage: cms-mem.sh [-h] [--part NAME] [--track NAME]
#                   {read,write,batch,batch-each,check,up,down}
#                   [ADDR] [WORD] [CURRENT] [AT+8] [AT+12]
#
# THE SAME TASK AS `cms-mem.c`, FROM THE OTHER SIDE. That file compiles and runs on the part and
# needs nothing else; this one drives a part over a connection through the driver `cms-rw`, which
# ships beside it and turns each operation into one call of that same program on the part. What a
# reader arranges is a way to reach their part; every subcommand below refuses without one.
# One name, because a reader looking for CMS memory should find one; the extension says whether
# you build it or run it.
#
# THE WORD AT A TIME IS NOT A LIMITATION OF THIS FILE. Under the store patch the primitive stores on
# the same CPUID that reads, so a word with its `current` claim and its aim guard is the largest
# operation that can be VERIFIED, which is what this adds. A RANGE READ IS NOT HERE AND CANNOT BE:
# it belongs on the read patch, where a call stores nothing, and the driver's verb set has no
# non-storing read to forward one to. `cms-mem.c --count` is that range, on the part.
#
#   cms-mem.sh read  <addr> <expect> <at+8> <at+12>   non-destructive; exit says what differed
#   cms-mem.sh write <addr> <word> <current> <at+8> <at+12>
#   cms-mem.sh batch <ops-file>                       many ops in ONE process (one summary line)
#   cms-mem.sh batch-each <ops-file>                  one connection per op, in file order (slower)
#   cms-mem.sh check                                  is the part ready? (forwards to cms-rw doctor)
#   cms-mem.sh up | down                              refused; arming is a boot-time plant
#
#   --part <name>   default part name, or set CMSMEM_PART
#   --track <name>  lock holder, default cms-mem.sh, or set CMSMEM_TRACK
#
#   CMSMEM_DRIVER  path to the primitive driver; default is a program named `cms-rw` beside
#                   this tool, which is where `cms-rw` ships. What you supply is its TRANSPORT.
#
# THIS IS THE ONLY TOOL HERE THAT TALKS TO THE CPUID PRIMITIVE. Everything else in this directory
# calls cms-mem.sh, so a rename or re-flag of the underlying driver is followed in this one file. The
# primitive itself, its arming, its vendor map and its own self-tests belong to the driver and are
# NOT reimplemented here: check/up/down forward to the driver's doctor/up/down.
#
# WHAT THIS ADDS over calling cms-rw directly, and it is only two things:
#
#   1. EXIT CODES A CALLER CAN BRANCH ON, FOR ONE OPERATION. 0 the cell holds what you said, 1 it
#      holds something else with the address certified, 4 no verdict at all. `read` adds 3 for an
#      AIM GUARD that fired with the cell unread; `write` has no such case and its grep does
#      not carry the token, so a mis-aimed WRITE exits 4 -- on the verb where the word is
#      already stored, which is the wrong way round and is why it is written here. A wrong cell and
#      a mis-aimed read are different situations, and conflating them gives them one handling. `batch` and `batch-each` return 0 or
#      1 for the whole file and print `batch: N ops, M failed`, so a guard failure inside one is a
#      row of the output and not a status of its own.
#   2. THE GEOMETRY KNOBS SET FOR YOU. Reaching an address that is not 0 mod 16 needs the vendor
#      map live AND CMSRW_VFLOOR/CMSRW_VSTEP matching it. Forgetting them does not fail safely:
#      the model check issues one call BEFORE it refuses, so a stray word lands at an address the
#      failure can only narrow to two candidates.
#
# WHY A READ TAKES AN `expect`. A READ IS A WRITE OF THE WORD YOU EXPECT. The driver turns a read
# into ONE store of `expect` and returns what the cell held before it landed, because the quarter
# that would have loaded EBX stores it -- so there is no call that only looks. With probe ==
# expect, a cell that ALREADY HOLDS the expected word is written its own value and nothing moves.
#
# A CELL THAT DISAGREES KEEPS THE PROBE, AND NOTHING PUTS THE OLD WORD BACK. There is no restore
# step on this route: one store, one readback, and the word you expected is what the cell holds
# afterwards. (The read-restore-retry protocol is `cms-mem.c --plant --verify`'s, on the part, and
# is a different route.) So this is non-destructive on an INTACT region, which is what verifying a
# payload means, and reading an UNKNOWN region with a manifest as the expectation is a PLANT, not a
# survey: in one measurement, probing 280 cells of a stock-zero region left the expected words in
# 278 of them. Pick the expectation accordingly -- it is what you are willing to leave behind.
#
# A CALLER CAN PUT IT BACK WITH A SECOND CALL, AND THAT CALL ALSO CHECKS THE FIRST. Nothing in this
# tool restores, but reading a cell whose word you do not know is undone by probing again with the
# word the first call returned: the second store carries the old word home, and its own readback
# says what the first one did. The probe coming back means the first store landed and this call has
# undone it; the cell's own word coming back means the first store never landed, so nothing moved
# and the cell is one this route cannot write. A third word is neither, and says something else is
# writing the cell while you read it. `promotion-bound get` reads its byte that way, and what it
# costs is one call's worth of time with a word nobody chose sitting in the cell -- which is why a
# caller that KNOWS the word passes it and stays on one call.
#
# WHY A READ ALSO TAKES +8 AND +12. One CPUID returns four quarters: the target in EAX, and the
# words at +8 and +12 as free reads. Those two are the AIM GUARD -- they say the arithmetic landed
# where you meant. A mismatch there is exit 3 and says NOTHING about the target cell. Give 0 0 if
# you do not know them and read the printed values out of the failure.
#
# WHY A WRITE TAKES A `current`. The primitive STORES BEFORE IT CHECKS the claim, so the claim is a
# REPORT AND NOT A GATE: a wrong `current` is a write that has already happened and that NOTHING
# UNDOES. Exit 1 means the new word is in the cell and the one it displaced is in the message --
# putting it back is the caller's own next call, and the driver prints the exact one. Read the cell
# first and pass what you read, and remember that reading it is itself a store (above).
set -u

# The primitive driver is `cms-rw`, which ships beside this tool and is what the default below
# finds. What the reader supplies is the TRANSPORT that reaches their part -- `CMSRW_RUN` in that
# file -- not the arming, which the boot plant publishes. Set CMSMEM_DRIVER to use another.
SELF=$(cd "$(dirname "$0")" && pwd)
PART=${CMSMEM_PART:-tm5900}   # release-allow: lab-host (product model, the default part name)
TRACK=${CMSMEM_TRACK:-cms-mem.sh}
DRIVER=${CMSMEM_DRIVER:-$SELF/cms-rw}

die  () { echo "cms-mem.sh: $*" >&2; exit 2; }
# THE HEADER'S EXTENT, NOT A LINE NUMBER. This printed lines 2 through 46, and adding seven lines
# of comment above them cut the help off mid-sentence while still exiting 0 -- a help text that
# goes wrong silently on an edit nowhere near it. `sed` stops at the first line that is not a
# comment, so the block defines its own end.
usage() { sed -n '2,/^[^#]/p' "$0" | sed '/^[^#]/d; s/^# \{0,1\}//; s/^#$//'; exit "${1:-2}"; }

CMD=${1:-}; [ -n "$CMD" ] || usage; shift || true
ARGS=()
while [ $# -gt 0 ]; do
    case $1 in
      --part)  [ $# -ge 2 ] || die "--part needs a value";  PART=$2;  shift 2 ;;
      --track) [ $# -ge 2 ] || die "--track needs a value"; TRACK=$2; shift 2 ;;
      -h|--help) usage 0 ;;
      --*) die "unknown option $1" ;;
      *) ARGS+=("$1"); shift ;;
    esac
done

# `--help` answers without a part and without a driver. The driver check below refuses when the
# driver is absent, and it stood AHEAD of
# the help branch in the `case $CMD` at the foot of this file, so `cms-mem.sh --help` exited 2 while
# `cms-mem.sh read --help` exited 0 -- the option loop's own -h branch catches the second form, and the
# first never reaches a `case`. Answering here is what makes the two forms agree.
case $CMD in -h|--help|help) usage 0 ;; esac

[ -f "$DRIVER" ] || die "no primitive driver at $DRIVER. Place your driver named 'cms-rw' beside
    this tool, or set CMSMEM_DRIVER to its path."

export CMSRW_TRACK="$TRACK"
export CMSRW_VFLOOR="${CMSRW_VFLOOR:-0}" CMSRW_VSTEP="${CMSRW_VSTEP:-4}"

drive () { bash "$DRIVER" "$PART" "$@" </dev/null 2>&1; }

# ONE TO EIGHT HEX DIGITS AND NOTHING ELSE, in the same form `cms-rw`'s own field check uses. The
# glob here was `0x[0-9a-fA-F]*`, whose trailing `*` accepts anything after the first digit:
# `0x1;touch FILE` and `0x123456789` both passed this guard. Neither reached the part -- the driver
# refuses them one layer down and no transport call is made -- but what a reader saw was
# `no verdict line -- run 'cms-mem.sh check'`, which sends them to a part to diagnose a transport
# over a field they typed, and `check` comes back healthy. A guard a tool states is a guard it owes:
# refusing here names the argument at the layer it arrived on, and leaves the driver's check as the
# second line rather than the only one.
hex () {
    case $1 in
      0x[0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F] \
      | 0x[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]) : ;;
      *) die "$2 must be 0x followed by one to eight hex digits, got '$1'" ;;
    esac
}
need () { [ ${#ARGS[@]} -eq $1 ] || die "$CMD needs $2"; }

case $CMD in

read)
    need 4 "<addr> <expect> <at+8> <at+12>"
    i=0; for v in "${ARGS[@]}"; do i=$((i+1)); hex "$v" "argument $i"; done
    out=$(drive run vget "${ARGS[0]}" "${ARGS[1]}" "${ARGS[1]}" "${ARGS[2]}" "${ARGS[3]}")
    echo "$out" | grep -E '^vget|OK:|disagree|NOT CERTIFIED' \
        || { echo "$out" >&2; die "no verdict line -- run 'cms-mem.sh check'"; }
    case $out in
      *"TRIPLE OK"*)         exit 0 ;;
      *"content disagrees"*) exit 1 ;;
      *"NOT CERTIFIED"*)     exit 3 ;;
      *) exit 4 ;;
    esac ;;

write)
    need 5 "<addr> <word> <current> <at+8> <at+12>"
    i=0; for v in "${ARGS[@]}"; do i=$((i+1)); hex "$v" "argument $i"; done
    out=$(drive run vput "${ARGS[0]}" "${ARGS[1]}" "${ARGS[2]}" "${ARGS[3]}" "${ARGS[4]}")
    echo "$out" | grep -E '^vput|OK:|REFUSED|FAILED' \
        || { echo "$out" >&2; die "no verdict line -- run 'cms-mem.sh check'"; }
    case $out in
      *"OK:"*)     exit 0 ;;
      *"REFUSED"*) exit 1 ;;
      *) exit 4 ;;
    esac ;;

batch)
    # `cms-rw batch1` is the one-connection route for the whole file. The driver's own `batch`
    # means one connection PER OP, so the names do not line up and this mapping is deliberate;
    # `batch-each` below is that other route, named for what it does. Both print the same
    # `batch: N ops, M failed` tally -- the `seq:` form this comment used to name went with the
    # rename and no route emits it.
    need 1 "<ops-file>"
    [ -f "${ARGS[0]}" ] || die "no such ops file: ${ARGS[0]}"
    drive batch1 "${ARGS[0]}" ;;

batch-each)
    need 1 "<ops-file>"
    [ -f "${ARGS[0]}" ] || die "no such ops file: ${ARGS[0]}"
    drive batch "${ARGS[0]}" ;;

check) need 0 "no arguments"; drive doctor ;;
up)    need 0 "no arguments"; drive up ;;
down)  need 0 "no arguments"; drive down ;;

*) die "unknown command '$CMD' -- one of read, write, batch, batch-each, check, up, down" ;;
esac
