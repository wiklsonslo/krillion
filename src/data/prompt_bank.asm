;==============================================================================
; prompt_bank.asm -- ROLE 2 OWNS THIS FILE.
;
; PLACEHOLDER DATA so the engine can be tested standalone: prompts 1-2 are
; real, prompts 3-7 are filler. Replace the whole file with the real bank.
; The exact format is in docs/PROMPT_BANK_SPEC.md. Short version:
;
;   * label `prompt_bank` at the first entry, `prompt_bank_end` right after
;     the last one; exactly 7 entries (the build fails otherwise)
;   * each entry = 9 words (36 bytes):
;       .word  prompt_text, opt0_text, opt1_text, opt2_text, opt3_text
;       .word  opt0_points, opt1_points, opt2_points, opt3_points
;   * texts are .asciiz strings defined below the table
;   * start every label with pb_ so nothing collides with engine labels
;   * mix up the option order: the cursor always starts on option 0
;==============================================================================
.align 4
prompt_bank:
    ; ---- prompt 1 ----
    .word   pb_q1, pb_q1_a, pb_q1_b, pb_q1_c, pb_q1_d
    .word   25, 10, 100, 50

    ; ---- prompt 2 ----
    .word   pb_q2, pb_q2_a, pb_q2_b, pb_q2_c, pb_q2_d
    .word   50, 10, 100, 25

    ; ---- prompts 3-7: filler, all sharing the same option strings ----
    .word   pb_q3, pb_fill_a, pb_fill_b, pb_fill_c, pb_fill_d
    .word   10, 50, 25, 100
    .word   pb_q4, pb_fill_a, pb_fill_b, pb_fill_c, pb_fill_d
    .word   10, 50, 25, 100
    .word   pb_q5, pb_fill_a, pb_fill_b, pb_fill_c, pb_fill_d
    .word   10, 50, 25, 100
    .word   pb_q6, pb_fill_a, pb_fill_b, pb_fill_c, pb_fill_d
    .word   10, 50, 25, 100
    .word   pb_q7, pb_fill_a, pb_fill_b, pb_fill_c, pb_fill_d
    .word   10, 50, 25, 100
prompt_bank_end:

;------------------------------------------------------------------------------
; Text (after the table so the table stays word-aligned)
;------------------------------------------------------------------------------
pb_q1:      .asciiz "Name a planet in our solar system"
pb_q1_a:    .asciiz "Mars"              ; 25
pb_q1_b:    .asciiz "Earth"             ; 10
pb_q1_c:    .asciiz "Neptune"           ; 100
pb_q1_d:    .asciiz "Saturn"            ; 50

pb_q2:      .asciiz "Name a MIPS register"
pb_q2_a:    .asciiz "$ra"               ; 50
pb_q2_b:    .asciiz "$zero"             ; 10
pb_q2_c:    .asciiz "$k1"               ; 100
pb_q2_d:    .asciiz "$sp"               ; 25

pb_q3:      .asciiz "Placeholder prompt 3"
pb_q4:      .asciiz "Placeholder prompt 4"
pb_q5:      .asciiz "Placeholder prompt 5"
pb_q6:      .asciiz "Placeholder prompt 6"
pb_q7:      .asciiz "Placeholder prompt 7"
pb_fill_a:  .asciiz "Obvious answer"    ; 10
pb_fill_b:  .asciiz "Sharp answer"      ; 50
pb_fill_c:  .asciiz "Solid answer"      ; 25
pb_fill_d:  .asciiz "Deep-cut answer"   ; 100
