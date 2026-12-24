# Player System

This document describes the current player implementation for `R.P.Bark`.

## Ownership

- Player scene: `res://scenes/player.tscn`
- Player logic: `res://scripts/player.gd`
- Current startup street scene that instantiates the player: `res://scenes/street.tscn`

## Responsibilities

The player currently owns:

- horizontal movement
- jump behavior
- stamina for run movement
- visual bark wave spawning
- facing direction
- interaction with the closest `Interactable`
- camera follow through the player scene camera
- animation switching for walk, run, run idle, and jump

The player does not currently own:

- combat
- how characters react to a bark
- collectibles
- dialogue
- state machines beyond simple animation selection

## Input

The project has its own input actions, set by physical key position: `move_left`, `move_right`, `jump`, `run`, `interact`, `bark`, `inventory`, `pause`. The README lists the keys and buttons.

Run is held by default. `Settings.run_toggle` turns it into a toggle.

`set_controls_enabled(false)` makes the dog stand still and ignore its actions. Dialogue uses it.

## Movement

Current tuning values live in `scripts/player.gd`.

- run speed: `240.0`
- walk speed: `120.0`
- jump velocity: `-420.0`
- floor acceleration: `1400.0`
- floor deceleration: `1800.0`
- max stamina: `100.0`
- run stamina drain: `3.0` per second
- stamina recovery: `6.0` per second
- stamina recovery delay: `1.0` second
- depletion resume threshold: `25%`
- jump cut: `0.45` of the upward speed is kept when jump is released early
- coyote time: `0.1` seconds to jump after leaving a ledge
- jump buffer: `0.12` seconds to press jump before landing

Current design intent:

- run keeps the brisk prototype pace that existed before run mode was added
- walk is deliberately slower for more readable footwork
- stamina decides whether run speed is currently available
- full stamina lasts about 33 seconds, which sets the length of the chase in the opening
- movement feel is still prototype-level and expected to be tuned further

## Player State

`scripts/player.gd` now has the first lightweight player state value: stamina.

The state is intentionally kept inside the player script for now:

- `max_stamina` is tuning data
- `stamina` is the current runtime value
- `stamina_depletion_locked` prevents immediate run flicker after stamina reaches zero
- `stamina_changed(current, maximum)` lets UI and saving hooks observe the value without owning it

Running has two layers:

- `run_mode_enabled`: whether the player wants to run
- `actual_run_movement`: whether this physics frame is spending stamina and using run speed

Actual run movement requires run mode, horizontal input, stamina above zero, and no depletion lockout. Standing still with run mode enabled does not spend stamina.

When stamina reaches zero, the dog automatically moves at walk speed. Stamina begins recovering after the recovery delay. If stamina was fully depleted, run speed becomes available again only after stamina has refilled to at least `25%`.

## Barking

Barking plays a sound and spawns a bark wave from the dog's facing side. Every node in the `bark_listeners` group within 700 px gets a `hear_bark(origin)` call. The cat is startled, and one of the owners looks back.

- input action: `bark`
- wave scene: `res://scenes/bark_wave.tscn`
- wave logic: `res://scripts/bark_wave.gd`
- wave shader: `res://shaders/bark_wave.gdshader`

The bark wave is a short-lived expanding ring that uses a `CanvasItem` shader to distort the screen texture around the wavefront. It is deliberately spawned into the street scene instead of being kept as a player child, so the ring expands from the original bark position while the dog can keep moving.

Current bark limits:

- no stamina cost
- the ring is only visual, hearing is a distance check
- short cooldown to keep repeated barks visually readable

## Origin

The player's position is the point on the ground under the middle of the dog. `NECK_OFFSET` is where the chain is attached.

## Animation Rules

Current ground and air animations:

- `walk`
- `run`
- `run_idle`
- `jump`

Selection rules:

- if airborne, play `jump`
- if grounded and moving without actual run movement, play `walk`
- if grounded and moving with actual run movement, play `run`
- if grounded, not moving, and run mode on, play `run_idle`
- if grounded, not moving, and run mode off, freeze the current `walk` frame instead of snapping back to frame `0`

Facing uses sprite mirroring through `AnimatedSprite2D.flip_h`.

## Art Pipeline Notes

Current player animation assets:

- `assets/player/walk_sheet.png`
- `assets/player/run_sheet.png`

Sprite-sheet assumptions:

- walk sheet cells are sliced as `128x128`
- run sheet cells are sliced as `128x128`
- left movement currently uses mirroring, not separate left-facing animation sheets

Important visual rule:

- feet placement matters more than texture bounds
- if the dog looks too high or too low, adjust the sprite node position before changing gameplay collision

## Collision And Visuals

Visible art and gameplay collision are intentionally separate.

- `DogSprite` controls appearance
- `CollisionShape2D` controls gameplay collision

These should feel aligned, but they do not need to match pixel-perfectly.

## Maintenance Notes

When updating the player:

- validate the project with headless Godot after meaningful changes
- keep animation names stable unless there is a good reason to rename them
- prefer simple explicit state selection over early abstraction
- update this document when controls, animation rules, or asset assumptions change
