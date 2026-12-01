# PS1 Trivia: MIPS assembly course project

A trivia game for the PlayStation, written in MIPS R3000A assembly, assembled with [ARMIPS](https://github.com/Kingcom/armips), and run in PCSX-Redux.
Each round has 7 prompts. Each prompt shows 4 options worth 10, 25, 50 or 100 points. Move the highlight with the D-pad and lock in an answer with **X** before the 12-second timer runs out.

## Build and run

```bash
./build.sh          # -> build/trivia.exe   (Windows: build.bat)
./build.sh run      # build, then launch PCSX-Redux on it
```

`armips` must be on your PATH, or set `ARMIPS=/path/to/armips`.
In PCSX-Redux you can also use **File → Load binary** and pick `build/trivia.exe`.
The game runs in PCSX-Redux and displays a graphical interface using custom pixel artwork, an 8×8 bitmap font, and PlayStation GPU rendering commands.

To launch the game:

Run ./build.sh in the project terminal to compile the game.

Open PCSX-Redux.

Select File → Load Binary and open build/trivia.exe.

Click Emulation → Start in the top menu bar to begin running the game.

The Krillion title screen should appear. Press Start or X to begin playing.

The interface includes a title screen, seven trivia questions, answer selection, a countdown timer, scoring results, and a final score screen. The Logs window can also be used to monitor engine activity and debug messages.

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

## Expected log (first prompt)

```
[engine] boot
[engine] -> TITLE
[gfx] ======== TRIVIA ========
[gfx] Press START or X to begin
[snd] START
[engine] -> ROUND
[engine] -> PROMPT

[gfx] ---- PROMPT 1 of 7 ----  (score 0)
[gfx] Name a planet in our solar system
[gfx]   1) Mars   [25 pts]
...
[gfx] cursor -> 1) Mars
[gfx] timer: 12 s
```
