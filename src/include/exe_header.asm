;==============================================================================
; exe_header.asm -- the 0x800-byte PS-X EXE header.
;
; main.asm opens the output with  .create "...", 0x8000F800  so byte 0 of the
; file corresponds to address 0x8000F800. This header fills file bytes
; 0x000-0x7FF; the code that follows therefore lands at file offset 0x800,
; which the BIOS copies to RAM address 0x80010000 (t_addr below).
;
;   offset  field      value
;   0x00    magic      "PS-X EXE"
;   0x08    (zero)     8 bytes
;   0x10    pc0        entry point (label `entry` in main.asm)
;   0x14    gp0        0 (we don't use $gp)
;   0x18    t_addr     0x80010000  where the code/data block is loaded
;   0x1C    t_size     size of that block, a multiple of 0x800
;   0x20    d_addr/size, 0x28 b_addr/size  -- unused, 0
;   0x30    s_addr     0x801FFFF0  initial stack pointer (top of 2 MB RAM)
;   0x34    s_size     0
;   0x4C    region     "Sony Computer Entertainment Inc. for North America area"
;
; `image_end` is defined at the very end of main.asm (after a .align 0x800).
;==============================================================================

LOAD_ADDRESS        equ 0x80010000
STACK_TOP           equ 0x801FFFF0

exe_header:
    .ascii  "PS-X EXE"                      ; 0x00 magic
    .word   0, 0                            ; 0x08 reserved
    .word   entry                           ; 0x10 initial PC
    .word   0                               ; 0x14 initial GP
    .word   LOAD_ADDRESS                    ; 0x18 destination address
    .word   image_end - LOAD_ADDRESS        ; 0x1C size of loaded block
    .word   0, 0                            ; 0x20 data section (unused)
    .word   0, 0                            ; 0x28 bss section (unused)
    .word   STACK_TOP                       ; 0x30 initial SP
    .word   0                               ; 0x34 SP offset
    .fill   0x4C - 0x38, 0                  ; 0x38 reserved
    .ascii  "Sony Computer Entertainment Inc. for North America area"
    .align  0x800                           ; pad header to 0x800 bytes
                                            ; -> next byte is at 0x80010000
