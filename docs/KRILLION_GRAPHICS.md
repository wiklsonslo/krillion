# Krillion PS1 graphics integration

This graphics implementation combines Jonah Thompson's Aseprite ocean artwork
with the project's working MIPS game engine. The source Aseprite (`.ase`) and PNG
files remain untouched in `src/assets/`.

## Files

- `src/hooks/graphics.asm`: GPU drawing and game-display callbacks.
- `src/assets/krillion_title_320x240.bin`: generated 16-bit RGB555 image.
- `src/assets/krillion_game_320x240.bin`: generated 16-bit RGB555 image.
- `src/assets/krillion_*_preview.png`: previews of the backgrounds.
- `src/assets/BSD_font_sheet/LICENSE`: upstream license for the bundled font.

## What happens

Each screen uploads one 320x240 image to PS1 VRAM using GPU GP0(A0). The game
draws questions and selections on the right, leaving the original art on the left.
The font is compiled from the per-character PNGs as an 8x8 bitmask in assembly.

The two `.bin` files are necessary for `./build.sh`. The editable `.ase` files
are source assets, not PS1-executable code.

## Testing

Use `./build.sh` then File > Load Binary > build/trivia.exe in PCSX-Redux.
Test the title, all seven questions, cursor movement, timeout, result, final
score, and restart. The graphics implementation was successfully built using ARMIPS and displayed in PCSX-Redux.

## Credits

- Ocean scenes, creatures, original Aseprite assets: Jonah Thompson.
- Gameplay implementation and question bank: project team.
- Font: see `src/assets/BSD_font_sheet/LICENSE`.
