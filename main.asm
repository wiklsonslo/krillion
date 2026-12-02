.psx                                        ; R3000A instruction set
.create "build/trivia.exe", 0x8000F800      ; file byte 0 = address 0x8000F800

.include "src/include/constants.inc"
.include "src/include/exe_header.asm"       ; 0x800 bytes -> we're at 0x80010000

entry:
    addiu   $sp, $sp, -16           ; argument space for calls

    jal     game_boot               ; one-time setup
    nop

    li      $s0, STATE_TITLE        ; first state
    la      $t0, g_state
    sw      $s0, 0($t0)
    move    $a0, $s0
    jal     debug_log_state         ; "[engine] -> TITLE"
    nop
    move    $a0, $s0
    jal     state_enter             ; draw the title screen
    nop

main_loop:
    jal     wait_frame              ; wait for the next frame
    nop
    jal     input_poll              ; read the controller
    nop
    move    $a0, $s0
    jal     state_update            ; v0 = next state
    nop
    beq     $v0, $s0, @@same_state  ; same state: skip
    nop
    move    $s0, $v0                ; new state
    la      $t0, g_state
    sw      $s0, 0($t0)
    move    $a0, $s0
    jal     debug_log_state
    nop
    move    $a0, $s0
    jal     state_enter             ; run its enter routine
    nop
@@same_state:
    jal     gfx_end_frame           ; finish the frame
    nop
    b       main_loop
    nop

state_update:
    sltiu   $t0, $a0, STATE_COUNT   ; t0 = 1 if 0 <= a0 < STATE_COUNT
    bnez    $t0, @@valid
    nop
    li      $v0, STATE_RESTART      ; corrupted state -> reset the game
    jr      $ra
    nop
@@valid:
    sll     $t0, $a0, 2             ; table offset = state * 4 bytes
    la      $t1, state_update_table
    addu    $t1, $t1, $t0
    lw      $t2, 0($t1)             ; t2 = address of the update routine
    nop                             ; load delay
    jr      $t2                     ; tail call
    nop

state_enter:
    sltiu   $t0, $a0, STATE_COUNT
    bnez    $t0, @@valid
    nop
    jr      $ra                     ; bad state: do nothing
    nop
@@valid:
    sll     $t0, $a0, 2
    la      $t1, state_enter_table
    addu    $t1, $t1, $t0
    lw      $t2, 0($t1)
    nop                             ; load delay
    jr      $t2                     ; tail call
    nop

debug_log_state:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    sltiu   $t0, $a0, STATE_COUNT
    beqz    $t0, @@done             ; out of range: print nothing
    nop
    sll     $t0, $a0, 2
    la      $t1, state_name_table
    addu    $t1, $t1, $t0
    lw      $a1, 0($t1)             ; a1 = pointer to the state's name
    la      $a0, str_enter_state    ; a0 = "[engine] -> %s\n"
    jal     bios_printf
    nop
@@done:
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

game_boot:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $a0, str_boot
    jal     bios_printf
    nop
    jal     game_reset              ; score = 0, prompt index = 0, ...
    nop
    jal     timer_init              ; start root counter 1 (frame clock)
    nop
    jal     input_init              ; start the controller driver
    nop
    jal     gfx_init
    nop
    jal     snd_init
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

game_reset:
    la      $t0, g_score
    sw      $zero, 0($t0)
    la      $t0, g_prompt_index
    sw      $zero, 0($t0)
    la      $t0, g_cursor
    sw      $zero, 0($t0)
    la      $t0, g_last_points
    sw      $zero, 0($t0)
    la      $t0, g_last_tier
    sw      $zero, 0($t0)
    la      $t0, g_last_choice
    li      $t1, NO_CHOICE
    sw      $t1, 0($t0)
    jr      $ra
    nop

state_nop_enter:
    jr      $ra
    nop

title_enter:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    jal     gfx_draw_title
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

title_update:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    li      $a0, PAD_BEGIN
    jal     input_pressed           ; v0 = buttons in mask newly pressed
    nop
    beqz    $v0, @@stay
    nop
    li      $a0, SND_START
    jal     snd_play
    nop
    li      $v0, STATE_ROUND
    b       @@done
    nop
@@stay:
    li      $v0, STATE_TITLE
@@done:
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

round_update:
    la      $t0, g_prompt_index
    lw      $t1, 0($t0)
    nop                             ; load delay
    sltiu   $t2, $t1, PROMPTS_PER_ROUND
    beqz    $t2, @@round_over
    nop
    li      $v0, STATE_PROMPT
    jr      $ra
    nop
@@round_over:
    li      $v0, STATE_FINAL
    jr      $ra
    nop

prompt_enter:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    sw      $s1, 20($sp)

    la      $t0, g_prompt_index
    lw      $s1, 0($t0)
    nop                             ; load delay
    move    $a0, $s1
    jal     prompt_get              ; v0 = &prompt_bank[index]
    nop
    move    $s0, $v0

    la      $t0, g_entry_ptr        ; remember the entry for update/commit
    sw      $s0, 0($t0)
    la      $t0, g_cursor           ; highlight starts on option 0
    sw      $zero, 0($t0)
    la      $t0, g_last_choice
    li      $t1, NO_CHOICE
    sw      $t1, 0($t0)

    li      $a0, PROMPT_FRAMES
    jal     timer_start             ; countdown = 720 frames (12 s)
    nop

    move    $a0, $s0                ; a0 = entry
    move    $a1, $s1                ; a1 = prompt index (0-6)
    la      $t0, g_score
    lw      $a2, 0($t0)             ; a2 = running score
    jal     gfx_draw_prompt
    nop

    move    $a0, $zero              ; a0 = cursor (0)
    move    $a1, $s0                ; a1 = entry
    jal     gfx_draw_cursor
    nop

    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

prompt_update:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    sw      $s1, 20($sp)

    la      $t0, g_pad_pressed
    lw      $s0, 0($t0)
    nop                             ; load delay

    move    $a0, $s0
    jal     cursor_update           ; v0 = 1 if the cursor moved
    nop
    beqz    $v0, @@no_move
    nop
    la      $t0, g_cursor
    lw      $a0, 0($t0)             ; a0 = new cursor
    la      $t1, g_entry_ptr
    lw      $a1, 0($t1)             ; a1 = entry
    jal     gfx_draw_cursor
    nop
    li      $a0, SND_MOVE
    jal     snd_play
    nop
@@no_move:

    andi    $t0, $s0, PAD_CONFIRM
    beqz    $t0, @@no_confirm
    nop
    la      $t0, g_cursor
    lw      $a0, 0($t0)             ; a0 = chosen option
    jal     prompt_commit
    nop
    li      $v0, STATE_RESULT
    b       @@done
    nop
@@no_confirm:

    jal     timer_tick              ; v0 = 1 if expired, v1 = frames left
    nop
    move    $s1, $v1
    beqz    $v0, @@still_time
    nop
    li      $a0, SND_TIMEOUT
    jal     snd_play
    nop
    li      $a0, NO_CHOICE
    jal     prompt_commit           ; scores 0 points
    nop
    li      $v0, STATE_RESULT
    b       @@done
    nop
@@still_time:
    move    $a0, $s1
    jal     timer_seconds           ; v0 = whole seconds left (rounded up)
    nop
    move    $a1, $v0                ; a1 = seconds left
    move    $a0, $s1                ; a0 = frames left
    jal     gfx_draw_timer
    nop
    li      $v0, STATE_PROMPT

@@done:
    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

prompt_commit:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    sw      $s1, 20($sp)

    move    $s0, $a0
    la      $t0, g_last_choice
    sw      $s0, 0($t0)

    la      $t0, g_entry_ptr
    lw      $a0, 0($t0)             ; a0 = entry
    move    $a1, $s0                ; a1 = choice
    jal     score_lookup            ; v0 = points
    nop
    move    $s1, $v0
    la      $t0, g_last_points
    sw      $s1, 0($t0)

    move    $a0, $s1
    jal     score_add               ; g_score += points
    nop

    move    $a0, $s1
    jal     score_tier              ; v0 = tier 0-4
    nop
    la      $t0, g_last_tier
    sw      $v0, 0($t0)

    bltz    $s0, @@no_sound         ; timeout already played SND_TIMEOUT
    nop
    li      $a0, SND_CONFIRM
    jal     snd_play
    nop
@@no_sound:
    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

result_enter:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $t0, g_result_frames
    li      $t1, RESULT_FRAMES
    sw      $t1, 0($t0)

    la      $t0, g_last_tier
    lw      $a0, 0($t0)             ; a0 = tier
    la      $t0, g_last_points
    lw      $a1, 0($t0)             ; a1 = points earned
    la      $t0, g_score
    lw      $a2, 0($t0)             ; a2 = new total
    la      $t0, g_last_choice
    lw      $a3, 0($t0)             ; a3 = choice (-1 = timeout)
    jal     gfx_draw_result
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

result_update:
    la      $t0, g_result_frames
    lw      $t1, 0($t0)
    nop                             ; load delay
    addiu   $t1, $t1, -1            ; one frame of display time used
    sw      $t1, 0($t0)
    blez    $t1, @@advance          ; time's up
    nop

    sltiu   $t2, $t1, (RESULT_FRAMES - RESULT_SKIP_DELAY + 1)
    beqz    $t2, @@stay
    nop
    la      $t3, g_pad_pressed
    lw      $t4, 0($t3)
    nop                             ; load delay
    andi    $t4, $t4, PAD_CONFIRM
    beqz    $t4, @@stay
    nop

@@advance:
    la      $t0, g_prompt_index
    lw      $t1, 0($t0)
    nop                             ; load delay
    addiu   $t1, $t1, 1             ; next prompt
    sw      $t1, 0($t0)
    li      $v0, STATE_ROUND        ; ROUND decides PROMPT vs FINAL
    jr      $ra
    nop
@@stay:
    li      $v0, STATE_RESULT
    jr      $ra
    nop

final_enter:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $t0, g_score
    lw      $a0, 0($t0)             ; a0 = total score
    jal     gfx_draw_final
    nop
    li      $a0, SND_FINAL
    jal     snd_play
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

final_update:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    li      $a0, PAD_BEGIN
    jal     input_pressed
    nop
    li      $t0, STATE_FINAL        ; default: stay
    beqz    $v0, @@done
    nop
    li      $t0, STATE_RESTART      ; START/X pressed: restart
@@done:
    move    $v0, $t0
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

restart_enter:
    j       game_reset
    nop

restart_update:
    li      $v0, STATE_TITLE
    jr      $ra
    nop

.include "src/engine/timer.asm"
.include "src/engine/input.asm"
.include "src/engine/score.asm"
.include "src/engine/bios.asm"

.include "src/hooks/graphics.asm"
.include "src/hooks/sound.asm"

.align 4
state_update_table:
    .word   title_update            ; STATE_TITLE   0
    .word   round_update            ; STATE_ROUND   1
    .word   prompt_update           ; STATE_PROMPT  2
    .word   result_update           ; STATE_RESULT  3
    .word   final_update            ; STATE_FINAL   4
    .word   restart_update          ; STATE_RESTART 5

state_enter_table:
    .word   title_enter             ; STATE_TITLE
    .word   state_nop_enter         ; STATE_ROUND (nothing to set up)
    .word   prompt_enter            ; STATE_PROMPT
    .word   result_enter            ; STATE_RESULT
    .word   final_enter             ; STATE_FINAL
    .word   restart_enter           ; STATE_RESTART

.include "src/engine/globals.asm"
.include "src/engine/strings.asm"
.include "src/data/prompt_bank.asm"

.if (prompt_bank_end - prompt_bank) != (PROMPTS_PER_ROUND * PROMPT_SIZE)
    .error "prompt_bank must hold exactly 7 entries of 36 bytes (see docs/PROMPT_BANK_SPEC.md)"
.endif

.align 0x800
image_end:

.close
