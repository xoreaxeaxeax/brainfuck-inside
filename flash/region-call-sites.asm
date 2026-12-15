; Calls one region routine from four sites, each naming its region type in the operand beside it
;
; CMS 4.5.2, 0x0a9088-0x0a9108.
;     python3 tools/cms-asm emit cms-4.5.2.image 0x0a9088-0x0a9108 --dialect listing --out flash/region-call-sites.asm
;     python3 tools/cms-asm build flash/region-call-sites.asm
;
; The assembly format is described in ../isa/README.md. A `{name=...}` group states a field the
; disassembler does not print, so that the line rebuilds to the word it came from.
;
; Each site's two operands are one index twice: the descriptor address is 0x237080 plus four
; times the type immediate beside it, so the four descriptors are consecutive words of one
; table. The chapter's map calls the two words it names `WRMSR` descriptors. Every site stores a
; zero through selector 12, CMS's private memory (`../isa/README.md`), each from its own address
; register, and nothing in this window sets those four registers or `%r34`. The `%r13` every
; site names where a destination would go is not written by any of them: base 0o04 traps when
; its two sources differ and 13 is the x86 `#GP` vector rather than a register, measured on a
; part -- in the `ALU0` slot, where all four of these sites are `ALU1`, so the four carry the
; reading from the other slot.

.dialect listing
.org 0x0a9088
L_0a9088:

; ---- the site that asks for region type 1 ----
        LSU   st [%r36],%zero ; sel=12               ; sel= names the address space this access touches
        ALU1  000100000 %r13,%r34,%zero  {op=0x020}   ; traps when %r34 differs from %zero; 13 is x86's #GP vector
        ;;                                           ; end of the group
        ALU0  addil %r40,%zero,0x00237084  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; CMS copy B's descriptor
        imm32 0x00237084
        ;;
        ALU0  ori %r41,%zero,1
        BRU   call 0x0a85a0 {t=4}                    ; the one routine all four sites call
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a8ab0 {t=4}                      ; and the one address all four go on to
        ;;
L_0a90a8:

; ---- the site that asks for region type 0 ----
        LSU   st [%r37],%zero ; sel=12
        ALU1  000100000 %r13,%r34,%zero  {op=0x020}
        ;;
        ALU0  addil %r40,%zero,0x00237080  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; CMS copy A's descriptor
        imm32 0x00237080
        ;;
        ALU0  or %r41,%zero,%zero
        BRU   call 0x0a85a0 {t=4}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a8ab0 {t=4}
        ;;
L_0a90c8:

; ---- the site that asks for region type 2 ----
        LSU   st [%r38],%zero ; sel=12
        ALU1  000100000 %r13,%r34,%zero  {op=0x020}
        ;;
        ALU0  addil %r40,%zero,0x00237088  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; a descriptor the chapter's flash map does not name
        imm32 0x00237088
        ;;
        ALU0  ori %r41,%zero,2
        BRU   call 0x0a85a0 {t=4}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a8ab0 {t=4}
        ;;
L_0a90e8:

; ---- the site that asks for region type 3 ----
        LSU   st [%r39],%zero ; sel=12
        ALU1  000100000 %r13,%r34,%zero  {op=0x020}
        ;;
        ALU0  addil %r40,%zero,0x0023708c  {op=0x183}  {rb=0}  {w=0}  {imm=0x00}  ; nor does the map name this one
        imm32 0x0023708c
        ;;
        ALU0  ori %r41,%zero,3
        BRU   call 0x0a85a0 {t=4}
        ;;
        ALU0  nop  {op=0x148}
        BRU   br 0x0a8ab0 {t=4}
        ;;
