; Reads a byte-per-page map only below the top of RAM, then stores the TLB entry
;
; CMS 4.5.2, 0x1203e8-0x120458.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x1203e8-0x120458 --dialect listing --out paging/install-entry.asm
;     python3 tools/cms-asm build paging/install-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `%r49` arrives from outside the window and is both the frame the top-of-RAM compare tests and
; the entry the store installs, so the map byte is XOR-ed into the same word the index was taken
; from. That byte is read at selector 4, CMS's private memory, so a frame the guest supplies
; indexes a table in CMS's own space, bounded by the compare above the read. The install goes
; through selector 14, which ../isa/README.md's table gives as the store side of the device-cell
; space, at index 24. The window's first store puts the same word into on-die local data at
; selector 13, to an address nothing here sets.

.dialect listing
.org 0x1203e8

; ---- the map base and the top of RAM ----
        LSU   ldi %r50,[sel21:96]                    ; the byte-per-page map's base, in on-die local data
        ALU1  nop  {op=0x148}
        ;;                                           ; end of the group
        LSU   st [%r52],%r49 ; sel=13                ; sel= names the address space this access touches
        ALU1  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;
        LSU   ldi %r57,[sel21:97]                    ; the top of RAM
        ALU1  nop  {op=0x148}
        ;;
        ALU1  shri %r51,%r49,12                      ; one byte to each 4 KiB page, so the index is the frame right 12
        ALU0  sub %sink,%r49,%r57                    ; the frame against it
        ;;

; ---- the byte that stands above the top of RAM ----
        ALU0  or_f1 %r57,%zero,{lo8=0x20}            ; 0x20, bit 5 set, placed before the branch
        BRU   br.nb L_120438 {t=5}                   ; above the top of RAM: past the map read
        ;;
        ALU1  add %r57,%r50,%r51
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- or the map byte below it ----
        LSU   ld.b %r57,[%r57] ; sel=4  {op=0x050}   ; the map byte
        ALU1  nop  {op=0x148}
        ;;
L_120438:
        ALU1  nop  {op=0x148}
        ALU0  zxtb %r50,%zero,%r57                   ; zero-extended
        ;;
        ALU1  xor %r49,%r49,%r50                     ; into the entry
        ALU0  nop  {op=0x148}
        ;;
        ALU1  nop  {op=0x148}
        ALU0  nop  {op=0x148}
        ;;

; ---- and the entry installed ----
        LSU   sti [sel14:24],%r49                    ; the entry installed, at selector 14
        ALU1  nop  {op=0x148}
        ;;
