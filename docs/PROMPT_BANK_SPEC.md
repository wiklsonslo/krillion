# `prompt_bank` spec (for Role 2)

You own one file: `src/data/prompt_bank.asm`. The engine reads it, never writes it.
Right now it holds placeholder data; replace the whole file.

## Rules

1. **Exactly 7 entries.** The build fails with an error if the table isn't exactly 7 × 36 bytes.
2. Put the label **`prompt_bank:`** on the first entry and **`prompt_bank_end:`** right after the last one.
3. Put **`.align 4`** on the line before `prompt_bank:`.
4. Put the table first and the strings after it, so the table stays word-aligned.
5. Start every label you make with **`pb_`** so it can't clash with engine labels.
6. Text is plain ASCII with a zero at the end (`.asciiz`). Don't use `"` inside a string.
7. **Mix up the option order.** The cursor always starts on option 0, so if the 10-point answer is always first, players will notice. The engine shows the options in the order you list them.
8. Points are normally 10 / 25 / 50 / 100, one of each per prompt, but any value from 0 to 65535 works.
   The result tier comes from the value: 1–24 OBVIOUS, 25–49 SOLID, 50–99 SHARP, 100+ DEEP CUT.
9. Keep text short enough for Role 3's font. Agree on limits with them (a starting point: prompt ≤ 60 characters, option ≤ 20).

## Entry layout: 9 words = 36 bytes

| Offset | Size | Field |
|---|---|---|
| +0  | word | address of the prompt text |
| +4  | word | address of option 0 text |
| +8  | word | address of option 1 text |
| +12 | word | address of option 2 text |
| +16 | word | address of option 3 text |
| +20 | word | option 0 points |
| +24 | word | option 1 points |
| +28 | word | option 2 points |
| +32 | word | option 3 points |

Entry *n* starts at `prompt_bank + n*36`. The engine finds option *i*'s points at `entry + 20 + i*4`.

## Template

```asm
.align 4
prompt_bank:
    ; ---- prompt 1 ----
    .word   pb_q1, pb_q1_a, pb_q1_b, pb_q1_c, pb_q1_d   ; texts
    .word   25, 10, 100, 50                             ; points for a, b, c, d
    ; ---- prompt 2 ----
    .word   pb_q2, pb_q2_a, pb_q2_b, pb_q2_c, pb_q2_d
    .word   50, 10, 100, 25
    ; ... prompts 3-7 exactly the same way ...
prompt_bank_end:

pb_q1:      .asciiz "Name a planet in our solar system"
pb_q1_a:    .asciiz "Mars"
pb_q1_b:    .asciiz "Earth"
pb_q1_c:    .asciiz "Neptune"
pb_q1_d:    .asciiz "Saturn"
; ...
```

## Checking your file

Run `./build.sh` (or `build.bat`). If it says `built build/trivia.exe`, the layout is right.
Load the EXE in PCSX-Redux and open the Logs window: each prompt prints its text and all 4 options with their points, so you can check every entry without graphics.
