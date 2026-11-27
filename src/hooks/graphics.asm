;==============================================================================
; graphics.asm -- ROLE 3 OWNS THIS FILE.
;
; TODO(Role 3): replace each stub body with real GPU drawing. Keep the label
; names, the arguments and the rules below; the engine (main.asm) calls these
; at fixed points. See docs/HOOKS_SPEC.md.
;
; For now every stub prints what the screen WOULD show to the BIOS TTY
; (PCSX-Redux Logs window), so the engine is fully playable without graphics.
;
; RULES FOR EVERY HOOK
;   * may clobber $t0-$t9, $a0-$a3, $v0, $v1
;   * must preserve $s0-$s7, $sp (save/restore any $s you use)
;   * must keep a 16-byte argument area at 0($sp) if it calls the BIOS
;   * must return quickly (no waiting for input or vsync: the engine owns
;     the frame loop)
;==============================================================================

;------------------------------------------------------------------------------
; gfx_init -- one-time GPU setup. Called once at boot, before the first frame.
;   In/Out: nothing.
;   TODO(Role 3): reset GPU, set display mode, clear VRAM, load font/textures.
;------------------------------------------------------------------------------
gfx_init:
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_end_frame -- called once at the END of every frame (after the state's
; update and any draw hooks).
;   In/Out: nothing.
;   TODO(Role 3): flip display/draw buffers or flush a primitive list here.
;------------------------------------------------------------------------------
gfx_end_frame:
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_title -- draw the title screen. Called once on entering TITLE.
;   In/Out: nothing.
;   TODO(Role 3): draw title art + "PRESS START".
;------------------------------------------------------------------------------
gfx_draw_title:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $a0, str_gfx_title
    jal     bios_printf
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_prompt -- draw a prompt and its 4 options. Called once on
; entering PROMPT.
;   In : $a0 = pointer to the prompt_bank entry (layout: docs/PROMPT_BANK_SPEC.md)
;        $a1 = prompt index 0-6 (show it as 1-7)
;        $a2 = running score
;   Out: nothing
;   TODO(Role 3): draw the prompt text and the 4 option texts. Do NOT show the
;   point values on the real screen (the TTY stub shows them for testing).
;   Uses (and saves) $s0 = entry, $s1 = option loop counter.
;------------------------------------------------------------------------------
gfx_draw_prompt:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    sw      $s1, 20($sp)
    move    $s0, $a0

    ; "PROMPT n of 7 (score s)"
    move    $a3, $a2                ; a3 = score
    li      $a2, PROMPTS_PER_ROUND  ; a2 = 7
    addiu   $a1, $a1, 1             ; a1 = index shown as 1-7
    la      $a0, str_gfx_prompt_hdr
    jal     bios_printf
    nop

    ; the prompt text
    lw      $a1, PB_TEXT($s0)
    la      $a0, str_gfx_prompt_text
    jal     bios_printf
    nop

    ; the 4 options
    move    $s1, $zero
@@option:
    sll     $t0, $s1, 2             ; option * 4
    addu    $t0, $s0, $t0
    lw      $a2, PB_OPT_TEXT($t0)   ; a2 = option text
    lw      $a3, PB_OPT_POINTS($t0) ; a3 = points (debug only)
    addiu   $a1, $s1, 1             ; a1 = option number 1-4
    la      $a0, str_gfx_option
    jal     bios_printf
    nop
    addiu   $s1, $s1, 1
    sltiu   $t0, $s1, OPTIONS_PER_PROMPT
    bnez    $t0, @@option
    nop

    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_cursor -- move the highlight. Called on entering PROMPT (cursor 0)
; and every time the cursor moves.
;   In : $a0 = highlighted option 0-3
;        $a1 = pointer to the prompt_bank entry
;   Out: nothing
;   TODO(Role 3): un-highlight the old option, highlight option $a0.
;------------------------------------------------------------------------------
gfx_draw_cursor:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    sll     $t0, $a0, 2
    addu    $t0, $a1, $t0
    lw      $a2, PB_OPT_TEXT($t0)   ; a2 = highlighted option's text
    addiu   $a1, $a0, 1             ; a1 = option number 1-4
    la      $a0, str_gfx_cursor
    jal     bios_printf
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_timer -- update the countdown display. Called EVERY frame during
; PROMPT.
;   In : $a0 = frames left (719 .. 1)
;        $a1 = seconds left, rounded up (12 .. 1)
;   Out: nothing
;   TODO(Role 3): draw the number and/or a shrinking bar. Cheap: every frame.
;   The stub only prints when the seconds value changes (frames % 60 == 59).
;------------------------------------------------------------------------------
gfx_draw_timer:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    li      $t0, FRAMES_PER_SECOND
    divu    $a0, $t0
    mfhi    $t1                     ; t1 = frames % 60
    li      $t2, (FRAMES_PER_SECOND - 1)
    bne     $t1, $t2, @@done        ; not a new second: print nothing
    nop
    la      $a0, str_gfx_timer      ; a1 already = seconds
    jal     bios_printf
    nop
@@done:
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_result -- show how the last prompt went. Called once on entering
; RESULT.
;   In : $a0 = tier 0-4 (TIER_*; name via tier_name_table)
;        $a1 = points earned (0 on timeout)
;        $a2 = new total score
;        $a3 = option picked 0-3, or -1 if the timer ran out
;   Out: nothing
;   TODO(Role 3): draw tier banner, "+N", total.
;   Uses (and saves) $s0 = picked option.
;------------------------------------------------------------------------------
gfx_draw_result:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    move    $s0, $a3

    sll     $t0, $a0, 2
    la      $t1, tier_name_table
    addu    $t1, $t1, $t0
    lw      $t2, 0($t1)             ; t2 = tier name
    move    $a3, $a2                ; a3 = total
    move    $a2, $a1                ; a2 = points
    move    $a1, $t2                ; a1 = tier name
    la      $a0, str_gfx_result
    jal     bios_printf
    nop

    bltz    $s0, @@no_pick
    nop
    addiu   $a1, $s0, 1             ; option shown as 1-4
    la      $a0, str_gfx_picked
    jal     bios_printf
    nop
    b       @@done
    nop
@@no_pick:
    la      $a0, str_gfx_no_pick
    jal     bios_printf
    nop
@@done:
    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

;------------------------------------------------------------------------------
; gfx_draw_final -- show the total score. Called once on entering FINAL.
;   In : $a0 = total score
;   Out: nothing
;   TODO(Role 3): draw final score screen + "PRESS START TO PLAY AGAIN".
;------------------------------------------------------------------------------
gfx_draw_final:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    move    $a1, $a0
    la      $a0, str_gfx_final
    jal     bios_printf
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; Stub text (Role 3 can delete these along with the stubs)
;------------------------------------------------------------------------------
str_gfx_title:
    .ascii  "[gfx] ======== TRIVIA ========"
    .byte   10
    .ascii  "[gfx] Press START or X to begin"
    .byte   10, 0
str_gfx_prompt_hdr:
    .byte   10
    .ascii  "[gfx] ---- PROMPT %d of %d ----  (score %d)"
    .byte   10, 0
str_gfx_prompt_text:
    .ascii  "[gfx] %s"
    .byte   10, 0
str_gfx_option:
    .ascii  "[gfx]   %d) %s   [%d pts]"
    .byte   10, 0
str_gfx_cursor:
    .ascii  "[gfx] cursor -> %d) %s"
    .byte   10, 0
str_gfx_timer:
    .ascii  "[gfx] timer: %d s"
    .byte   10, 0
str_gfx_result:
    .ascii  "[gfx] RESULT: %s  +%d pts  (total %d)"
    .byte   10, 0
str_gfx_picked:
    .ascii  "[gfx]   you picked option %d"
    .byte   10, 0
str_gfx_no_pick:
    .ascii  "[gfx]   no answer before time ran out"
    .byte   10, 0
str_gfx_final:
    .byte   10
    .ascii  "[gfx] ======== FINAL SCORE: %d ========"
    .byte   10
    .ascii  "[gfx] Press START or X to play again"
    .byte   10, 0
.align 4
