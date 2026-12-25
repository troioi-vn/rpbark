# Opening

`scripts/story/opening.gd` runs the whole sequence and reads top to bottom. The chain, car, owners and cat are small scenes that only know their own job. The script tells them when to do it.

## Stages

`GameState.stage` says which part is running. A loaded save starts at the beginning of its stage.

| Stage | What happens | Ends when |
| --- | --- | --- |
| `opening` | The owners walk to the car, she looks back, they drive off. The dog is chained. | the chain breaks |
| `chase` | The car waits at a red light, then stays just ahead. | the dog is exhausted, falls far behind, or passes `CHASE_LAST_X` |
| `free` | The car is gone. The dog can roam and meet the cat. | |

## The chain

`scripts/world/chain.gd`

- The chain is 260 px long. A yank needs a 320 px run-up at running speed, so it has to start on the far side of the post.
- Walking to the end only rattles it.
- Each yank bends the rusty link. The third one breaks it.
- The third yank doesn't count until the car has left (`can_break`), so nobody can skip the goodbye.
- A text hint appears 20 seconds after the car leaves.

## The chase

The car copies the dog's running speed and corrects it to keep a 300 px gap. Walking is too slow to keep up. When stamina reaches zero the car speeds up and leaves. There is no game over.

Two numbers depend on others:

- `ALMOST_THERE_GAP` must stay well above `RUN_SPEED² / (2 × Car.ACCELERATION)`, now 144 px. That is how much a running dog gains while the car speeds up. Below it, the dog overtakes the car.
- The chase lasts `max_stamina / STAMINA_DRAIN_PER_SECOND`, about 33 seconds. It ends near x = 8,700 and the cat sits at x = 10,420. Changing stamina or run speed moves the end point.

## The mood

Nobody explains why the owners leave. She hesitates and looks back, also when the dog barks. Keep that open until the story decides.
