bios_printf:
    addiu   $t2, $zero, BIOS_A0
    jr      $t2
    addiu   $t1, $zero, 0x3F        ; delay slot: function number

bios_InitPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x12        ; delay slot: function number

bios_StartPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x13        ; delay slot: function number

bios_ChangeClearPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x5B        ; delay slot: function number

bios_ExitCriticalSection:
    addiu   $a0, $zero, 2
    syscall
    jr      $ra
    nop
