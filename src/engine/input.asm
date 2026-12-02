input_init:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $t0, pad_buf0
    li      $t1, (PAD_BUF_ALLOC * 2 / 4)    ; word count
    addiu   $t2, $zero, -1                  ; 0xFFFFFFFF
@@fill:
    sw      $t2, 0($t0)
    addiu   $t0, $t0, 4
    addiu   $t1, $t1, -1
    bnez    $t1, @@fill
    nop

    la      $a0, pad_buf0           ; port 1 buffer
    li      $a1, PAD_BUF_SIZE
    la      $a2, pad_buf1           ; port 2 buffer
    li      $a3, PAD_BUF_SIZE
    jal     bios_InitPad
    nop
    jal     bios_StartPad
    nop
    li      $a0, 1                  ; BIOS acknowledges the vblank IRQ
    jal     bios_ChangeClearPad
    nop
    jal     bios_ExitCriticalSection    ; make sure interrupts are on
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

input_poll:
    la      $t0, pad_buf0
    lbu     $t1, 0($t0)             ; t1 = status byte
    lhu     $t2, 2($t0)             ; t2 = buttons, active-low
    bnez    $t1, @@no_pad           ; status != 0 -> no controller
    nop
    beqz    $t2, @@no_pad           ; no data yet -> no controller
    nop
    xori    $t2, $t2, 0xFFFF        ; flip to active-high: 1 = held
    b       @@have_buttons
    nop
@@no_pad:
    move    $t2, $zero
@@have_buttons:
    la      $t3, g_pad_held
    lw      $t4, 0($t3)             ; t4 = last frame's held buttons
    nop                             ; load delay
    nor     $t4, $t4, $zero         ; t4 = NOT previous
    and     $t5, $t2, $t4           ; t5 = held now AND NOT held before
    sw      $t2, 0($t3)             ; g_pad_held = now
    la      $t3, g_pad_pressed
    sw      $t5, 0($t3)             ; g_pad_pressed = new presses
    move    $v0, $t5
    move    $v1, $t2
    jr      $ra
    nop

input_pressed:
    la      $t0, g_pad_pressed
    lw      $v0, 0($t0)
    nop                             ; load delay
    and     $v0, $v0, $a0
    jr      $ra
    nop

cursor_update:
    la      $t0, g_cursor
    lw      $t1, 0($t0)             ; t1 = old cursor
    nop                             ; load delay
    move    $t2, $t1                ; t2 = new cursor (starts as old)

    andi    $t3, $a0, PAD_UP
    beqz    $t3, @@check_down       ; Up not pressed
    nop
    beqz    $t2, @@check_down       ; already at the top -> clamp
    nop
    addiu   $t2, $t2, -1            ; move up one
@@check_down:
    andi    $t3, $a0, PAD_DOWN
    beqz    $t3, @@store            ; Down not pressed
    nop
    sltiu   $t4, $t2, CURSOR_MAX    ; t4 = 1 if cursor < 3
    beqz    $t4, @@store            ; already at the bottom -> clamp
    nop
    addiu   $t2, $t2, 1             ; move down one
@@store:
    sw      $t2, 0($t0)
    xor     $v0, $t2, $t1           ; 0 if unchanged
    sltu    $v0, $zero, $v0         ; normalise to 0 / 1
    jr      $ra
    nop
