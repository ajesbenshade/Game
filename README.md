# Family CTF

Family CTF is a fast local split-screen 3D capture the flag prototype built in Godot 4 with GDScript. This first pass is focused on feel, readability, and a quick playtest loop for two to four local players.

## What is in this scaffold

- A shared 3D world with 2 to 4 local split-screen cameras using SubViewports.
- A responsive third-person player controller with jump, run, and camera-relative movement.
- A greybox test arena with two color-coded team bases, walls, ramps, and a raised middle lane.
- A simple CTF loop: steal the enemy flag, slow down while carrying, drop the flag when tagged, auto-return dropped flags, and score by bringing the enemy flag home.
- A shared HUD for score, announcements, and respawn countdown text.

## Current controls

- Player 1: `WASD` move, `Space` jump, `Shift` run, mouse look.
- Player 2: arrow keys move, `Enter` jump, `Shift` run, or the first connected gamepad.
- Player 3: second connected gamepad.
- Player 4: third connected gamepad.
- `Escape`: toggle mouse capture on and off.

## Important design note

This Phase 1 build uses a single-process local architecture so the game becomes playable faster. The match flow is kept modular so a future pass can swap in Godot's High-Level Multiplayer API and `MultiplayerSpawner` without rewriting the core flag logic.

## Project layout

- `scenes/main`: main split-screen scene.
- `scenes/maps`: greybox test arena.
- `scenes/characters`: player scene.
- `scenes/cameras`: per-player chase camera rig.
- `scenes/gameplay`: flag scene.
- `scenes/ui`: HUD scene.
- `scripts/core`: match and input coordination.
- `scripts/characters`: player controller.
- `scripts/cameras`: camera follow logic.
- `scripts/gameplay`: flag state logic.
- `scripts/ui`: HUD state updates.

## Placeholder art direction

- Players are simple capsules with bright team accents.
- Arena geometry uses basic boxes for easy greybox editing.
- Bases glow red and blue so kids can read the objective instantly.
- Flags are simple poles with colored cloth blocks.

Replace these with real art only after movement and flag flow feel good.

## Next recommended improvements

1. Add a dedicated tag button instead of contact-only carrier tagging.
2. Add particles, hit flashes, and screen shake for captures and drops.
3. Add controller join flow and player-select UI.
4. Add the stricter CTF rule that your own flag must be home before scoring.
5. Swap in network authority and `MultiplayerSpawner` once the local loop feels right.