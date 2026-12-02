timer_init:
    lui     $t0, IO_BASE_HI         ; t0 = 0x1F800000 (I/O base)
    li      $t1, RCNT_MODE_HBLANK
    sw      $t1, RCNT1_MODE($t0)    ; clock = HBLANK, free-running
    lw      $t1, RCNT1_COUNT($t0)   ; current scanline count
    nop                             ; load delay
    andi    $t1, $t1, 0xFFFF
    la      $t2, g_frame_mark
    sw      $t1, 0($t2)
    jr      $ra
    nop

wait_frame:
    lui     $t0, IO_BASE_HI
    la      $t1, g_frame_mark
    lw      $t2, 0($t1)             ; t2 = mark (scanline count at last frame)
@@spin:
    lw      $t3, RCNT1_COUNT($t0)   ; t3 = scanline count now
    nop                             ; load delay
    subu    $t4, $t3, $t2
    andi    $t4, $t4, 0xFFFF        ; t4 = scanlines since mark (wrap-safe)
    sltiu   $t5, $t4, HBLANKS_PER_FRAME
    bnez    $t5, @@spin             ; less than a frame yet -> keep waiting
    nop

    addiu   $t2, $t2, HBLANKS_PER_FRAME
    andi    $t2, $t2, 0xFFFF
    sw      $t2, 0($t1)             ; mark += one frame

    la      $t1, g_frame_count
    lw      $t2, 0($t1)
    nop                             ; load delay
    addiu   $t2, $t2, 1
    sw      $t2, 0($t1)
    jr      $ra
    nop

timer_start:
    la      $t0, g_timer_frames
    sw      $a0, 0($t0)
    jr      $ra
    nop

timer_tick:
    la      $t0, g_timer_frames
    lw      $t1, 0($t0)
    nop                             ; load delay
    beqz    $t1, @@store            ; already 0: don't go negative
    nop
    addiu   $t1, $t1, -1
@@store:
    sw      $t1, 0($t0)
    move    $v1, $t1                ; v1 = frames left
    sltiu   $v0, $t1, 1             ; v0 = (frames left == 0)
    jr      $ra
    nop

timer_seconds:
    addiu   $a0, $a0, (FRAMES_PER_SECOND - 1)
    li      $t0, FRAMES_PER_SECOND
    divu    $a0, $t0                ; LO = quotient, HI = remainder
    mflo    $v0
    jr      $ra
    nop
