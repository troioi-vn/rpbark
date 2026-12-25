# UI, Dialogue And Text

## Game UI

`scenes/ui/game_ui.tscn` holds the HUD, hints, dialogue box, inventory, pause menu and settings. A level adds it once and calls `setup(player)`.

`game_ui.gd` is the only place that opens and closes menus and pauses the game. The menus themselves only show things and send signals.

- `show_hint(key)` / `hide_hint()`: a hint that stays on screen
- `show_toast(text)`: a short message in the corner
- `play_dialogue(dialogue)`: locks the player's controls until the dialogue ends
- `autosave()`: saves and says so

The look comes from `assets/ui/theme.tres`.

## Adding a dialogue

1. Add the text to `translations/game.csv`.
2. Create a `DialogueData` resource in `data/dialogue/` and add `DialogueLine` entries.
3. Give the character an `Interactable` with a `CollisionShape2D`, and connect `interacted`.
4. Call `await ui.play_dialogue(dialogue)`.

`data/dialogue/cat_hello.tres` is the example. There are no choices or branches yet.

## Adding an item

Create an `ItemData` resource in `data/items/`. The file name is the item id. Then call `GameState.add_item(&"the_id")`.

## Text and languages

All text is in `translations/game.csv`. To add a language, add a column, reimport, and list the new `.translation` file under Project Settings > Localization.

Write buttons as `{run}` or `{interact}`. `InputPrompts.fill()` replaces them with the key or gamepad button, depending on what the player used last.

## Sound

- `Sfx.play(&"bark")` for one-shot sounds. The list is in `scripts/autoload/sfx.gd`.
- Use an `AudioStreamPlayer2D` on the `Effects` bus for sounds with a place in the world, such as the car engine.
