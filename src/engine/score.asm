.if PROMPT_SIZE != 36
    .error "PROMPT_SIZE changed: update the shift-and-add in prompt_get"
.endif

prompt_get:
    sll     $t0, $a0, 5             ; index * 32
    sll     $t1, $a0, 2             ; index * 4
    addu    $t0, $t0, $t1           ; index * 36
    la      $v0, prompt_bank
    addu    $v0, $v0, $t0
    jr      $ra
    nop

score_lookup:
    move    $v0, $zero              ; default: 0 points
    bltz    $a1, @@done             ; negative (timeout) -> 0
    nop
    sltiu   $t0, $a1, OPTIONS_PER_PROMPT
    beqz    $t0, @@done             ; >= 4 -> 0
    nop
    sll     $t0, $a1, 2             ; index * 4
    addu    $t0, $a0, $t0
    lw      $v0, PB_OPT_POINTS($t0) ; v0 = points[index]
@@done:
    jr      $ra
    nop

score_add:
    la      $t0, g_score
    lw      $v0, 0($t0)
    nop                             ; load delay
    addu    $v0, $v0, $a0
    sw      $v0, 0($t0)
    jr      $ra
    nop

score_tier:
    li      $v0, TIER_TIMEOUT
    blez    $a0, @@done
    nop
    li      $v0, TIER_OBVIOUS
    slti    $t0, $a0, TIER_MIN_SOLID
    bnez    $t0, @@done
    nop
    li      $v0, TIER_SOLID
    slti    $t0, $a0, TIER_MIN_SHARP
    bnez    $t0, @@done
    nop
    li      $v0, TIER_SHARP
    slti    $t0, $a0, TIER_MIN_DEEP_CUT
    bnez    $t0, @@done
    nop
    li      $v0, TIER_DEEP_CUT
@@done:
    jr      $ra
    nop
