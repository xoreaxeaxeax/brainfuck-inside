; Lays the sixteen bytes a zeroed header word makes the decoder read as one bundle
;
; Hand-written, and the bytes are `bf/handler.bin`'s first four words with the second cleared:
; 138ac6ff d4800003 1388c3ff d4800003 becomes 138ac6ff 00000000 1388c3ff d4800003.
;     python3 tools/cms-asm build disassembler/bundle-trap.asm --out disassembler/bundle-trap.bin
;     python3 tools/cms-dis disassembler/bundle-trap.bin 0x0-0x10 --code-start 0x0 --data-start 0x1000
;
; The assembly format is described in ../isa/README.md. `.bytes` states words directly, which is
; what a construction with no site in any image needs.
;
; The operations stand in the first and third words, and the header word behind each was
; 0xd4800003, whose type bits declare the 64-bit form. Zeroing the first of those headers
; declares type 0, the 128-bit form, and clears that word's commit bit in the same stroke, which
; is what sends the first word to the 32-bit immediate instead of the branch slot; the zeroed
; word itself becomes an operation and prints its raw opcode bits where a mnemonic would be.

.org 0x0
.bytes 138ac6ff 00000000 1388c3ff d4800003
