;==============================================================================
; strings.asm -- engine text: TTY debug messages and name tables.
;
; Strings are zero-terminated ASCII. A line break is the byte 10, written as
; `.byte 10, 0` after the text (newline + terminator).
;==============================================================================

;------------------------------------------------------------------------------
; Name tables (arrays of string pointers, indexed by number * 4)
;------------------------------------------------------------------------------
.align 4
state_name_table:                   ; indexed by STATE_*
    .word   str_st_title, str_st_round, str_st_prompt
    .word   str_st_result, str_st_final, str_st_restart

tier_name_table:                    ; indexed by TIER_* (also used by Role 3)
    .word   str_tier_timeout, str_tier_obvious, str_tier_solid
    .word   str_tier_sharp, str_tier_deep_cut

;------------------------------------------------------------------------------
; Text
;------------------------------------------------------------------------------
str_boot:
    .ascii  "[engine] boot"
    .byte   10, 0
str_enter_state:
    .ascii  "[engine] -> %s"
    .byte   10, 0

str_st_title:       .asciiz "TITLE"
str_st_round:       .asciiz "ROUND"
str_st_prompt:      .asciiz "PROMPT"
str_st_result:      .asciiz "RESULT"
str_st_final:       .asciiz "FINAL"
str_st_restart:     .asciiz "RESTART"

str_tier_timeout:   .asciiz "TIME'S UP"
str_tier_obvious:   .asciiz "OBVIOUS"
str_tier_solid:     .asciiz "SOLID"
str_tier_sharp:     .asciiz "SHARP"
str_tier_deep_cut:  .asciiz "DEEP CUT"
