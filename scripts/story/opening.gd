extends Node

## The opening, from top to bottom: goodbye, chain, chase, cat.
##
## GameState.stage says which part is running, so a loaded save starts at the
## beginning of the right part.

enum Phase { NONE, RED_LIGHT, CHASE }

const OWNER_A_HESITATE_X := 690.0
const OWNER_A_DOOR_X := 960.0
const OWNER_B_DOOR_X := 1040.0
const LIGHT_STOP_X := 1560.0
const CAR_LEAVE_SPEED := 200.0

const YANK_HINT_DELAY := 20.0
const LIGHT_MAX_WAIT := 9.0
## The light turns green when the dog gets this close to the bumper. Keep it well
## above RUN_SPEED^2 / (2 * Car.ACCELERATION) = 144, the ground a running dog
## gains while the car speeds up. Otherwise the dog overtakes the car.
const ALMOST_THERE_GAP := 280.0

const CHASE_GAP := 300.0
const CHASE_MIN_SPEED := 190.0
const CHASE_MAX_SPEED := 330.0
const CHASE_CATCH_UP := 0.8
const CHASE_LOST_GAP := 760.0
## Give up here even with stamina left, so the car never drives past the cat.
const CHASE_LAST_X := 9000.0
const ESCAPE_SPEED := 620.0
const CHASE_CAMERA_OFFSET := Vector2(190.0, 0.0)

@export var player: Player
@export var chain: Chain
@export var car: Car
@export var owner_a: OwnerNpc
@export var owner_b: OwnerNpc
@export var traffic_light: Sprite2D
@export var cat: Cat
@export var ui: GameUI
@export var hello_dialogue: DialogueData

var _phase := Phase.NONE
var _light_wait := 0.0
var _has_met_cat_nearby := false


func _ready() -> void:
	cat.talk_requested.connect(_on_cat_talk_requested)
	chain.broken.connect(_on_chain_broken)

	match GameState.stage:
		GameState.STAGE_OPENING:
			_play_goodbye()
		GameState.STAGE_CHASE:
			_skip_goodbye()
			_play_chase()
		_:
			_skip_goodbye()
			car.queue_free()
			traffic_light.frame = 1


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.RED_LIGHT:
			_wait_at_light(delta)
		Phase.CHASE:
			_drive_chase()

	if GameState.stage == GameState.STAGE_FREE:
		_notice_cat()


# --- Goodbye -----------------------------------------------------------------

func _play_goodbye() -> void:
	ui.show_hint("HINT_MOVE")
	await _wait(2.0)

	_walk_owner_b()
	await _wait(1.2)
	await _walk_owner_a()

	car.set_occupied()
	await _wait(0.6)
	Sfx.play(&"engine_start", -4.0)
	await _wait(1.3)
	car.start_engine()
	await _wait(0.8)

	ui.hide_hint()
	car.drive_to(LIGHT_STOP_X, CAR_LEAVE_SPEED)
	# From here on the third yank can break the link.
	chain.can_break = true

	await _wait(YANK_HINT_DELAY)
	if not chain.is_broken:
		ui.show_hint("HINT_YANK")


func _walk_owner_b() -> void:
	await owner_b.walk_to(OWNER_B_DOOR_X)
	Sfx.play(&"car_door", -4.0)
	await owner_b.get_in_car()


func _walk_owner_a() -> void:
	await owner_a.walk_to(OWNER_A_HESITATE_X)
	owner_a.look_back(2.4)
	await _wait(2.8)
	await owner_a.walk_to(OWNER_A_DOOR_X)
	Sfx.play(&"car_door", -4.0)
	await owner_a.get_in_car()


func _skip_goodbye() -> void:
	owner_a.queue_free()
	owner_b.queue_free()
	chain.set_broken()
	car.position.x = LIGHT_STOP_X
	car.set_occupied()


# --- Chase -------------------------------------------------------------------

func _on_chain_broken() -> void:
	GameState.stage = GameState.STAGE_CHASE
	GameState.add_item(&"broken_link")
	ui.autosave()
	_play_chase()


func _play_chase() -> void:
	player.set_stamina(player.max_stamina)
	ui.show_hint("HINT_CHASE")
	if not car.engine.playing:
		car.start_engine()

	_phase = Phase.RED_LIGHT


## The car waits at a red light, so the chase looks winnable for a moment.
func _wait_at_light(delta: float) -> void:
	_light_wait += delta
	if _get_gap() > ALMOST_THERE_GAP and _light_wait < LIGHT_MAX_WAIT:
		return

	traffic_light.frame = 1
	car.stop_x = INF
	_move_camera_to(CHASE_CAMERA_OFFSET)
	_phase = Phase.CHASE


## Keeps the car a little ahead of a running dog, and out of reach of a walking one.
func _drive_chase() -> void:
	var gap := _get_gap()
	var wanted := Player.RUN_SPEED + (CHASE_GAP - gap) * CHASE_CATCH_UP
	car.target_speed = clampf(wanted, CHASE_MIN_SPEED, CHASE_MAX_SPEED)

	var is_worn_out := player.stamina <= 0.0
	if is_worn_out or gap > CHASE_LOST_GAP or player.global_position.x > CHASE_LAST_X:
		_lose_chase()


func _lose_chase() -> void:
	_phase = Phase.NONE
	car.target_speed = ESCAPE_SPEED
	ui.hide_hint()
	GameState.stage = GameState.STAGE_FREE
	ui.autosave()
	_move_camera_to(Vector2.ZERO)

	await _wait(6.0)
	car.queue_free()


func _get_gap() -> float:
	return car.get_rear_x() - player.global_position.x


# --- Cat ---------------------------------------------------------------------

func _notice_cat() -> void:
	if _has_met_cat_nearby or absf(cat.global_position.x - player.global_position.x) > 420.0:
		return

	_has_met_cat_nearby = true
	cat.look_at_x(player.global_position.x)
	if not GameState.has_flag(GameState.FLAG_MET_CAT):
		Sfx.play(&"meow", -6.0)


func _on_cat_talk_requested(_player: Player) -> void:
	cat.look_at_x(player.global_position.x)
	player.face(signf(cat.global_position.x - player.global_position.x))
	cat.is_talking = true
	await ui.play_dialogue(hello_dialogue)
	cat.is_talking = false

	if not GameState.has_flag(GameState.FLAG_MET_CAT):
		GameState.set_flag(GameState.FLAG_MET_CAT)
		ui.autosave()


# --- Helpers -----------------------------------------------------------------

## A tween stops with the pause menu and dies with this node. A SceneTreeTimer
## would keep counting while the game is paused.
func _wait(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _move_camera_to(offset: Vector2) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(player.camera, "offset", offset, 1.6)
