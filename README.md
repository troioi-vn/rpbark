# R.P.Bark

R.P.Bark is a pixel art side-scrolling RPG prototype from a dog's point of view, built in Godot 4.8.

Your owners leave you chained to a post, get in the car and drive away. Break the chain. Chase the car. You won't catch it. Then you meet a cat.

This repository is the starting scaffold for a larger RPG: the opening scene plus the systems the rest of the game will need.

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | Arrows or A / D | Left stick or d-pad |
| Jump (hold to go higher) | Space | A |
| Run | Hold Shift | Hold X or right trigger |
| Interact, next line | E | Y |
| Bark | B | B |
| Inventory | I or Tab | Back |
| Pause | Esc | Start |

Settings has an option to tap run instead of holding it.

## Run locally

```bash
~/Desktop/Godot_v4.8-stable_linux.x86_64 --path /home/edward/Documents/rpbark
```

Tests play the game headless with simulated input:

```bash
tests/run.sh
```

If your Godot binary is somewhere else, set `GODOT=/path/to/godot`.

## Repository layout

- `scenes/`, `scripts/`: the game
- `data/`: inventory items and dialogues
- `translations/game.csv`: all text
- `assets/`: art and sound, credited in [CREDITS.md](CREDITS.md)
- `docs/`: how each system works, starting at [docs/index.md](docs/index.md)
- `tests/`: automated playthroughs

## Next steps

- a longer cat dialogue, with choices
- collectibles in the street
- a second location
- simple enemies
