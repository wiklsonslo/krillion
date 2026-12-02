;------------------------------------------------------------------------------
; sound.asm -- ROLE 3 OWNS THIS FILE.
;------------------------------------------------------------------------------

SPU_ADDR_SND1 equ 0x1010        ; skip first 0x1010 bytes (capture buffers)
SPU_ADDR_SND2 equ 0x18000

;------------------------------------------------------------------------------
; snd_init -- one-time SPU setup. Called once at boot.
; In/Out: nothing
;------------------------------------------------------------------------------
snd_init:
    addiu   $sp, $sp, -16
    sw      $ra, 12($sp)

    lui     $t0, 0x1F80
    li      $t1, 0x0004
    sh      $t1, 0x1DAC($t0)

    li      $t1, 0xC000
    sh      $t1, 0x1DAA($t0)    ; SPUCNT: enable + unmute

    li      $t1, 0x3FFF
    sh      $t1, 0x1D80($t0)    ; main volume L/R
    sh      $t1, 0x1D82($t0)

    la      $a0, snd1_data
    li      $a1, (snd1_end - snd1_data)
    li      $a2, (SPU_ADDR_SND1 >> 3)
    jal     spu_upload
    nop

    la      $a0, snd2_data
    li      $a1, (snd2_end - snd2_data)
    li      $a2, (SPU_ADDR_SND2 >> 3)
    jal     spu_upload
    nop

    lw      $ra, 12($sp)
    addiu   $sp, $sp, 16
    jr      $ra
    nop

spu_upload:
    lui     $t0, 0x1F80
    sh      $a2, 0x1DA6($t0)    ; SPU transfer address (in 8-byte units)
    li      $t1, 0xC010
    sh      $t1, 0x1DAA($t0)    ; manual write transfer mode

wait_xfer:
    lhu     $t2, 0x1DAE($t0)
    nop                         ; load delay
    andi    $t2, $t2, 0x0400    ; wait for transfer busy bit to clear
    bnez    $t2, wait_xfer
    nop

    srl     $a1, $a1, 1         ; byte count -> halfwords
upload_loop:
    beqz    $a1, upload_done
    nop
    lhu     $t3, 0($a0)
    nop                         ; load delay
    sh      $t3, 0x1DA8($t0)    ; push to SPU FIFO
    addiu   $a0, $a0, 2
    addiu   $a1, $a1, -1
    b       upload_loop
    nop

upload_done:
    li      $t1, 0xC000
    sh      $t1, 0x1DAA($t0)
    jr      $ra
    nop

;------------------------------------------------------------------------------
; snd_play -- start a sound effect.
; In: $a0 = SND_* id (constants.inc): START, MOVE, CONFIRM, TIMEOUT, FINAL
; Out: nothing
;------------------------------------------------------------------------------
snd_play:
    sltiu   $t0, $a0, SND_COUNT
    beqz    $t0, snd_done
    nop

    lui     $t0, 0x1F80

    li      $t1, SND_MOVE
    beq     $a0, $t1, play_move
    nop

    li      $t1, SND_CONFIRM
    beq     $a0, $t1, play_confirm
    nop

    b       snd_done
    nop

play_move:
    ; Voice 0 (0x1F801C00)
    li      $t2, 0x3FFF
    sh      $t2, 0x1C00($t0)
    sh      $t2, 0x1C02($t0)
    li      $t2, 0x0800         ; 22050 Hz pitch
    sh      $t2, 0x1C04($t0)
    li      $t2, (SPU_ADDR_SND1 >> 3)
    sh      $t2, 0x1C06($t0)
    li      $t2, 0x000F
    sh      $t2, 0x1C08($t0)
    sh      $zero, 0x1C0A($t0)
    li      $t2, 0x0001
    sh      $t2, 0x1D88($t0)    ; key on voice 0
    b       snd_done
    nop

play_confirm:
    ; Voice 1 (0x1F801C10)
    li      $t2, 0x3FFF
    sh      $t2, 0x1C10($t0)
    sh      $t2, 0x1C12($t0)
    li      $t2, 0x0800         ; 22050 Hz pitch
    sh      $t2, 0x1C14($t0)
    li      $t2, (SPU_ADDR_SND2 >> 3)
    sh      $t2, 0x1C16($t0)
    li      $t2, 0x000F
    sh      $t2, 0x1C18($t0)
    sh      $zero, 0x1C1A($t0)
    li      $t2, 0x0002
    sh      $t2, 0x1D88($t0)    ; key on voice 1

snd_done:
    jr      $ra
    nop

.align 4
snd1_data:
    .incbin "src/data/sound1.raw"
snd1_end:

.align 4
snd2_data:
    .incbin "src/data/sound2.raw"
snd2_end:
