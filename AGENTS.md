# AGENTS.md

This file gives working guidance for agents collaborating in this repository.

## Project Summary

- Engine: Godot `4.8.x`
- Project name: `R.P.Bark`
- Genre direction: pixel art side-scrolling RPG from a dog's point of view
- Current scope: a tiny 2D side-scroller prototype that serves as scaffolding for the full game
- Current entry scene: `res://scenes/ui/title_screen.tscn`, which opens `res://scenes/street.tscn`
- Current player scene: `res://scenes/player.tscn`
- Current gameplay: a playable opening (break the chain, chase the car, meet a cat) with dialogue, inventory, save/load and settings

## Repository Layout

- `project.godot`: project configuration, startup scene, display settings
- `scenes/`: `.tscn` scene files, with `ui/`, `world/` and `npc/` subfolders
- `scripts/`: GDScript, in matching subfolders, plus `autoload/` (global services), `data/` (resource types) and `story/` (scripted scenes)
- `data/`: `.tres` content: inventory items and dialogues
- `translations/game.csv`: all player-facing text
- `assets/`: art and sound with Godot import metadata. Sources are in `CREDITS.md`
- `tests/`: automated playthroughs
- `tmp/learning_curve.md`: compact snapshot of the human collaborator's current Godot skill level and learned concepts

Keep this structure simple. Prefer:

- scenes in `scenes/`
- behavior in `scripts/`
- imported art/audio in `assets/`

## Local Environment

Use this Godot binary on this machine:

```bash
~/Desktop/Godot_v4.8-stable_linux.x86_64
```

Useful commands:

```bash
~/Desktop/Godot_v4.8-stable_linux.x86_64 --path /home/edward/Documents/rpbark
~/Desktop/Godot_v4.8-stable_linux.x86_64 --headless --path /home/edward/Documents/rpbark --quit
```

Automated playthroughs, headless, a few seconds:

```bash
tests/run.sh          # all suites
tests/run.sh story    # one suite: story, save or controls
```

When making scene or script changes, run `tests/run.sh` before finishing. It uses its own save files, never the player's.

## Working Style For This Repo

- Favor small, understandable Godot scenes over clever abstraction.
- Keep reusable actor behavior in scene-specific scripts.
- Prefer composition through scenes and nodes rather than giant all-in-one scripts.
- Keep collision shapes simple even when sprite art is visually complex.
- When replacing visuals, do not tightly couple art dimensions to gameplay logic.
- Treat the current prototype as foundation code: choose names and structure that can grow into an RPG without overengineering too early.

## Scene Conventions

- Use `CharacterBody2D` for player or enemy actors that move with collision.
- Use `StaticBody2D` for terrain, platforms, and non-moving level geometry.
- Keep visible art and collision separate:
  - visuals: `Sprite2D`, `AnimatedSprite2D`, `Polygon2D`, etc.
  - gameplay collision: `CollisionShape2D`
- Use `CanvasLayer` for UI that should stay fixed on screen.
- Use `ParallaxBackground` and `ParallaxLayer` for depth layers rather than manual camera math.

## Script Conventions

- Use `_physics_process()` for movement, gravity, and collision logic.
- Read gameplay input through the project's own actions: `move_left`, `move_right`, `jump`, `run`, `interact`, `bark`, `inventory`, `pause`. Keep `ui_*` for menus. Sharing them made Space both jump and press buttons.
- Handle presses in `_unhandled_input()`, so menus and dialogue can consume them first. Poll only what is held, such as movement.
- Bind keys by physical position and give every action a gamepad button.
- Wait with a tween's `tween_interval()`, not `get_tree().create_timer()`. The timer keeps counting while the game is paused.
- Put player-facing text in `translations/game.csv` and use its key. Show button names with `InputPrompts.fill()`.
- Prefer clear state selection over premature animation/state-machine complexity.
- Keep exported values and top-level constants easy to tweak during prototyping.

## Art And Asset Notes

- Transparent PNGs are a normal and preferred format for 2D character art here.
- The current player art is asymmetric left/right, so do not replace left-facing sprites by mirroring right-facing ones unless explicitly intended.
- When adding new character frames, keep feet placement and apparent ground contact consistent across images.
- If sprites look wrong in-game, first adjust sprite position/scale in the scene before changing gameplay collision.

## Editing Guidance

- Be careful editing `.tscn` files manually. Godot usually tolerates it, but small syntax mistakes can break scene loading.
- If a scene has been re-saved by Godot and gains `uid` or `unique_id` values, keep them unless there is a strong reason to remove them.
- Do not delete `.import` files casually; they are part of Godot's asset pipeline.

## Validation Expectations

Before wrapping up substantial changes:

- run `tests/run.sh`
- mention whether it passed
- call out anything that still needs visual tuning in the editor

## Collaboration Preferences

- The human collaborator likes concise explanations plus occasional "Aha!" observations that generalize beyond the immediate task.
- English explanations can be natural and conversational; mild linguistic notes are welcome when genuinely helpful.
- Keep momentum high: prefer making a sensible improvement and explaining it, instead of stopping for minor clarifications.
- Use `tmp/learning_curve.md` as a shared memory for Godot learning progress.
- When changing project-facing docs, keep the tone aligned with an early but serious indie game scaffold rather than a throwaway demo.
- After meaningful Godot sessions, consider updating `tmp/learning_curve.md` with:
  - what was built
  - which concepts were practiced
  - what now feels comfortable
  - what remains fuzzy

## Current Gameplay References

- Main street scene: `scenes/street.tscn`
- Opening story, top to bottom: `scripts/story/opening.gd`
- Player logic: `scripts/player.gd`
- Story progress and inventory: `scripts/autoload/game_state.gd`
- Save file: `scripts/autoload/save_game.gd`
- Procedural parallax band drawing: `scripts/parallax_band.gd`
- Player art: `assets/player/*.png`
- Learning snapshot: `tmp/learning_curve.md`

If extending the prototype, likely next steps are:

- a longer cat dialogue, with choices
- collectibles in the street
- a second location and a way to travel there
- simple enemies
- tile-based terrain

## Documentation Expectations

- `README.md` should describe the project as `R.P.Bark`, not `hello-world`.
- Repository-facing docs should frame the current codebase as the starting scaffold for a larger dog-perspective RPG.
- If setup or run commands include an absolute local path, keep them updated when the project folder is renamed.
