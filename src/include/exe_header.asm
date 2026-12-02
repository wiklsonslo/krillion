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
