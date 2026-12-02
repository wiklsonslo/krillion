PROMPTS_PER_ROUND   equ 7           ; prompts per game
OPTIONS_PER_PROMPT  equ 4           ; answers shown per prompt
CURSOR_MAX          equ 3           ; highest cursor index (options are 0..3)

FRAMES_PER_SECOND   equ 60          ; NTSC video rate
PROMPT_SECONDS      equ 12          ; countdown length per prompt
PROMPT_FRAMES       equ (PROMPT_SECONDS * FRAMES_PER_SECOND)   ; = 720

RESULT_FRAMES       equ 150         ; result screen auto-advances after 2.5 s
RESULT_SKIP_DELAY   equ 30          ; X can skip the result only after 0.5 s

NO_CHOICE           equ -1          ; timer ran out

HBLANKS_PER_FRAME   equ 263

STATE_TITLE         equ 0
STATE_ROUND         equ 1
STATE_PROMPT        equ 2
STATE_RESULT        equ 3
STATE_FINAL         equ 4
STATE_RESTART       equ 5
STATE_COUNT         equ 6

PROMPT_SIZE         equ 36
PB_TEXT             equ 0
PB_OPT_TEXT         equ 4
PB_OPT_POINTS       equ 20

TIER_TIMEOUT        equ 0           ; 0 points (nothing picked)
TIER_OBVIOUS        equ 1           ; 1..24    (normally 10)
TIER_SOLID          equ 2           ; 25..49   (normally 25)
TIER_SHARP          equ 3           ; 50..99   (normally 50)
TIER_DEEP_CUT       equ 4           ; 100+     (normally 100)
TIER_COUNT          equ 5

TIER_MIN_SOLID      equ 25
TIER_MIN_SHARP      equ 50
TIER_MIN_DEEP_CUT   equ 100

SND_START           equ 0           ; game starts from the title
SND_MOVE            equ 1           ; cursor moved
SND_CONFIRM         equ 2           ; answer locked in
SND_TIMEOUT         equ 3           ; countdown hit zero
SND_FINAL           equ 4           ; final score shown
SND_COUNT           equ 5

PAD_BUF_SIZE        equ 0x22        ; size we tell InitPad (34 bytes)
PAD_BUF_ALLOC       equ 36          ; reserved size (word-aligned)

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

IO_BASE_HI          equ 0x1F80
RCNT1_COUNT         equ 0x1110      ; root counter 1: current value (16 bits)
RCNT1_MODE          equ 0x1114      ; root counter 1: mode register
RCNT_MODE_HBLANK    equ 0x0100      ; clock source = HBLANK

BIOS_A0             equ 0xA0
BIOS_B0             equ 0xB0
