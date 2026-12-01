;==============================================================================
; KRILLION PS1 graphics -- ocean artwork by Jonah Thompson and 8x8 BSD font.
; Asset originals live in src/assets/.
; Backgrounds: CPU -> GPU GP0(A0), 320x240 RGB555.
; Interface retains all gfx_* hooks used by the existing engine.
;==============================================================================
;------------------------------------------------------------------------------
; GPU SETUP
;------------------------------------------------------------------------------

; Set up the PS1 display.
gfx_init:
    lui    $t0, 0x1F80
    li     $t1, 0x00000000
    sw     $t1, 0x1814($t0)
    li     $t1, 0x03000001
    sw     $t1, 0x1814($t0)
    li     $t1, 0x04000000
    sw     $t1, 0x1814($t0)
    li     $t1, 0x05000000
    sw     $t1, 0x1814($t0)
    li     $t1, 0x06C60260
    sw     $t1, 0x1814($t0)
    li     $t1, 0x07042018
    sw     $t1, 0x1814($t0)
    li     $t1, 0x08000001
    sw     $t1, 0x1814($t0)
    li     $t1, 0xE1000000
    sw     $t1, 0x1810($t0)
    li     $t1, 0xE3000000
    sw     $t1, 0x1810($t0)
    li     $t1, 0xE403BD3F
    sw     $t1, 0x1810($t0)
    li     $t1, 0xE5000000
    sw     $t1, 0x1810($t0)
    li     $t1, 0xE6000000
    sw     $t1, 0x1810($t0)
    li     $t1, 0x03000000
    sw     $t1, 0x1814($t0)
    li     $t0, -1
    la     $t1, ui_prev_cursor
    sw     $t0, 0($t1)
    la     $t1, ui_prev_seconds
    sw     $t0, 0($t1)
    jr     $ra
    nop

; Nothing needed here because we draw directly to the screen
gfx_end_frame:
    jr     $ra
    nop

;------------------------------------------------------------------------------
; GPU DRAWING
;------------------------------------------------------------------------------

; Draw a rectangle. $a0=x $a1=y $a2=width $a3=height $t7=color.
ui_rect:
    lui    $t0, 0x1F80
    li     $t3, 0x04000000
@@ready:
    lw     $t1, 0x1814($t0)
    nop
    and    $t1, $t1, $t3
    beqz   $t1, @@ready
    nop
    li     $t4, 0x60000000
    or     $t4, $t4, $t7
    sw     $t4, 0x1810($t0)
    sll    $t5, $a1, 16
    or     $t5, $t5, $a0
    sw     $t5, 0x1810($t0)
    sll    $t6, $a3, 16
    or     $t6, $t6, $a2
    sw     $t6, 0x1810($t0)
    jr     $ra
    nop


; Upload a full-screen RGB555 image from RAM into PS1 VRAM.
; a0 = pointer to 320x240 image (two pixels per 32-bit word).
ui_background:
    lui    $t0, 0x1F80
    move   $t2, $a0
    li     $t3, 0x04000000
@@cmd_ready:
    lw     $t1, 0x1814($t0)
    nop
    and    $t1, $t1, $t3
    beqz   $t1, @@cmd_ready
    nop
    li     $t1, 0xA0000000
    sw     $t1, 0x1810($t0)
    sw     $zero, 0x1810($t0)
    li     $t1, 0x00F00140
    sw     $t1, 0x1810($t0)
    li     $t4, 38400
    li     $t3, 0x10000000
@@next_pixel_pair:
@@write_ready:
    lw     $t1, 0x1814($t0)
    nop
    and    $t1, $t1, $t3
    beqz   $t1, @@write_ready
    nop
    lw     $t5, 0($t2)
    nop
    sw     $t5, 0x1810($t0)
    addiu  $t2, $t2, 4
    addiu  $t4, $t4, -1
    bnez   $t4, @@next_pixel_pair
    nop
    jr     $ra
    nop

; Image for all question/result screens.
ui_clear:
    la     $a0, ui_game_pixels
    j      ui_background
    nop

; Draw text. $a0=string $a1=x $a2=y $a3=color.
ui_text_raw:
    addiu  $sp, $sp, -64
    sw     $ra, 60($sp)
    sw     $s0, 56($sp)
    sw     $s1, 52($sp)
    sw     $s2, 48($sp)
    sw     $s3, 44($sp)
    sw     $s4, 40($sp)
    sw     $s5, 36($sp)
    sw     $s6, 32($sp)
    sw     $s7, 28($sp)
    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    move   $s3, $a3
    move   $s7, $a1
@@char:
    lbu    $t0, 0($s0)
    nop
    beqz   $t0, @@end
    nop
    addiu  $s0, $s0, 1
    li     $t1, 10
    beq    $t0, $t1, @@newline
    nop
    li     $t1, 32
    sltu   $t2, $t0, $t1
    bnez   $t2, @@char
    nop
    li     $t1, 127
    sltu   $t2, $t0, $t1
    beqz   $t2, @@char
    nop
    addiu  $t1, $s1, 8
    sltiu  $t2, $t1, 316
    beqz   $t2, @@newline_reprocess
    nop
    addiu  $t0, $t0, -32
    sll    $t1, $t0, 3
    la     $s4, ui_font
    addu   $s4, $s4, $t1
    move   $s5, $zero
@@row:
    lbu    $s6, 0($s4)
    nop
    move   $t8, $zero
@@col:
    li     $t2, 0x80
    srlv   $t2, $t2, $t8
    and    $t2, $t2, $s6
    beqz   $t2, @@next_col
    nop
    move   $a0, $t8
    addu   $a0, $a0, $s1
    move   $a1, $s5
    addu   $a1, $a1, $s2
    li     $a2, 1
    li     $a3, 1
    move   $t7, $s3
    jal    ui_rect
    nop
@@next_col:
    addiu  $t8, $t8, 1
    sltiu  $t2, $t8, 8
    bnez   $t2, @@col
    nop
    addiu  $s4, $s4, 1
    addiu  $s5, $s5, 1
    sltiu  $t2, $s5, 8
    bnez   $t2, @@row
    nop
    addiu  $s1, $s1, 8
    b      @@char
    nop
@@newline_reprocess:
    addiu  $s0, $s0, -1
@@newline:
    move   $s1, $s7
    addiu  $s2, $s2, 11
    b      @@char
    nop
@@end:
    lw     $ra, 60($sp)
    lw     $s0, 56($sp)
    lw     $s1, 52($sp)
    lw     $s2, 48($sp)
    lw     $s3, 44($sp)
    lw     $s4, 40($sp)
    lw     $s5, 36($sp)
    lw     $s6, 32($sp)
    lw     $s7, 28($sp)
    addiu  $sp, $sp, 64
    jr     $ra
    nop

; Draw readable text with a 1-pixel shadow.
; $a0=string, $a1=x, $a2=y, $a3=color
ui_text:
    addiu  $sp, $sp, -40
    sw     $ra, 36($sp)
    sw     $s0, 32($sp)
    sw     $s1, 28($sp)
    sw     $s2, 24($sp)
    sw     $s3, 20($sp)

    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    move   $s3, $a3

    ; shadow
    move   $a0, $s0
    addiu  $a1, $s1, 1
    addiu  $a2, $s2, 1
    li     $a3, 0x00000000
    jal    ui_text_raw
    nop

    ; real text
    move   $a0, $s0
    move   $a1, $s1
    move   $a2, $s2
    move   $a3, $s3
    jal    ui_text_raw
    nop

    lw     $ra, 36($sp)
    lw     $s0, 32($sp)
    lw     $s1, 28($sp)
    lw     $s2, 24($sp)
    lw     $s3, 20($sp)
    addiu  $sp, $sp, 40
    jr     $ra
    nop

; Draw a number. $a0=number $a1=x $a2=y $a3=color.
ui_uint:
    addiu  $sp, $sp, -48
    sw     $ra, 44($sp)
    sw     $s0, 40($sp)
    sw     $s1, 36($sp)
    sw     $s2, 32($sp)
    sw     $s3, 28($sp)
    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    move   $s3, $a3
    la     $t0, ui_digits
    addiu  $t0, $t0, 10
    sb     $zero, 0($t0)
    li     $t2, 10
@@digit:
    divu   $s0, $t2
    mflo   $s0
    mfhi   $t3
    addiu  $t3, $t3, 48
    addiu  $t0, $t0, -1
    sb     $t3, 0($t0)
    bnez   $s0, @@digit
    nop
    move   $a0, $t0
    move   $a1, $s1
    move   $a2, $s2
    move   $a3, $s3
    jal    ui_text
    nop
    lw     $ra, 44($sp)
    lw     $s0, 40($sp)
    lw     $s1, 36($sp)
    lw     $s2, 32($sp)
    lw     $s3, 28($sp)
    addiu  $sp, $sp, 48
    jr     $ra
    nop

; Draw one answer choice. $a0=index $a1=question $a2=highlight.
ui_option:
    addiu  $sp, $sp, -48
    sw     $ra, 44($sp)
    sw     $s0, 40($sp)
    sw     $s1, 36($sp)
    sw     $s2, 32($sp)
    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    sll    $t0, $s0, 2
    addu   $t0, $t0, $s1
    lw     $s1, PB_OPT_TEXT($t0)
    nop
    li     $a0, 136
    li     $t0, 29
    multu  $s0, $t0
    mflo   $t0
    addiu  $a1, $t0, 91
    li     $a2, 182
    li     $a3, 27
    beqz   $s2, @@off
    nop
    li     $t7, 0x009D5D2B
    b      @@rectangle
    nop
@@off:
    li     $t7, 0x00321E11
@@rectangle:
    jal    ui_rect
    nop
    move   $a0, $s1
    li     $a1, 145
    li     $t0, 29
    multu  $s0, $t0
    mflo   $t0
    addiu  $a2, $t0, 100
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    lw     $ra, 44($sp)
    lw     $s0, 40($sp)
    lw     $s1, 36($sp)
    lw     $s2, 32($sp)
    addiu  $sp, $sp, 48
    jr     $ra
    nop

;------------------------------------------------------------------------------
; GAME SCREENS
;------------------------------------------------------------------------------

; Title screen.
gfx_draw_title:
    addiu  $sp, $sp, -24
    sw     $ra, 20($sp)
    la     $a0, ui_title_pixels
    jal    ui_background
    nop
    la     $a0, ui_title
    li     $a1, 149
    li     $a2, 61
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    la     $a0, ui_start
    li     $a1, 148
    li     $a2, 104
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    lw     $ra, 20($sp)
    addiu  $sp, $sp, 24
    jr     $ra
    nop

; Question and four answers. $a0=question $a1=index $a2=score.
gfx_draw_prompt:
    addiu  $sp, $sp, -40
    sw     $ra, 36($sp)
    sw     $s0, 32($sp)
    sw     $s1, 28($sp)
    sw     $s2, 24($sp)
    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    jal    ui_clear
    nop
    la     $a0, ui_round
    li     $a1, 139
    li     $a2, 12
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    addiu  $a0, $s1, 1
    li     $a1, 187
    li     $a2, 12
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
    la     $a0, ui_score
    li     $a1, 237
    li     $a2, 12
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $a0, $s2
    li     $a1, 286
    li     $a2, 12
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
    lw     $a0, PB_TEXT($s0)
    nop
    li     $a1, 140
    li     $a2, 43
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $s1, $zero
@@next:
    move   $a0, $s1
    move   $a1, $s0
    move   $a2, $zero
    jal    ui_option
    nop
    addiu  $s1, $s1, 1
    sltiu  $t0, $s1, 4
    bnez   $t0, @@next
    nop
    li     $t0, -1
    la     $t1, ui_prev_cursor
    sw     $t0, 0($t1)
    la     $t1, ui_prev_seconds
    sw     $t0, 0($t1)
    lw     $ra, 36($sp)
    lw     $s0, 32($sp)
    lw     $s1, 28($sp)
    lw     $s2, 24($sp)
    addiu  $sp, $sp, 40
    jr     $ra
    nop

; Update highlighted answer. $a0=index $a1=question.
gfx_draw_cursor:
    addiu  $sp, $sp, -40
    sw     $ra, 36($sp)
    sw     $s0, 32($sp)
    sw     $s1, 28($sp)
    sw     $s2, 24($sp)
    move   $s0, $a0
    move   $s1, $a1
    la     $t0, ui_prev_cursor
    lw     $s2, 0($t0)
    nop
    bltz   $s2, @@current
    nop
    move   $a0, $s2
    move   $a1, $s1
    move   $a2, $zero
    jal    ui_option
    nop
@@current:
    move   $a0, $s0
    move   $a1, $s1
    li     $a2, 1
    jal    ui_option
    nop
    la     $t0, ui_prev_cursor
    sw     $s0, 0($t0)
    lw     $ra, 36($sp)
    lw     $s0, 32($sp)
    lw     $s1, 28($sp)
    lw     $s2, 24($sp)
    addiu  $sp, $sp, 40
    jr     $ra
    nop

; Update countdown. $a1=seconds left.
gfx_draw_timer:
    addiu  $sp, $sp, -32
    sw     $ra, 28($sp)
    sw     $s0, 24($sp)
    move   $s0, $a1
    la     $t0, ui_prev_seconds
    lw     $t1, 0($t0)
    nop
    beq    $s0, $t1, @@done
    nop
    sw     $s0, 0($t0)
    li     $a0, 136
    li     $a1, 214
    li     $a2, 182
    li     $a3, 24
    li     $t7, 0x00321E11
    jal    ui_rect
    nop
    la     $a0, ui_time
    li     $a1, 148
    li     $a2, 222
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $a0, $s0
    li     $a1, 202
    li     $a2, 222
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
@@done:
    lw     $ra, 28($sp)
    lw     $s0, 24($sp)
    addiu  $sp, $sp, 32
    jr     $ra
    nop

; Show points earned and total score.
gfx_draw_result:
    addiu  $sp, $sp, -40
    sw     $ra, 36($sp)
    sw     $s0, 32($sp)
    sw     $s1, 28($sp)
    sw     $s2, 24($sp)
    move   $s0, $a0
    move   $s1, $a1
    move   $s2, $a2
    jal    ui_clear
    nop
    la     $a0, ui_result
    li     $a1, 149
    li     $a2, 51
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    sll    $t0, $s0, 2
    la     $t1, tier_name_table
    addu   $t1, $t1, $t0
    lw     $a0, 0($t1)
    nop
    li     $a1, 150
    li     $a2, 90
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    la     $a0, ui_points
    li     $a1, 150
    li     $a2, 130
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $a0, $s1
    li     $a1, 224
    li     $a2, 130
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
    la     $a0, ui_total
    li     $a1, 150
    li     $a2, 165
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $a0, $s2
    li     $a1, 214
    li     $a2, 165
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
    lw     $ra, 36($sp)
    lw     $s0, 32($sp)
    lw     $s1, 28($sp)
    lw     $s2, 24($sp)
    addiu  $sp, $sp, 40
    jr     $ra
    nop

; Show the final score.
gfx_draw_final:
    addiu  $sp, $sp, -32
    sw     $ra, 28($sp)
    sw     $s0, 24($sp)
    move   $s0, $a0
    jal    ui_clear
    nop
    la     $a0, ui_final
    li     $a1, 150
    li     $a2, 63
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    move   $a0, $s0
    li     $a1, 150
    li     $a2, 103
    li     $a3, 0x00FFFFFF
    jal    ui_uint
    nop
    la     $a0, ui_replay
    li     $a1, 146
    li     $a2, 160
    li     $a3, 0x00FFFFFF
    jal    ui_text
    nop
    lw     $ra, 28($sp)
    lw     $s0, 24($sp)
    addiu  $sp, $sp, 32
    jr     $ra
    nop
.align 4
ui_prev_cursor: .word -1
ui_prev_seconds: .word -1
ui_digits: .byte 0,0,0,0,0,0,0,0,0,0,0
ui_title: .asciiz "RARE ANSWERS"
ui_start: .asciiz "PRESS START OR X"
ui_round: .asciiz "ROUND"
ui_of7: .asciiz "OF 7"
ui_score: .asciiz "SCORE"
ui_time: .asciiz "TIME"
ui_result: .asciiz "YOUR RESULT"
ui_points: .asciiz "POINTS"
ui_total: .asciiz "TOTAL"
ui_final: .asciiz "FINAL SCORE"
ui_replay: .asciiz "PRESS X TO REPLAY"
.align 4

; Jonah font, from src/assets/BSD_font_sheet/font/characters. 8 bytes per glyph.
ui_font:
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 32
    .byte 0x38,0x38,0x38,0x38,0x38,0x38,0x38,0x00  ; 33
    .byte 0x00,0x36,0x36,0x36,0x00,0x00,0x00,0x00  ; 34
    .byte 0x00,0x3C,0x7E,0x7E,0x7E,0x7E,0x3C,0x00  ; 35
    .byte 0x18,0x1C,0x38,0x3C,0x1C,0x3C,0x18,0x00  ; 36
    .byte 0x00,0x66,0x6E,0x7C,0x3E,0x76,0x66,0x00  ; 37
    .byte 0x00,0x30,0x78,0x78,0x78,0x6C,0x7E,0x7E  ; 38
    .byte 0x00,0x18,0x18,0x18,0x00,0x00,0x00,0x00  ; 39
    .byte 0x00,0x1C,0x3C,0x78,0x78,0x78,0x3C,0x1C  ; 40
    .byte 0x00,0x38,0x1C,0x1E,0x1E,0x1E,0x3C,0x38  ; 41
    .byte 0x00,0x00,0x7E,0x7E,0x7E,0x7E,0x7E,0x7E  ; 42
    .byte 0x00,0x00,0x18,0x18,0x7E,0x7E,0x18,0x18  ; 43
    .byte 0x00,0x00,0x00,0x00,0x1C,0x1C,0x3C,0x38  ; 44
    .byte 0x00,0x00,0x00,0x00,0x3E,0x3E,0x00,0x00  ; 45
    .byte 0x00,0x00,0x00,0x00,0x00,0x70,0x70,0x70  ; 46
    .byte 0x00,0x03,0x07,0x0E,0x1C,0x38,0x70,0x60  ; 47
    .byte 0x3C,0x7E,0x7E,0x7E,0x7E,0x7E,0x7E,0x3C  ; 48
    .byte 0x3C,0x3C,0x1C,0x1C,0x1C,0x1C,0x7F,0x7F  ; 49
    .byte 0x7E,0x7E,0x7E,0x3E,0x7C,0x7E,0x7E,0x7E  ; 50
    .byte 0x7C,0x7E,0x0E,0x3E,0x3E,0x0E,0x7E,0x7C  ; 51
    .byte 0x3E,0x3E,0x3E,0x3E,0x3E,0x0E,0x0E,0x0E  ; 52
    .byte 0x7E,0x7E,0x70,0x7C,0x3E,0x0E,0x7E,0x7C  ; 53
    .byte 0x7E,0x7E,0x76,0x70,0x7E,0x7E,0x7E,0x7E  ; 54
    .byte 0x7E,0x7E,0x0E,0x1C,0x1C,0x1C,0x1C,0x1C  ; 55
    .byte 0x7E,0x7E,0x7E,0x7E,0x7E,0x76,0x7E,0x7E  ; 56
    .byte 0x7E,0x7E,0x76,0x7E,0x7E,0x6E,0x7E,0x7E  ; 57
    .byte 0x00,0x38,0x38,0x38,0x38,0x38,0x38,0x00  ; 58
    .byte 0x00,0x38,0x38,0x38,0x38,0x3C,0x3C,0x00  ; 59
    .byte 0x00,0x00,0x1C,0x38,0x70,0x78,0x3C,0x1C  ; 60
    .byte 0x00,0x00,0x3E,0x3E,0x00,0x3E,0x3E,0x00  ; 61
    .byte 0x00,0x00,0x38,0x1C,0x0E,0x1E,0x3C,0x38  ; 62
    .byte 0x00,0x3C,0x3C,0x1C,0x1C,0x18,0x18,0x18  ; 63
    .byte 0x3E,0x7F,0x7F,0x7F,0x7F,0x7F,0x7F,0x3E  ; 64
    .byte 0x7E,0x7E,0x76,0x7E,0x7E,0x76,0x76,0x76  ; 65
    .byte 0x7C,0x7C,0x74,0x7C,0x7C,0x74,0x7C,0x7C  ; 66
    .byte 0x3E,0x7F,0x73,0x70,0x70,0x73,0x7E,0x3E  ; 67
    .byte 0x7E,0x7F,0x73,0x73,0x73,0x73,0x7F,0x7E  ; 68
    .byte 0x3F,0x3F,0x38,0x3E,0x3E,0x38,0x3F,0x3F  ; 69
    .byte 0x3F,0x3F,0x3E,0x3E,0x38,0x38,0x38,0x38  ; 70
    .byte 0x3E,0x7F,0x73,0x77,0x77,0x7F,0x3F,0x3E  ; 71
    .byte 0x76,0x76,0x76,0x7E,0x7E,0x76,0x76,0x76  ; 72
    .byte 0x7F,0x1C,0x1C,0x1C,0x1C,0x1C,0x7F,0x7F  ; 73
    .byte 0x1F,0x0F,0x0E,0x0E,0x7E,0x7E,0x7E,0x3C  ; 74
    .byte 0x77,0x77,0x7F,0x7E,0x7E,0x7F,0x77,0x77  ; 75
    .byte 0x38,0x38,0x38,0x38,0x38,0x3F,0x3F,0x3F  ; 76
    .byte 0x73,0x73,0x7F,0x7F,0x7F,0x7F,0x7F,0x73  ; 77
    .byte 0x77,0x77,0x7F,0x7F,0x7F,0x7F,0x77,0x77  ; 78
    .byte 0x3E,0x7F,0x73,0x73,0x73,0x73,0x7F,0x3E  ; 79
    .byte 0x7E,0x7F,0x73,0x7F,0x7E,0x70,0x70,0x70  ; 80
    .byte 0x3E,0x7E,0x76,0x76,0x7E,0x7F,0x7F,0x3F  ; 81
    .byte 0x7C,0x7E,0x76,0x7F,0x7F,0x77,0x77,0x77  ; 82
    .byte 0x3E,0x7E,0x70,0x3C,0x0E,0x0E,0x7E,0x7C  ; 83
    .byte 0x7F,0x7F,0x7F,0x1C,0x1C,0x1C,0x1C,0x1C  ; 84
    .byte 0x77,0x77,0x77,0x77,0x77,0x77,0x7F,0x7F  ; 85
    .byte 0x77,0x77,0x77,0x77,0x77,0x7F,0x7F,0x1C  ; 86
    .byte 0x73,0x73,0x73,0x73,0x7F,0x7F,0x7F,0x3E  ; 87
    .byte 0x7F,0x7F,0x7F,0x3C,0x3E,0x7F,0x7F,0x7D  ; 88
    .byte 0x73,0x73,0x7F,0x7E,0x3C,0x1C,0x1C,0x1C  ; 89
    .byte 0x7F,0x7F,0x70,0x78,0x3C,0x1F,0x7F,0x7F  ; 90
    .byte 0x3C,0x3C,0x38,0x38,0x38,0x3C,0x3C,0x3C  ; 91
    .byte 0x00,0x60,0x70,0x38,0x1C,0x0E,0x07,0x03  ; 92
    .byte 0x3C,0x3C,0x1C,0x1C,0x1C,0x3C,0x3C,0x3C  ; 93
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 94
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x7E,0x7E  ; 95
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 96
    .byte 0x7E,0x7E,0x76,0x7E,0x7E,0x76,0x76,0x76  ; 97
    .byte 0x7C,0x7C,0x74,0x7C,0x7C,0x74,0x7C,0x7C  ; 98
    .byte 0x3E,0x7F,0x73,0x70,0x70,0x73,0x7E,0x3E  ; 99
    .byte 0x7E,0x7F,0x73,0x73,0x73,0x73,0x7F,0x7E  ; 100
    .byte 0x3F,0x3F,0x38,0x3E,0x3E,0x38,0x3F,0x3F  ; 101
    .byte 0x3F,0x3F,0x3E,0x3E,0x38,0x38,0x38,0x38  ; 102
    .byte 0x3E,0x7F,0x73,0x77,0x77,0x7F,0x3F,0x3E  ; 103
    .byte 0x76,0x76,0x76,0x7E,0x7E,0x76,0x76,0x76  ; 104
    .byte 0x7F,0x1C,0x1C,0x1C,0x1C,0x1C,0x7F,0x7F  ; 105
    .byte 0x1F,0x0F,0x0E,0x0E,0x7E,0x7E,0x7E,0x3C  ; 106
    .byte 0x77,0x77,0x7F,0x7E,0x7E,0x7F,0x77,0x77  ; 107
    .byte 0x38,0x38,0x38,0x38,0x38,0x3F,0x3F,0x3F  ; 108
    .byte 0x73,0x73,0x7F,0x7F,0x7F,0x7F,0x7F,0x73  ; 109
    .byte 0x77,0x77,0x7F,0x7F,0x7F,0x7F,0x77,0x77  ; 110
    .byte 0x3E,0x7F,0x73,0x73,0x73,0x73,0x7F,0x3E  ; 111
    .byte 0x7E,0x7F,0x73,0x7F,0x7E,0x70,0x70,0x70  ; 112
    .byte 0x3E,0x7E,0x76,0x76,0x7E,0x7F,0x7F,0x3F  ; 113
    .byte 0x7C,0x7E,0x76,0x7F,0x7F,0x77,0x77,0x77  ; 114
    .byte 0x3E,0x7E,0x70,0x3C,0x0E,0x0E,0x7E,0x7C  ; 115
    .byte 0x7F,0x7F,0x7F,0x1C,0x1C,0x1C,0x1C,0x1C  ; 116
    .byte 0x77,0x77,0x77,0x77,0x77,0x77,0x7F,0x7F  ; 117
    .byte 0x77,0x77,0x77,0x77,0x77,0x7F,0x7F,0x1C  ; 118
    .byte 0x73,0x73,0x73,0x73,0x7F,0x7F,0x7F,0x3E  ; 119
    .byte 0x7F,0x7F,0x7F,0x3C,0x3E,0x7F,0x7F,0x7D  ; 120
    .byte 0x73,0x73,0x7F,0x7E,0x3C,0x1C,0x1C,0x1C  ; 121
    .byte 0x7F,0x7F,0x70,0x78,0x3C,0x1F,0x7F,0x7F  ; 122
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 123
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 124
    .byte 0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00  ; 125
    .byte 0x7F,0x7F,0x7C,0x00,0x00,0x00,0x00,0x00  ; 126

.align 4

; RGB555 background images made from Jonah's original Aseprite PNG exports.
ui_title_pixels:
    .incbin "src/assets/krillion_title_320x240.bin"
.align 4
ui_game_pixels:
    .incbin "src/assets/krillion_game_320x240.bin"
.align 4
