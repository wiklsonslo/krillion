;==============================================================================
; sound.asm -- ROLE 3 OWNS THIS FILE.
;
; TODO(Role 3): replace the stubs with real SPU code. Same rules as
; graphics.asm: may clobber $t/$a/$v, must preserve $s/$sp, 16-byte argument
; area if calling the BIOS, return quickly (start the sound, don't wait for it).
;==============================================================================

;------------------------------------------------------------------------------
; snd_init -- one-time SPU setup. Called once at boot.
;   In/Out: nothing.
;   TODO(Role 3): reset SPU, set volumes, upload samples.
;------------------------------------------------------------------------------
snd_init:
    jr      $ra
    nop

;------------------------------------------------------------------------------
; snd_play -- start a sound effect.
;   In : $a0 = SND_* id (constants.inc): START, MOVE, CONFIRM, TIMEOUT, FINAL
;   Out: nothing
;   TODO(Role 3): key-on the voice for this effect.
;   The stub prints "[snd] NAME". Ignores ids >= SND_COUNT.
;------------------------------------------------------------------------------
snd_play:
    addiu   $sp, $sp, -24
    sw      $ra, 20($sp)

    sltiu   $t0, $a0, SND_COUNT
    beqz    $t0, @@done             ; unknown id
    nop
    sll     $t0, $a0, 2
    la      $t1, snd_name_table
    addu    $t1, $t1, $t0
    lw      $a1, 0($t1)             ; a1 = effect name
    la      $a0, str_snd_play
    jal     bios_printf
    nop
@@done:
    lw      $ra, 20($sp)
    addiu   $sp, $sp, 24
    jr      $ra
    nop

;------------------------------------------------------------------------------
; Stub data
;------------------------------------------------------------------------------
.align 4
snd_name_table:                     ; indexed by SND_*
    .word   str_snd_start, str_snd_move, str_snd_confirm
    .word   str_snd_timeout, str_snd_final

str_snd_play:
    .ascii  "[snd] %s"
    .byte   10, 0
str_snd_start:      .asciiz "START"
str_snd_move:       .asciiz "MOVE"
str_snd_confirm:    .asciiz "CONFIRM"
str_snd_timeout:    .asciiz "TIMEOUT"
str_snd_final:      .asciiz "FINAL"
.align 4
