# Krillion

A trivia game for the PlayStation, made for our MIPS assembly course. It's written in MIPS R3000A assembly, assembled with [ARMIPS](https://github.com/Kingcom/armips), and run in PCSX-Redux.
Each round has 7 prompts. Each prompt shows 4 options worth 10, 25, 50 or 100 points. Move the highlight with the D-pad and lock in an answer with **X** before the 12-second timer runs out.
## Gameplay & Audio Demo

![Krillion Gameplay Demo](docs/Krillion%20gif.gif)

[Watch full gameplay video with PS1 SPU sound effects (MP4)](docs/Krillion_Full_Game.mp4)
## Build and run

ARMIPS must be installed and on your PATH, or set `ARMIPS=/path/to/armips`.

```bash
./build.sh          # build -> build/trivia.exe   (Windows: build.bat)
./build.sh run      # build, then launch PCSX-Redux with the game running
```

To launch it manually:

1. Open PCSX-Redux.
2. Select **File → Load Binary** and open `build/trivia.exe`.
3. Select **Emulation → Start** (F5).
4. Press **Start** or **X** on the title screen to begin.

The **Debug → Show Logs** window shows the engine's debug output.

### Controls

| PS1 button | Default keyboard key | Action |
|---|---|---|
| D-pad Up / Down | ↑ / ↓ | Move the highlight |
| X | X | Lock in an answer, or skip the result screen |
| Start | Return | Start the game, or play again |

## Team roles

| Role | Area | Files |
|---|---|---|
| Role 1 | Game engine: state machine, timer, controller and cursor, scoring, build | `main.asm`, `src/engine/*`, `src/include/*`, `build.*` |
| Role 2 | Prompt content, and integrating the graphics into the game | `src/data/prompt_bank.asm` ([spec](docs/PROMPT_BANK_SPEC.md)), `src/hooks/graphics.asm` |
| Role 3 | Graphical assets: screen artwork and font | `src/assets/*` |
| Role 4 | Sound, and the project demo | `src/hooks/sound.asm`, `src/data/sound*.raw` |

The engine calls graphics and sound through fixed hook procedures, described in [docs/HOOKS_SPEC.md](docs/HOOKS_SPEC.md).

## How the engine works

- **Frame loop** (`main.asm`): `wait_frame` → `input_poll` → the current state's *update* routine → if the state changed, the new state's *enter* routine → `gfx_end_frame`.
- **States**: TITLE → ROUND → PROMPT → RESULT → ROUND → … → FINAL → RESTART → TITLE. ROUND is the loop counter for the 7 prompts. Each state has an enter and an update routine, reached through jump tables.
- **Frame clock** (`timer.asm`): hardware root counter 1 counts scanlines. 263 scanlines make one NTSC frame, so the engine gets 60 ticks per second without its own interrupt handler.
- **Countdown**: 720 frames (12 s) per prompt, decremented once per frame.
- **Controller** (`input.asm`): the BIOS pad driver (`InitPad`/`StartPad`) refills a buffer every vblank. The engine works out *held* buttons and *newly pressed* buttons. The cursor moves on new presses only and stops at options 0 and 3 (no wrap).
- **Scoring** (`score.asm`): an option's points are read from `prompt_bank + index*36 + 20 + option*4` and added to `g_score`. A timeout scores 0.

**Conventions:**

- Arguments go in `$a0-$a3`, and results come back in `$v0`/`$v1`.
- `$s` registers are saved on the stack by any procedure that uses them.
- Every branch and jump has a `nop` in its delay slot.
- A `nop` follows any load whose result the next instruction uses.

## Graphics implementation

Krillion uses custom pixel-art assets created in Aseprite. The original .ase and .png files are preserved in `src/assets/`.

The title and gameplay backgrounds were converted into 320×240 RGB555 binary images for PlayStation compatibility. The graphics module (`src/hooks/graphics.asm`) uploads these images to VRAM using GPU commands and draws the game's text, answer selections, timer, and score.

The text renderer uses an 8×8 bitmap font, and highlighted answer choices show the player's current selection.

More details are in [docs/KRILLION_GRAPHICS.md](docs/KRILLION_GRAPHICS.md).

## Sound implementation

The sound module (`src/hooks/sound.asm`) programs the PlayStation's SPU directly:

- At boot, `snd_init` enables the SPU, sets the main volume, and uploads two sound samples (`src/data/sound1.raw` and `sound2.raw`) into SPU RAM.
- `snd_play` starts a sample on its own SPU voice:
  - Moving the cursor plays sound 1 on voice 0.
  - Confirming an answer plays sound 2 on voice 1.

## Gameplay and testing

Krillion consists of seven trivia questions, each with four possible answers. Players use the D-pad to navigate between choices and press X to select an answer before the 12-second timer expires.

Each answer is worth 10, 25, 50, or 100 points, with rarer answers receiving higher scores. If the timer expires, the player receives zero points for that question.

After each question, the game displays the points earned and the player's updated total score. After all seven questions, the final score is displayed and the player can restart.

The game was built with ARMIPS and tested in PCSX-Redux. Testing covered controller navigation, answer selection, scoring, the 12-second timer (measured at 12.0 s), question progression, and restarting the game.
