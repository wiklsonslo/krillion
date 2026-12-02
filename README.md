# PS1 Trivia: MIPS assembly course project

A trivia game for the PlayStation, written in MIPS R3000A assembly, assembled with [ARMIPS](https://github.com/Kingcom/armips), and run in PCSX-Redux.
Each round has 7 prompts. Each prompt shows 4 options worth 10, 25, 50 or 100 points. Move the highlight with the D-pad and lock in an answer with **X** before the 12-second timer runs out.

## Build and run

ARMIPS must be installed and available on your PATH, or you can set ARMIPS=/path/to/armips.

To build the game on macOS or Linux:

```bash
./build.sh
```

On Windows, use build.bat.

To launch the game in PCSX-Redux:

Open PCSX-Redux.

Select File → Load Binary.

Navigate to build/trivia.exe and open it.

Select Emulation → Start to run the game.

Press Start or X on the title screen to begin.

The game displays a graphical interface using custom pixel artwork, an 8×8 bitmap font, and PlayStation GPU rendering commands.

The interface includes a title screen, seven trivia questions, answer selection, a countdown timer, scoring results, and a final score screen. The Logs window is also available for debugging.

## Who owns what

| Area | Files | Owner |
|---|---|---|
| Engine: state machine, timer, controller and cursor, scoring, build | `main.asm`, `src/engine/*`, `src/include/*`, `build.*` | Role 1 |
| Prompt data | `src/data/prompt_bank.asm` ([spec](docs/PROMPT_BANK_SPEC.md)) | Role 2 |
| Graphics and sound | `src/hooks/*` ([spec](docs/HOOKS_SPEC.md)) | Role 3 |

## How the engine works

- **Frame loop** (`main.asm`): `wait_frame` → `input_poll` → the current state's *update* routine → if the state changed, the new state's *enter* routine → `gfx_end_frame`.
- **States**: TITLE → ROUND → PROMPT → RESULT → ROUND → … → FINAL → RESTART → TITLE. ROUND is the loop counter for the 7 prompts. Each state has an enter and an update routine, reached through jump tables.
- **Frame clock** (`timer.asm`): hardware root counter 1 counts scanlines. 263 scanlines make one NTSC frame, so the engine gets 60 ticks per second without its own interrupt handler.
- **Countdown**: 720 frames (12 s) per prompt, decremented once per frame.
- **Controller** (`input.asm`): the BIOS pad driver (`InitPad`/`StartPad`) refills a buffer every vblank. The engine works out *held* buttons and *newly pressed* buttons. The cursor moves on new presses only and stops at options 0 and 3 (no wrap).
- **Scoring** (`score.asm`): an option's points are read from `prompt_bank + index*36 + 20 + option*4` and added to `g_score`. A timeout scores 0.

The register convention, stack-frame layout and R3000A delay-slot rules are documented at the top of `main.asm`. Every procedure has a header comment listing what it takes, what it returns and what it clobbers.

## Graphics Implementation
Krillion uses custom pixel-art assets created in Aseprite. The original .ase and .png files are preserved in src/assets/.

The title and gameplay backgrounds were converted into 320×240 RGB555 binary images for PlayStation compatibility. The graphics module (src/hooks/graphics.asm) uploads these images to VRAM using GPU commands and draws the game's text, answer selections, timer, and score.

The text renderer uses an 8×8 bitmap font, while the interface includes highlighted answer choices to indicate the player's current selection.

Additional graphics implementation details are available in docs/KRILLION_GRAPHICS.md.

## Gameplay and Testing

Krillion consists of seven trivia questions, each with four possible answers. Players use the D-pad to navigate between choices and press X to select an answer before the 12-second timer expires.

Each answer is worth 10, 25, 50, or 100 points, with rarer answers receiving higher scores. If the timer expires, the player receives zero points for that question.

After each question, the game displays the points earned and the player's updated total score. After all seven questions, the final score is displayed and the player can restart.

The game was built using ARMIPS and tested in PCSX-Redux. Testing includes controller navigation, answer selection, scoring, timer functionality, question progression, and restarting the game.
