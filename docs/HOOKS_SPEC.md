# Graphics and sound hooks (for Role 3)

You own `src/hooks/graphics.asm` and `src/hooks/sound.asm`. The engine calls the procedures below at fixed points.
Right now each one is a stub that prints to the BIOS TTY (the PCSX-Redux Logs window). Replace the bodies, but keep the **label names and arguments**.

## Rules for every hook

- You may clobber `$t0-$t9`, `$a0-$a3`, `$v0`, `$v1`.
- You must preserve `$s0-$s7` and `$sp`. Save any `$s` register you use on the stack.
- If your hook calls the BIOS, keep 16 free bytes at `0($sp)`. BIOS `printf` writes its arguments there.
- Return quickly. Never wait for a button or for vsync: the engine runs the frame loop (`wait_frame`, 60 Hz).
- Don't touch interrupts or root counter 1. The engine uses counter 1 as its frame clock, and the BIOS pad driver owns the vblank interrupt.

## When each hook is called

| Hook | Arguments | Called |
|---|---|---|
| `gfx_init` | none | once at boot |
| `snd_init` | none | once at boot |
| `gfx_draw_title` | none | on entering TITLE |
| `gfx_draw_prompt` | `$a0` = entry pointer, `$a1` = prompt index 0–6, `$a2` = score | on entering PROMPT |
| `gfx_draw_cursor` | `$a0` = highlighted option 0–3, `$a1` = entry pointer | on entering PROMPT, then each time the cursor moves |
| `gfx_draw_timer` | `$a0` = frames left (719…1), `$a1` = seconds left, rounded up (12…1) | **every frame** during PROMPT |
| `gfx_draw_result` | `$a0` = tier 0–4, `$a1` = points earned, `$a2` = new total, `$a3` = option 0–3 or −1 on timeout | on entering RESULT |
| `gfx_draw_final` | `$a0` = total score | on entering FINAL |
| `gfx_end_frame` | none | at the end of **every** frame (use it to flip buffers) |
| `snd_play` | `$a0` = sound id | on events (below) |

Entry pointer layout: see `docs/PROMPT_BANK_SPEC.md`. The prompt text pointer is at `+0`. Option *i*'s text pointer is at `+4 + i*4`.

Tier names are in the engine's `tier_name_table`: `lw` the word at `tier_name_table + tier*4`.

## Sound ids (`constants.inc`)

| Id | Name | When |
|---|---|---|
| 0 | `SND_START` | START/X pressed on the title screen |
| 1 | `SND_MOVE` | cursor moved |
| 2 | `SND_CONFIRM` | answer locked in |
| 3 | `SND_TIMEOUT` | countdown reached 0 |
| 4 | `SND_FINAL` | final score shown |

## Order within one frame

```
wait_frame -> input_poll -> <state update: may call draw_cursor / draw_timer / snd_play>
           -> (if the state changed) <new state's enter: draw_title / draw_prompt+draw_cursor / draw_result / draw_final>
           -> gfx_end_frame
```
