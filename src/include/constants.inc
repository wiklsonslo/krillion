;==============================================================================
; constants.inc -- every named number in the project lives here.
;
; Included ONCE, first thing, by main.asm. Contains no code and no data, only
; `equ` definitions (ARMIPS replaces the name with the text after `equ`).
; Change tuning values here, never as magic numbers in the code.
;==============================================================================

;------------------------------------------------------------------------------
; Game tuning
;------------------------------------------------------------------------------
PROMPTS_PER_ROUND   equ 7           ; prompts played before the FINAL screen
OPTIONS_PER_PROMPT  equ 4           ; answers shown per prompt
CURSOR_MAX          equ 3           ; highest cursor index (options are 0..3)

FRAMES_PER_SECOND   equ 60          ; NTSC video rate
PROMPT_SECONDS      equ 12          ; countdown length per prompt
PROMPT_FRAMES       equ (PROMPT_SECONDS * FRAMES_PER_SECOND)   ; = 720

RESULT_FRAMES       equ 150         ; result screen auto-advances after 2.5 s
RESULT_SKIP_DELAY   equ 30          ; X can skip the result only after 0.5 s

NO_CHOICE           equ -1          ; "option index" meaning the timer ran out

;------------------------------------------------------------------------------
; Video timing used by wait_frame (src/engine/timer.asm)
; Root counter 1 is clocked by HBLANK, i.e. it counts scanlines.
; One NTSC frame = 263 scanlines. (PAL would be 314 at 50 Hz.)
;------------------------------------------------------------------------------
HBLANKS_PER_FRAME   equ 263

;------------------------------------------------------------------------------
; State machine (see main.asm). Values index state_update_table and
; state_enter_table, so they MUST stay 0..STATE_COUNT-1 in table order.
;------------------------------------------------------------------------------
STATE_TITLE         equ 0
STATE_ROUND         equ 1
STATE_PROMPT        equ 2
STATE_RESULT        equ 3
STATE_FINAL         equ 4
STATE_RESTART       equ 5
STATE_COUNT         equ 6

;------------------------------------------------------------------------------
; prompt_bank entry layout (owned by Role 2, see docs/PROMPT_BANK_SPEC.md)
;
;   offset  size  field
;   +0      4     pointer to prompt text      (zero-terminated ASCII)
;   +4      4     pointer to option 0 text
;   +8      4     pointer to option 1 text
;   +12     4     pointer to option 2 text
;   +16     4     pointer to option 3 text
;   +20     4     option 0 points
;   +24     4     option 1 points
;   +28     4     option 2 points
;   +32     4     option 3 points
;   ----   ---
;           36    bytes per entry
;
; Field address for option i:  entry + PB_OPT_TEXT   + i*4
;                              entry + PB_OPT_POINTS + i*4
;------------------------------------------------------------------------------
PROMPT_SIZE         equ 36
PB_TEXT             equ 0
PB_OPT_TEXT         equ 4
PB_OPT_POINTS       equ 20

;------------------------------------------------------------------------------
; Score tiers (passed to gfx_draw_result). Thresholds are on the point value.
;------------------------------------------------------------------------------
TIER_TIMEOUT        equ 0           ; 0 points (nothing picked)
TIER_OBVIOUS        equ 1           ; 1..24    (normally 10)
TIER_SOLID          equ 2           ; 25..49   (normally 25)
TIER_SHARP          equ 3           ; 50..99   (normally 50)
TIER_DEEP_CUT       equ 4           ; 100+     (normally 100)
TIER_COUNT          equ 5

TIER_MIN_SOLID      equ 25
TIER_MIN_SHARP      equ 50
TIER_MIN_DEEP_CUT   equ 100

;------------------------------------------------------------------------------
; Sound effect IDs (passed to snd_play, owned by Role 3)
;------------------------------------------------------------------------------
SND_START           equ 0           ; game starts from the title
SND_MOVE            equ 1           ; cursor moved
SND_CONFIRM         equ 2           ; answer locked in
SND_TIMEOUT         equ 3           ; countdown hit zero
SND_FINAL           equ 4           ; final score shown
SND_COUNT           equ 5

;------------------------------------------------------------------------------
; Controller
;
; The BIOS (after InitPad/StartPad) refills a receive buffer every vblank:
;   byte 0     status: 0x00 = a controller answered, 0xFF = nothing there
;   byte 1     controller ID: 0x41 = digital pad, 0x73 = analog, ...
;   bytes 2-3  buttons, 16 bits, ACTIVE-LOW (bit = 0 while held)
;
; input_poll inverts the bits, so in g_pad_held / g_pad_pressed a 1 = held.
;------------------------------------------------------------------------------
PAD_BUF_SIZE        equ 0x22        ; size we tell InitPad (34 bytes)
PAD_BUF_ALLOC       equ 36          ; size we reserve (rounded up to a word)

PAD_SELECT          equ 0x0001
PAD_L3              equ 0x0002
PAD_R3              equ 0x0004
PAD_START           equ 0x0008
PAD_UP              equ 0x0010
PAD_RIGHT           equ 0x0020
PAD_DOWN            equ 0x0040
PAD_LEFT            equ 0x0080
PAD_L2              equ 0x0100
PAD_R2              equ 0x0200
PAD_L1              equ 0x0400
PAD_R1              equ 0x0800
PAD_TRIANGLE        equ 0x1000
PAD_CIRCLE          equ 0x2000
PAD_CROSS           equ 0x4000
PAD_SQUARE          equ 0x8000

PAD_CONFIRM         equ PAD_CROSS                ; locks in an answer
PAD_BEGIN           equ (PAD_START | PAD_CROSS)  ; leaves title / final

;------------------------------------------------------------------------------
; Hardware I/O registers (memory-mapped at 0x1F80xxxx)
; Access pattern:  lui $t0, IO_BASE_HI   then   lw/sw  RCNT1_xxx($t0)
;------------------------------------------------------------------------------
IO_BASE_HI          equ 0x1F80
RCNT1_COUNT         equ 0x1110      ; root counter 1: current value (16 bits)
RCNT1_MODE          equ 0x1114      ; root counter 1: mode register
RCNT_MODE_HBLANK    equ 0x0100      ; mode: no sync, clock source = HBLANK,
                                    ;       free-run 0..0xFFFF, no IRQs

;------------------------------------------------------------------------------
; BIOS function vectors (call with function number in $t1)
;------------------------------------------------------------------------------
BIOS_A0             equ 0xA0
BIOS_B0             equ 0xB0
