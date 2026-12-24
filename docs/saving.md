# Saving

- `GameState` (`scripts/autoload/game_state.gd`) holds the story stage, flags and inventory while the game runs.
- `SaveGame` (`scripts/autoload/save_game.gd`) writes that to disk and reads it back.
- `Settings` (`scripts/autoload/settings.gd`) keeps preferences in a separate file, so a new game doesn't reset them.

## When the game saves

There is one save, `user://save_1.cfg`. The game saves by itself when the chain breaks, when the car gets away, and after the first talk with the cat. The pause menu can save at any time.

During the opening and the chase, a save stores only the stage. Loading goes back to the start of that part. The player's position, facing and stamina are saved only when the dog roams freely.

Choosing "New game" doesn't delete the old save. The first autosave replaces it.

## Loading

Loading fills `GameState` and rebuilds the street from scratch, so nothing from the current run leaks into the loaded one.

A file with a newer version, an unknown stage or broken contents is refused, and the running game isn't touched. Items that no longer exist are dropped.

## Changing the format

- New keys need a default when they are missing.
- If an existing key changes meaning, raise `CURRENT_VERSION` and convert old files in `load_into_state()`.
- The v0.0.1 file, `user://savegame.cfg`, is ignored and left on disk.
