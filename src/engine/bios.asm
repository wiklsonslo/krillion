;==============================================================================
; bios.asm -- thin wrappers around the PlayStation BIOS functions we use.
;
; HOW A BIOS CALL WORKS
;   The BIOS exposes three function tables reached by jumping to 0xA0, 0xB0
;   or 0xC0 with the function number in $t1. Arguments/results use the normal
;   convention ($a0-$a3 in, $v0 out). The BIOS returns to whatever is in $ra.
;
;   Each wrapper below is a TAIL CALL: it does `jr` (not `jal`) to the BIOS,
;   so $ra still holds OUR caller's return address and the BIOS returns
;   straight to them. That is why the wrappers have no prologue.
;
;       addiu $t2, $zero, 0xB0     ; vector address
;       jr    $t2                  ; go...
;       addiu $t1, $zero, 0x12     ; ...delay slot: runs BEFORE the jump lands,
;                                  ;    so $t1 = function number on arrival
;
; CLOBBERS (all wrappers): $t0-$t9, $a0-$a3, $v0, $v1, $at -- assume every
;   caller-saved register is destroyed. $s0-$s7, $sp, $ra are preserved.
;
; STACK RULE: printf is variadic and writes $a0-$a3 into the CALLER's
;   0..15($sp). Any procedure that calls bios_printf (or a hook that might)
;   must have a 16-byte argument area at the bottom of its stack frame.
;==============================================================================

;------------------------------------------------------------------------------
; bios_printf  --  A(3Fh) printf(fmt, ...)
;   In : $a0 = pointer to zero-terminated format string (%d %s %x supported)
;        $a1-$a3 = up to three format arguments
;   Out: nothing useful
;   Text goes to the TTY: PCSX-Redux shows it in its log window.
;------------------------------------------------------------------------------
bios_printf:
    addiu   $t2, $zero, BIOS_A0
    jr      $t2
    addiu   $t1, $zero, 0x3F        ; delay slot: function number

;------------------------------------------------------------------------------
; bios_InitPad  --  B(12h) InitPad(buf1, size1, buf2, size2)
;   In : $a0 = port 1 receive buffer, $a1 = its size (0x22)
;        $a2 = port 2 receive buffer, $a3 = its size (0x22)
;   Out: nothing useful
;   Registers the buffers; the BIOS vblank handler will refill them.
;------------------------------------------------------------------------------
bios_InitPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x12        ; delay slot: function number

;------------------------------------------------------------------------------
; bios_StartPad  --  B(13h) StartPad()
;   In : nothing.  Out: nothing useful.
;   Enables the vblank interrupt so the BIOS starts reading the pads.
;------------------------------------------------------------------------------
bios_StartPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x13        ; delay slot: function number

;------------------------------------------------------------------------------
; bios_ChangeClearPad  --  B(5Bh) ChangeClearPad(flag)
;   In : $a0 = 1 -> the BIOS pad handler acknowledges the vblank IRQ itself.
;   Out: nothing useful
;   We have no interrupt handler of our own, so we want flag = 1. (SDKs that
;   install their own vsync handler pass 0 here instead.)
;------------------------------------------------------------------------------
bios_ChangeClearPad:
    addiu   $t2, $zero, BIOS_B0
    jr      $t2
    addiu   $t1, $zero, 0x5B        ; delay slot: function number

;------------------------------------------------------------------------------
; bios_ExitCriticalSection  --  syscall(2): enable interrupts
;   In : nothing.  Out: nothing useful.
;   Not a table call: it's the `syscall` instruction with $a0 = 2.
;------------------------------------------------------------------------------
bios_ExitCriticalSection:
    addiu   $a0, $zero, 2
    syscall
    jr      $ra
    nop
