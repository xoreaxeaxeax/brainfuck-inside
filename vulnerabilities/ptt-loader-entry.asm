; Opens the 4.4.0#3 database loader's frame, the window the 4.5.2 loader opens at 0x0ff790
;
; CMS 4.4.0#3, 0x0fc370-0x0fc3f0.
;     python3 tools/cms-asm emit cms-4.4.0#3.image 0x0fc370-0x0fc3f0 --dialect listing --out vulnerabilities/ptt-loader-entry.asm
;     python3 tools/cms-asm build vulnerabilities/ptt-loader-entry.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; `0x0fc370` is `ptt_db_load`'s entry on this build, and the catalog's six-gate sentence names it
; beside the 4.5.2 address `../ptt/load-entry.asm` already spans. `cms-dis --xrefs 0x0fc370` reports
; exactly one reference, the `call` at `0x0fd920`, and a `ret` sits at `0x0fc360` in the bundle
; before the entry, so nothing falls into it.
;
; The frame is `addi %sp,%sp,-48`, against `addi %r2,%sp,-12` at the validator's entry two routines
; along: the loader claims 48 bytes and stores into them from `%sp+4` upward, which the `addi`
; chain over the first nine bundles lays out. `addil %r11,%zero,0x0021765c` at `0x0fc3e0` is past
; this build's `data_start 0x1823f0` and past the extract's last byte at 0x1b2261, so it is an
; address CMS reaches at run time and no cell this file holds.
;
; The window stops at the first `ld` pair that walks the record, so the gates themselves are not
; here; what the catalog claims about them is a separate span.

.dialect listing
.org 0x0fc370
L_0fc370:
        ALU1  addi %sp,%sp,-48
        ALU0  nop  {op=0x14b}  {rd=0}  {ra=0}  {rb=0}  {w=0}  {imm=0x00}
        cmit
        ;;
        ALU1  addi %r37,%sp,20
        ALU0  addi %r38,%sp,16
        cmit
        ;;
        LSU   st [%sp],%r22 ; sel=28  {t=4}
        ALU1  rdsr1 %r5,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r8,%sp,44
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r37],%r17 ; sel=28  {t=4}
        ALU1  or %r17,%r40,%zero
        ALU0  addil %r40,%zero,0x001a845c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x001a845c
        cmit2
        ;;
        LSU   st [%r38],%r18 ; sel=28  {t=4}
        ALU1  rdsr1 %r10,sr62  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  or %r18,%r41,%zero
        imm32 0x14b00000
        cmit2
        ;;
        LSU   ld %r59,[%r40] ; sel=20  {t=4}
        ALU1  addi %r41,%r40,4
        ALU0  addi %r45,%sp,4
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r8],%r11 ; sel=28  {t=4}
        ALU1  rdsr1 %r9,sr63  {op=0x0e0}  {rb=0}  {w=3}  {imm=0x03}  {t=2}
        ALU0  addi %r43,%sp,8
        imm32 0x14b00000
        cmit2
        ;;
        LSU   st [%r45],%r21 ; sel=28  {t=4}
        ALU1  rdsr2 %r7,sr10  {op=0x160}  {rb=10}  {w=3}  {imm=0x2b}
        ALU0  addi %r39,%sp,12
        imm32 0x14b00000
        cmit2
        ;;
        LSU   ld %r45,[%r41] ; sel=20  {t=4}
        ALU1  addi %r24,%sp,32
        ALU0  addil %r11,%zero,0x0021765c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}
        imm32 0x0021765c
        cmit2
        ;;
