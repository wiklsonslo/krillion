;==============================================================================
; timer.asm -- frame pacing (wait_frame) and the per-prompt countdown.
;
; FRAME CLOCK
;   We don't install our own vblank interrupt handler (the BIOS pad driver
;   already owns that interrupt). Instead we use hardware ROOT COUNTER 1 with
;   its clock source set to HBLANK: it counts scanlines, and one NTSC frame is
;   263 scanlines. wait_frame spins until 263 more scanlines have passed since
;   the last frame, which gives a steady 60 ticks per second.
;
;   The counter is 16 bits and wraps from 0xFFFF to 0, so elapsed time is
;   computed as (now - mark) AND 0xFFFF, which is correct across the wrap.
;
;   g_frame_mark advances by exactly 263 each frame (it is NOT set to "now"),
;   so a slow frame doesn't make the clock drift; the next wait just returns
;   sooner and the countdown stays true to real time.
;
; COUNTDOWN
;   g_timer_frames holds frames left. timer_start loads it, timer_tick
;   subtracts 1 per frame and reports when it reaches 0.
;==============================================================================

;------------------------------------------------------------------------------
; timer_init -- start root counter 1 counting scanlines.
;   In : nothing.  Out: nothing. Sets g_frame_mark = current counter value.
;   Clobbers: $t0-$t2.   Leaf procedure.
;------------------------------------------------------------------------------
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

;------------------------------------------------------------------------------
; wait_frame -- block until the next 1/60 s frame boundary.
;   In : nothing.  Out: nothing. Advances g_frame_mark, increments
;        g_frame_count (handy for debugging).
;   Clobbers: $t0-$t5.   Leaf procedure.
;------------------------------------------------------------------------------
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

;------------------------------------------------------------------------------
; timer_start -- start a countdown.
;   In : $a0 = number of frames (e.g. PROMPT_FRAMES = 720 for 12 s)
;   Out: nothing. Sets g_timer_frames.
;   Clobbers: $t0.   Leaf procedure.
;------------------------------------------------------------------------------
timer_start:
    la      $t0, g_timer_frames
    sw      $a0, 0($t0)
    jr      $ra
    nop

;------------------------------------------------------------------------------
; timer_tick -- consume one frame of the countdown. Call once per frame.
;   In : nothing.
;   Out: $v0 = 1 if the countdown is at 0 (expired), else 0
;        $v1 = frames left after this tick
;   Clobbers: $t0, $t1.   Leaf procedure.
;   Calling it again after expiry keeps returning v0 = 1, v1 = 0.
;------------------------------------------------------------------------------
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

;------------------------------------------------------------------------------
; timer_seconds -- convert frames to whole seconds, rounded up
;                  (so 1..60 frames left shows "1", 61..120 shows "2", ...).
;   In : $a0 = frames
;   Out: $v0 = ceil(frames / 60)
;   Clobbers: $a0, $t0, HI/LO.   Leaf procedure.
;------------------------------------------------------------------------------
timer_seconds:
    addiu   $a0, $a0, (FRAMES_PER_SECOND - 1)
    li      $t0, FRAMES_PER_SECOND
    divu    $a0, $t0                ; LO = quotient, HI = remainder
    mflo    $v0
    jr      $ra
    nop
