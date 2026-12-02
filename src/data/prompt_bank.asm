;==============================================================================
; prompt_bank.asm -- ROLE 2 OWNS THIS FILE.
;
; Seven trivia prompts with four answer choices each.
; All answer choices have assigned point values.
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

    ; ---- Prompt 1: Ocean Animals ----
    .word pb_q1, pb_q1_a, pb_q1_b, pb_q1_c, pb_q1_d
    .word 25, 100, 10, 50

    ; ---- Prompt 2: Kitchen Items ----
    .word pb_q2, pb_q2_a, pb_q2_b, pb_q2_c, pb_q2_d
    .word 50, 10, 100, 25

    ; ---- Prompt 3: European Countries ----
    .word pb_q3, pb_q3_a, pb_q3_b, pb_q3_c, pb_q3_d
    .word 25, 50, 10, 100

    ; ---- Prompt 4: Garage Items ----
    .word pb_q4, pb_q4_a, pb_q4_b, pb_q4_c, pb_q4_d
    .word 50, 10, 100, 25

    ; ---- Prompt 5: Zoo Animals ----
    .word pb_q5, pb_q5_a, pb_q5_b, pb_q5_c, pb_q5_d
    .word 100, 10, 25, 50

    ; ---- Prompt 6: Beach Items ----
    .word pb_q6, pb_q6_a, pb_q6_b, pb_q6_c, pb_q6_d
    .word 25, 100, 10, 50

    ; ---- Prompt 7: Classroom Items ----
    .word pb_q7, pb_q7_a, pb_q7_b, pb_q7_c, pb_q7_d
    .word 50, 10, 100, 25

prompt_bank_end:

;------------------------------------------------------------------------------
; Text (after the table so the table stays word-aligned)
;------------------------------------------------------------------------------
; ---- Question 1 ----
pb_q1:
    .ascii  "Name an animal that"
    .byte   10
    .asciiz "lives in the ocean"
pb_q1_a:    .asciiz "Dolphin"           ; 25
pb_q1_b:    .asciiz "Nudibranch"        ; 100
pb_q1_c:    .asciiz "Fish"              ; 10
pb_q1_d:    .asciiz "Anglerfish"        ; 50

; ---- Question 2 ----
pb_q2:
    .ascii  "Name something found"
    .byte   10
    .asciiz "in a kitchen"
pb_q2_a:    .asciiz "Ricer"             ; 50
pb_q2_b:    .asciiz "Spoon"             ; 10
pb_q2_c:    .asciiz "Garlic Press"      ; 100
pb_q2_d:    .asciiz "Blender"           ; 25

; ---- Question 3 ----
pb_q3:
    .ascii  "Name a country"
    .byte   10
    .asciiz "in Europe"
pb_q3_a:    .asciiz "Portugal"          ; 25
pb_q3_b:    .asciiz "Moldova"           ; 50
pb_q3_c:    .asciiz "France"            ; 10
pb_q3_d:    .asciiz "Liechtenstein"     ; 100

; ---- Question 4 ----
pb_q4:
    .ascii  "Name something found"
    .byte   10
    .asciiz "in a garage"
pb_q4_a:    .asciiz "Extension Cord"    ; 50
pb_q4_b:    .asciiz "Toolbox"           ; 10
pb_q4_c:    .asciiz "Air Compressor"    ; 100
pb_q4_d:    .asciiz "Ladder"            ; 25

; ---- Question 5 ----
pb_q5:
    .ascii  "Name an animal you"
    .byte   10
    .asciiz "might see at a zoo"
pb_q5_a:    .asciiz "Red Panda"         ; 100
pb_q5_b:    .asciiz "Lion"              ; 10
pb_q5_c:    .asciiz "Penguin"           ; 25
pb_q5_d:    .asciiz "Flamingo"          ; 50

; ---- Question 6 ----
pb_q6:
    .ascii  "Name something people"
    .byte   10
    .asciiz "bring to the beach"
pb_q6_a:    .asciiz "Cooler"            ; 25
pb_q6_b:    .asciiz "Playing cards"     ; 100
pb_q6_c:    .asciiz "Towel"             ; 10
pb_q6_d:    .asciiz "Speaker"           ; 50

; ---- Question 7 ----
pb_q7:
    .ascii  "Name something found"
    .byte   10
    .asciiz "in a classroom"
pb_q7_a:    .asciiz "Projector"         ; 50
pb_q7_b:    .asciiz "Teacher"           ; 10
pb_q7_c:    .asciiz "Pencil Sharpener"  ; 100
pb_q7_d:    .asciiz "Whiteboard"        ; 25
