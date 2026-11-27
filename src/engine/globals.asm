;==============================================================================
; globals.asm -- engine variables. They live inside the EXE image, so the
; BIOS loads them with their initial values. All words, word-aligned.
;==============================================================================
.align 4

g_state:            .word 0         ; current STATE_* number
g_score:            .word 0         ; running total for this game
g_prompt_index:     .word 0         ; 0-6: which prompt we're on
g_entry_ptr:        .word 0         ; &prompt_bank[g_prompt_index]
g_cursor:           .word 0         ; highlighted option 0-3

g_timer_frames:     .word 0         ; countdown: frames left on this prompt
g_frame_mark:       .word 0         ; root counter 1 value at the last frame
g_frame_count:      .word 0         ; frames since boot (debug aid)

g_last_choice:      .word NO_CHOICE ; option picked on the last prompt (-1 = none)
g_last_points:      .word 0         ; points earned on the last prompt
g_last_tier:        .word 0         ; TIER_* of the last prompt
g_result_frames:    .word 0         ; frames left on the result screen

g_pad_held:         .word 0         ; buttons held now        (1 = held)
g_pad_pressed:      .word 0         ; buttons pressed this frame

; BIOS pad receive buffers. Must stay adjacent (input_init fills both in one
; loop) and word-aligned. The BIOS writes into these from its interrupt.
pad_buf0:           .fill PAD_BUF_ALLOC, 0xFF   ; controller port 1
pad_buf1:           .fill PAD_BUF_ALLOC, 0xFF   ; controller port 2
