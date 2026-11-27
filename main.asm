;==============================================================================
;  main.asm -- Trivia game for the PlayStation: GAME ENGINE (Role 1)
;
;  Target : Sony PlayStation, MIPS R3000A, assembled with ARMIPS
;  Output : build/trivia.exe -- PS-X EXE (0x800-byte header, code at 0x80010000)
;  Build  : ./build.sh   (macOS / Linux)      build.bat   (Windows)
;  Run    : PCSX-Redux -> File > Load binary -> build/trivia.exe
;           Until Role 3's graphics land, every screen is printed as text to
;           the BIOS TTY, which PCSX-Redux shows in its Logs window.
;
;  FILES
;   main.asm                    this file: entry point + state machine
;   src/include/constants.inc   every named constant (states, pad bits, layout)
;   src/include/exe_header.asm  PS-X EXE header
;   src/engine/timer.asm        frame pacing + countdown timer
;   src/engine/input.asm        controller polling + highlight cursor
;   src/engine/score.asm        prompt lookup, score lookup/tally, tiers
;   src/engine/bios.asm         BIOS call wrappers
;   src/engine/globals.asm      engine variables (RAM)
;   src/engine/strings.asm      engine debug text, state/tier name tables
;   src/data/prompt_bank.asm    ROLE 2: the 7 prompts (placeholder for now)
;   src/hooks/graphics.asm      ROLE 3: draw hooks (TTY stubs for now)
;   src/hooks/sound.asm         ROLE 3: sound hooks (TTY stubs for now)
;
;------------------------------------------------------------------------------
;  REGISTER CONVENTION (every procedure in the project follows this)
;------------------------------------------------------------------------------
;   $a0-$a3  arguments 1-4                       caller-saved
;   $v0,$v1  return values                       caller-saved
;   $t0-$t9  temporaries                         caller-saved: ANY call may
;                                                trash them
;   $s0-$s7  values that must survive a call     callee-saved: a procedure
;                                                that uses one saves it on the
;                                                stack and restores it
;   $ra      return address                      saved on the stack by any
;                                                procedure that calls another
;   $sp      stack pointer, grows down, kept 8-byte aligned
;   $at      reserved for the assembler (la/li/etc. may use it)
;   $k0,$k1  reserved for the BIOS interrupt handler -- never use
;   $gp,$fp  unused
;
;  Non-leaf stack frame:
;       N-4($sp)  saved $ra
;       N-8($sp)  saved $s0, then $s1 at N-12 ...
;       0..15($sp) argument home area. REQUIRED: BIOS printf (used by the
;                 hook stubs) stores $a0-$a3 into its caller's 0..15($sp).
;
;  R3000A hazards ARMIPS does NOT fix for us:
;   * Branch delay slot: the instruction right after any branch/jump ALWAYS
;     runs. We put `nop` there (the BIOS wrappers are the one exception).
;   * Load delay slot: a register loaded by lw/lh/lb is not ready for the very
;     next instruction. We put a `nop` there when the next instruction needs it.
;   * Pseudo-instructions `la` and sometimes `li` expand to 2 instructions,
;     so they never go in a delay slot.
;
;------------------------------------------------------------------------------
;  STATE MACHINE
;------------------------------------------------------------------------------
;
;   boot
;     |      START/X              index < 7
;     v   +-------+ -------> +-------+ ----------> +--------+
;         | TITLE |          | ROUND |             | PROMPT |
;         +-------+          +-------+ <--+        +--------+
;             ^                  |        |             |  X pressed, or
;             |                  |        | 2.5 s or X  |  timer reaches 0
;             |       index == 7 |        | index += 1  v
;         +---------+            v        |        +--------+
;         | RESTART |        +-------+    +------- | RESULT |
;         +---------+ <----- | FINAL |             +--------+
;          (reset)   START/X +-------+
;
;  Every state has two routines, found through two jump tables:
;   enter  : runs ONCE on the frame the state is entered (set up, draw screen)
;   update : runs EVERY frame while in the state; returns the next state in $v0
;            (returning its own number means "stay").
;
;  ROUND is the loop controller for the 7 prompts: it holds no screen, it just
;  looks at g_prompt_index and sends us to PROMPT or FINAL.
;==============================================================================

.psx                                        ; R3000A instruction set
.create "build/trivia.exe", 0x8000F800      ; file byte 0 = address 0x8000F800

.include "src/include/constants.inc"
.include "src/include/exe_header.asm"       ; 0x800 bytes -> we're at 0x80010000

;==============================================================================
; entry -- program start (header PC0 points here).
;   The BIOS has set $sp = 0x801FFFF0. Never returns.
;   $s0 holds the current state number for the life of the program; since
;   entry never returns, it doesn't need to save $s0 for anyone.
;==============================================================================
entry:
    addiu   $sp, $sp, -16           ; argument home area for the calls below

    jal     game_boot               ; init timer, controller, hooks, variables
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
    jal     wait_frame              ; 1) wait for the next 1/60 s frame
    nop
    jal     input_poll              ; 2) read the pad -> g_pad_held, g_pad_pressed
    nop
    move    $a0, $s0
    jal     state_update            ; 3) this state's per-frame logic
    nop                             ;    -> $v0 = next state
    beq     $v0, $s0, @@same_state  ; 4) unchanged? skip the transition
    nop
    move    $s0, $v0                ;    changed: record it ...
    la      $t0, g_state
    sw      $s0, 0($t0)
    move    $a0, $s0
    jal     debug_log_state         ;    ... log it ...
    nop
    move    $a0, $s0
    jal     state_enter             ;    ... and run the new state's enter routine
    nop
@@same_state:
    jal     gfx_end_frame           ; 5) ROLE 3 hook: finish/flip the frame
    nop
    b       main_loop
    nop

;==============================================================================
; state_update -- run the per-frame routine of a state.
;   In : $a0 = state number
;   Out: $v0 = next state number
;   Clobbers: everything caller-saved (it jumps into the state's routine).
;   How: looks up state_update_table[$a0] and jumps there with `jr`. $ra is
;   untouched, so the state routine returns straight to OUR caller (a tail
;   call). A bad state number recovers by going to RESTART.
;==============================================================================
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

;==============================================================================
; state_enter -- run the one-time enter routine of a state.
;   In : $a0 = state number
;   Out: nothing
;   Clobbers: everything caller-saved. Same tail-call trick as state_update.
;==============================================================================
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

;==============================================================================
; debug_log_state -- print "[engine] -> NAME" to the TTY.
;   In : $a0 = state number.   Out: nothing.
;   Clobbers: $t0-$t2, $a0-$a3, $v0, $v1 (calls BIOS printf).
;==============================================================================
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

;==============================================================================
; game_boot -- one-time initialisation, called once from entry.
;   In : nothing.  Out: nothing.
;   Clobbers: everything caller-saved.
;   Order matters: the frame timer and the pad must be running before the
;   first wait_frame / input_poll in the main loop.
;==============================================================================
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
    jal     input_init              ; InitPad / StartPad, enable interrupts
    nop
    jal     gfx_init                ; ROLE 3 hook
    nop
    jal     snd_init                ; ROLE 3 hook
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;==============================================================================
; game_reset -- put all per-game variables back to "new game" values.
;   In : nothing.  Out: nothing.
;   Clobbers: $t0, $t1.   Leaf procedure.
;   Called at boot and by RESTART's enter routine.
;==============================================================================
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

;==============================================================================
; state_nop_enter -- enter routine for states that need no setup (ROUND).
;   In/Out: nothing.  Clobbers: nothing.
;==============================================================================
state_nop_enter:
    jr      $ra
    nop

;##############################################################################
;  TITLE
;##############################################################################

;------------------------------------------------------------------------------
; title_enter -- draw the title screen.
;   In/Out: nothing.  Clobbers: everything caller-saved.
;------------------------------------------------------------------------------
title_enter:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    jal     gfx_draw_title          ; ROLE 3 hook
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; title_update -- wait for START or X.
;   In : nothing (reads g_pad_pressed through input_pressed).
;   Out: $v0 = STATE_ROUND if START/X was pressed this frame, else STATE_TITLE
;   Clobbers: everything caller-saved.
;------------------------------------------------------------------------------
title_update:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    li      $a0, PAD_BEGIN
    jal     input_pressed           ; v0 = buttons in mask newly pressed
    nop
    beqz    $v0, @@stay
    nop
    li      $a0, SND_START
    jal     snd_play                ; ROLE 3 hook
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

;##############################################################################
;  ROUND  (the "for prompt = 0 to 6" loop controller)
;##############################################################################

;------------------------------------------------------------------------------
; round_update -- decide whether another prompt remains.
;   In : nothing (reads g_prompt_index).
;   Out: $v0 = STATE_PROMPT if g_prompt_index < 7, else STATE_FINAL
;   Clobbers: $t0-$t2.   Leaf procedure.
;   (g_prompt_index is reset by game_reset and advanced by result_update.)
;------------------------------------------------------------------------------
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

;##############################################################################
;  PROMPT
;##############################################################################

;------------------------------------------------------------------------------
; prompt_enter -- set up prompt number g_prompt_index.
;   In : nothing (reads g_prompt_index, g_score).
;   Out: nothing. Sets g_entry_ptr, g_cursor = 0, g_last_choice = NO_CHOICE,
;        starts the countdown, draws the prompt and the cursor.
;   Clobbers: everything caller-saved.  Uses (and saves) $s0, $s1.
;     $s0 = pointer to this prompt's prompt_bank entry
;     $s1 = prompt index
;------------------------------------------------------------------------------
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
    jal     gfx_draw_prompt         ; ROLE 3 hook
    nop

    move    $a0, $zero              ; a0 = cursor (0)
    move    $a1, $s0                ; a1 = entry
    jal     gfx_draw_cursor         ; ROLE 3 hook
    nop

    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

;------------------------------------------------------------------------------
; prompt_update -- one frame of a prompt: move cursor, confirm, tick timer.
;   In : nothing (reads g_pad_pressed, g_cursor, g_entry_ptr).
;   Out: $v0 = STATE_RESULT once an answer is locked in or time runs out,
;              else STATE_PROMPT
;   Clobbers: everything caller-saved.  Uses (and saves) $s0, $s1.
;     $s0 = buttons newly pressed this frame
;     $s1 = frames left on the countdown
;   Order: confirm is checked BEFORE the timer ticks, so pressing X on the
;   very last frame still counts.
;------------------------------------------------------------------------------
prompt_update:
    addiu   $sp, $sp, -32
    sw      $ra, 28($sp)
    sw      $s0, 24($sp)
    sw      $s1, 20($sp)

    la      $t0, g_pad_pressed
    lw      $s0, 0($t0)
    nop                             ; load delay

    ; ---- 1) Up/Down moves the highlight (clamped to 0..3) ----
    move    $a0, $s0
    jal     cursor_update           ; v0 = 1 if the cursor moved
    nop
    beqz    $v0, @@no_move
    nop
    la      $t0, g_cursor
    lw      $a0, 0($t0)             ; a0 = new cursor
    la      $t1, g_entry_ptr
    lw      $a1, 0($t1)             ; a1 = entry
    jal     gfx_draw_cursor         ; ROLE 3 hook
    nop
    li      $a0, SND_MOVE
    jal     snd_play                ; ROLE 3 hook
    nop
@@no_move:

    ; ---- 2) X locks in the highlighted option ----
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

    ; ---- 3) countdown ----
    jal     timer_tick              ; v0 = 1 if expired, v1 = frames left
    nop
    move    $s1, $v1
    beqz    $v0, @@still_time
    nop
    li      $a0, SND_TIMEOUT
    jal     snd_play                ; ROLE 3 hook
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
    jal     gfx_draw_timer          ; ROLE 3 hook
    nop
    li      $v0, STATE_PROMPT

@@done:
    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

;------------------------------------------------------------------------------
; prompt_commit -- score the player's choice for the current prompt.
;   In : $a0 = option index 0-3, or NO_CHOICE (-1) on timeout
;   Out: nothing. Sets g_last_choice, g_last_points, g_last_tier and adds the
;        points to g_score. Plays SND_CONFIRM for a real pick.
;   Clobbers: everything caller-saved.  Uses (and saves) $s0, $s1.
;     $s0 = choice, $s1 = points earned
;------------------------------------------------------------------------------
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
    jal     score_lookup            ; v0 = points for that option (0 if none)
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
    jal     snd_play                ; ROLE 3 hook
    nop
@@no_sound:
    lw      $ra, 28($sp)
    lw      $s0, 24($sp)
    lw      $s1, 20($sp)
    addiu   $sp, $sp, 32
    jr      $ra
    nop

;##############################################################################
;  RESULT
;##############################################################################

;------------------------------------------------------------------------------
; result_enter -- start the result display timer and draw the result.
;   In : nothing (reads g_last_tier, g_last_points, g_score, g_last_choice).
;   Out: nothing. Sets g_result_frames = RESULT_FRAMES.
;   Clobbers: everything caller-saved.
;------------------------------------------------------------------------------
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
    jal     gfx_draw_result         ; ROLE 3 hook
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; result_update -- hold the result screen, then move to the next prompt.
;   In : nothing (reads g_result_frames, g_pad_pressed).
;   Out: $v0 = STATE_ROUND when the display time is over, or X is pressed
;              after the first RESULT_SKIP_DELAY frames; else STATE_RESULT.
;        On leaving, g_prompt_index is incremented.
;   Clobbers: $t0-$t4.   Leaf procedure.
;------------------------------------------------------------------------------
result_update:
    la      $t0, g_result_frames
    lw      $t1, 0($t0)
    nop                             ; load delay
    addiu   $t1, $t1, -1            ; one frame of display time used
    sw      $t1, 0($t0)
    blez    $t1, @@advance          ; time's up
    nop

    ; allow skipping only once t1 <= RESULT_FRAMES - RESULT_SKIP_DELAY,
    ; so a double-tap on X doesn't skip the result instantly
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

;##############################################################################
;  FINAL
;##############################################################################

;------------------------------------------------------------------------------
; final_enter -- show the total score.
;   In : nothing (reads g_score).  Out: nothing.
;   Clobbers: everything caller-saved.
;------------------------------------------------------------------------------
final_enter:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    la      $t0, g_score
    lw      $a0, 0($t0)             ; a0 = total score
    jal     gfx_draw_final          ; ROLE 3 hook
    nop
    li      $a0, SND_FINAL
    jal     snd_play                ; ROLE 3 hook
    nop

    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; final_update -- wait for START or X to play again.
;   In : nothing.
;   Out: $v0 = STATE_RESTART if START/X pressed this frame, else STATE_FINAL
;   Clobbers: everything caller-saved.
;------------------------------------------------------------------------------
final_update:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    li      $a0, PAD_BEGIN
    jal     input_pressed
    nop
    li      $t0, STATE_FINAL        ; assume "stay" ...
    beqz    $v0, @@done
    nop
    li      $t0, STATE_RESTART      ; ... unless START/X was pressed
@@done:
    move    $v0, $t0
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;##############################################################################
;  RESTART
;##############################################################################

;------------------------------------------------------------------------------
; restart_enter -- wipe per-game state.
;   In/Out: nothing.  Clobbers: whatever game_reset clobbers ($t0, $t1).
;   Tail-calls game_reset (jumps with `j`, so game_reset returns to our caller).
;------------------------------------------------------------------------------
restart_enter:
    j       game_reset
    nop

;------------------------------------------------------------------------------
; restart_update -- go straight back to the title.
;   In : nothing.  Out: $v0 = STATE_TITLE.  Clobbers: nothing else.
;------------------------------------------------------------------------------
restart_update:
    li      $v0, STATE_TITLE
    jr      $ra
    nop

;==============================================================================
; Engine modules
;==============================================================================
.include "src/engine/timer.asm"
.include "src/engine/input.asm"
.include "src/engine/score.asm"
.include "src/engine/bios.asm"

;==============================================================================
; Teammate modules -- ROLE 3 replaces these stubs with real graphics/sound
;==============================================================================
.include "src/hooks/graphics.asm"
.include "src/hooks/sound.asm"

;==============================================================================
; Data
;==============================================================================
.align 4
; State jump tables -- order MUST match the STATE_* numbers in constants.inc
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
.include "src/data/prompt_bank.asm"         ; ROLE 2

; Build-time check: the engine indexes prompt_bank with entry * 36 bytes and
; plays exactly PROMPTS_PER_ROUND prompts. Fail the build if Role 2's table
; doesn't match, instead of reading garbage at run time.
.if (prompt_bank_end - prompt_bank) != (PROMPTS_PER_ROUND * PROMPT_SIZE)
    .error "prompt_bank must hold exactly 7 entries of 36 bytes (see docs/PROMPT_BANK_SPEC.md)"
.endif

;==============================================================================
; End of image. Pad to a 2 KB boundary: the header's t_size must be a
; multiple of 0x800.
;==============================================================================
.align 0x800
image_end:

.close
