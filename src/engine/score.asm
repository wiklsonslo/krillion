;==============================================================================
; score.asm -- prompt_bank lookups, score tally and result tiers.
;
; prompt_bank layout (36 bytes per entry, see constants.inc and
; docs/PROMPT_BANK_SPEC.md):
;     +0 prompt text ptr | +4..+16 four option text ptrs | +20..+32 four points
;==============================================================================

; prompt_get multiplies by 36 with shifts; fail the build if the size changes.
.if PROMPT_SIZE != 36
    .error "PROMPT_SIZE changed: update the shift-and-add in prompt_get"
.endif

;------------------------------------------------------------------------------
; prompt_get -- address of a prompt_bank entry.
;   In : $a0 = prompt index (0-6)
;   Out: $v0 = &prompt_bank[index] = prompt_bank + index * 36
;   Clobbers: $t0, $t1.   Leaf procedure.
;   index * 36 = index * 32 + index * 4 = (index << 5) + (index << 2)
;------------------------------------------------------------------------------
prompt_get:
    sll     $t0, $a0, 5             ; index * 32
    sll     $t1, $a0, 2             ; index * 4
    addu    $t0, $t0, $t1           ; index * 36
    la      $v0, prompt_bank
    addu    $v0, $v0, $t0
    jr      $ra
    nop

;------------------------------------------------------------------------------
; score_lookup -- point value of one option of a prompt.
;   In : $a0 = pointer to a prompt_bank entry
;        $a1 = option index 0-3, or NO_CHOICE (-1)
;   Out: $v0 = that option's points; 0 for NO_CHOICE or any index outside 0-3
;   Clobbers: $t0.   Leaf procedure.
;   Address = entry + PB_OPT_POINTS + index * 4
;------------------------------------------------------------------------------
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

;------------------------------------------------------------------------------
; score_add -- add points to the running score.
;   In : $a0 = points to add
;   Out: $v0 = new total. Updates g_score.
;   Clobbers: $t0.   Leaf procedure.
;------------------------------------------------------------------------------
score_add:
    la      $t0, g_score
    lw      $v0, 0($t0)
    nop                             ; load delay
    addu    $v0, $v0, $a0
    sw      $v0, 0($t0)
    jr      $ra
    nop

;------------------------------------------------------------------------------
; score_tier -- classify a point value for the result screen.
;   In : $a0 = points earned
;   Out: $v0 = TIER_TIMEOUT (0)   if points == 0
;              TIER_OBVIOUS (1)   if points < 25
;              TIER_SOLID   (2)   if points < 50
;              TIER_SHARP   (3)   if points < 100
;              TIER_DEEP_CUT(4)   otherwise
;   Clobbers: $t0.   Leaf procedure.
;------------------------------------------------------------------------------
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
