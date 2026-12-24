class_name Player
extends CharacterBody2D

signal stamina_changed(current: float, maximum: float)

const BARK_WAVE_SCENE := preload("res://scenes/bark_wave.tscn")
const RUN_SPEED := 240.0
const WALK_SPEED := RUN_SPEED * 0.5
const JUMP_VELOCITY := -420.0
## Letting go of jump early keeps this share of the upward speed.
const JUMP_CUT_RATIO := 0.45
## The dog can still jump this long after walking off a ledge.
const COYOTE_TIME := 0.1
## A jump pressed this long before landing still counts.
const JUMP_BUFFER_TIME := 0.12
const FLOOR_ACCELERATION := 1400.0
const FLOOR_DECELERATION := 1800.0
const BARK_COOLDOWN := 0.1
const BARK_FACE_OFFSET := Vector2(38.0, -72.0)
const NECK_OFFSET := Vector2(28.0, -49.0)
const BARK_HEARING_DISTANCE := 700.0
const STAMINA_DRAIN_PER_SECOND := 3.0
const STAMINA_RECOVERY_PER_SECOND := 6.0
const STAMINA_RECOVERY_DELAY := 1.0
const STAMINA_DEPLETION_RESUME_RATIO := 0.25
const WALK_ANIMATION := &"walk"
const RUN_ANIMATION := &"run"
const RUN_IDLE_ANIMATION := &"run_idle"
const JUMP_ANIMATION := &"jump"
const WALK_STEP_FRAMES: Array[int] = [0, 4, 8, 12]
const RUN_STEP_FRAMES: Array[int] = [1, 5]

@onready var dog_sprite: AnimatedSprite2D = $DogSprite
@onready var camera: Camera2D = $Camera2D

var gravity := ProjectSettings.get_setting("physics/2d/default_gravity") as float
var facing_sign := 1.0
## False while a dialogue is open. The dog stands still and ignores its actions.
var controls_enabled := true
var run_mode_enabled := false
var coyote_time_remaining := 0.0
var jump_buffer_remaining := 0.0
var nearby_interactables: Array[Interactable] = []
var last_walk_frame := 0

var max_stamina := 100.0
var stamina := max_stamina
var stamina_recovery_delay_remaining := 0.0
var stamina_depletion_locked := false
var actual_run_movement := false
var bark_cooldown_remaining := 0.0
var active_bark_wave: Node2D = null


func _ready() -> void:
	stamina = clampf(stamina, 0.0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)
	dog_sprite.frame_changed.connect(_on_sprite_frame_changed)
	_update_animation()


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or event.is_echo():
		return

	if event.is_action_pressed("jump"):
		jump_buffer_remaining = JUMP_BUFFER_TIME
	elif event.is_action_released("jump"):
		_cut_jump()
	elif event.is_action_pressed("bark"):
		_try_bark()
	elif event.is_action_pressed("interact"):
		_try_interact()
	else:
		return

	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	bark_cooldown_remaining = maxf(bark_cooldown_remaining - delta, 0.0)

	_update_run_mode()

	if not is_on_floor():
		velocity.y += gravity * delta

	_update_jump(delta)

	var direction := signf(Input.get_axis("move_left", "move_right")) if controls_enabled else 0.0
	actual_run_movement = _update_stamina(delta, _wants_run(direction))
	var acceleration := FLOOR_ACCELERATION if direction != 0.0 else FLOOR_DECELERATION
	var move_speed := RUN_SPEED if actual_run_movement else WALK_SPEED
	var target_speed := direction * move_speed

	velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)

	move_and_slide()
	_update_facing(direction)
	_update_animation()


func set_controls_enabled(value: bool) -> void:
	controls_enabled = value
	jump_buffer_remaining = 0.0
	_refresh_prompts()


func add_interactable(interactable: Interactable) -> void:
	nearby_interactables.append(interactable)
	_refresh_prompts()


func remove_interactable(interactable: Interactable) -> void:
	nearby_interactables.erase(interactable)
	interactable.set_prompt_visible(false)
	_refresh_prompts()


func face(direction: float) -> void:
	_update_facing(direction)


func get_neck_position() -> Vector2:
	return to_global(Vector2(NECK_OFFSET.x * facing_sign, NECK_OFFSET.y))


func set_stamina(value: float) -> void:
	var previous_stamina := stamina
	stamina = clampf(value, 0.0, max_stamina)

	if stamina <= 0.0:
		stamina_depletion_locked = true
	elif stamina >= max_stamina * STAMINA_DEPLETION_RESUME_RATIO:
		stamina_depletion_locked = false

	if not is_equal_approx(stamina, previous_stamina):
		stamina_changed.emit(stamina, max_stamina)


func _update_run_mode() -> void:
	if not Settings.run_toggle:
		run_mode_enabled = controls_enabled and Input.is_action_pressed("run")
	elif controls_enabled and Input.is_action_just_pressed("run"):
		# Polled, not event-driven: a gamepad trigger sends many events per pull.
		run_mode_enabled = not run_mode_enabled


func _update_jump(delta: float) -> void:
	coyote_time_remaining = COYOTE_TIME if is_on_floor() else maxf(coyote_time_remaining - delta, 0.0)

	if jump_buffer_remaining > 0.0 and coyote_time_remaining > 0.0:
		velocity.y = JUMP_VELOCITY
		coyote_time_remaining = 0.0
		jump_buffer_remaining = 0.0
		# A quick tap can be over before the buffered jump starts.
		if not Input.is_action_pressed("jump"):
			_cut_jump()

	jump_buffer_remaining = maxf(jump_buffer_remaining - delta, 0.0)


func _cut_jump() -> void:
	if velocity.y < 0.0:
		velocity.y *= JUMP_CUT_RATIO


func _try_interact() -> void:
	var target := _get_closest_interactable()
	if target != null:
		target.interact(self)


func _get_closest_interactable() -> Interactable:
	var closest: Interactable = null
	for candidate in nearby_interactables:
		if closest == null or _distance_to(candidate) < _distance_to(closest):
			closest = candidate
	return closest


func _distance_to(node: Node2D) -> float:
	return global_position.distance_to(node.global_position)


func _refresh_prompts() -> void:
	var closest := _get_closest_interactable()
	for candidate in nearby_interactables:
		candidate.set_prompt_visible(controls_enabled and candidate == closest)


func _wants_run(direction: float) -> bool:
	return run_mode_enabled and direction != 0.0


func _update_stamina(delta: float, wants_run: bool) -> bool:
	if wants_run and _can_spend_stamina():
		stamina_recovery_delay_remaining = STAMINA_RECOVERY_DELAY
		set_stamina(stamina - STAMINA_DRAIN_PER_SECOND * delta)
		return stamina > 0.0

	stamina_recovery_delay_remaining = maxf(stamina_recovery_delay_remaining - delta, 0.0)

	if stamina_recovery_delay_remaining <= 0.0 and stamina < max_stamina:
		set_stamina(stamina + STAMINA_RECOVERY_PER_SECOND * delta)

	return false


func _can_spend_stamina() -> bool:
	return stamina > 0.0 and not stamina_depletion_locked


func _try_bark() -> void:
	if bark_cooldown_remaining > 0.0 or is_instance_valid(active_bark_wave):
		return

	_bark()


func _bark() -> void:
	var bark_wave := BARK_WAVE_SCENE.instantiate() as Node2D
	get_parent().add_child(bark_wave)
	bark_wave.global_position = _get_bark_origin()
	active_bark_wave = bark_wave
	bark_wave.tree_exited.connect(_on_bark_wave_finished.bind(bark_wave))
	bark_cooldown_remaining = BARK_COOLDOWN
	Sfx.play(&"bark", -4.0, 1.0, 0.06)

	# Anything in this group can react by implementing hear_bark(origin).
	for listener: Node2D in get_tree().get_nodes_in_group("bark_listeners"):
		if _distance_to(listener) <= BARK_HEARING_DISTANCE:
			listener.call("hear_bark", global_position)


func _on_bark_wave_finished(bark_wave: Node2D) -> void:
	if active_bark_wave == bark_wave:
		active_bark_wave = null


func _get_bark_origin() -> Vector2:
	return to_global(Vector2(BARK_FACE_OFFSET.x * facing_sign, BARK_FACE_OFFSET.y))


func _update_facing(direction: float) -> void:
	if direction > 0.0:
		facing_sign = 1.0
	elif direction < 0.0:
		facing_sign = -1.0

	dog_sprite.flip_h = facing_sign < 0.0


func _update_animation() -> void:
	_store_walk_frame()

	if not is_on_floor():
		if dog_sprite.animation != JUMP_ANIMATION:
			dog_sprite.play(JUMP_ANIMATION)
		return

	if absf(velocity.x) > 15.0:
		var ground_animation := RUN_ANIMATION if actual_run_movement else WALK_ANIMATION
		if dog_sprite.animation != ground_animation or not dog_sprite.is_playing():
			dog_sprite.play(ground_animation)
		return

	if run_mode_enabled:
		_play_run_idle()
		return

	_hold_current_walk_frame()


func _store_walk_frame() -> void:
	if dog_sprite.animation == WALK_ANIMATION:
		last_walk_frame = dog_sprite.frame


func _play_run_idle() -> void:
	if dog_sprite.animation != RUN_IDLE_ANIMATION or not dog_sprite.is_playing():
		dog_sprite.play(RUN_IDLE_ANIMATION)


func _hold_current_walk_frame() -> void:
	if dog_sprite.animation != WALK_ANIMATION:
		dog_sprite.play(WALK_ANIMATION)
		dog_sprite.set_frame_and_progress(last_walk_frame, 0.0)

	dog_sprite.pause()


func _on_sprite_frame_changed() -> void:
	if not is_on_floor() or absf(velocity.x) <= 15.0:
		return

	var step_frames := RUN_STEP_FRAMES if dog_sprite.animation == RUN_ANIMATION else WALK_STEP_FRAMES
	if dog_sprite.frame in step_frames:
		Sfx.play(&"step", -20.0, 1.7, 0.15)
