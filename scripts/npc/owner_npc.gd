class_name OwnerNpc
extends Node2D

## One of the owners. Walks where opening.gd says. Both sheets share a layout:
## frames 0-7 walk, 8 stands, 9 looks back.

signal arrived

const WALK_SPEED := 82.0
const WALK_FRAMES := 8
const WALK_FPS := 9.0
const STAND_FRAME := 8
const LOOK_FRAME := 9
const BARK_LOOK_TIME := 1.1

@export var sheet: Texture2D
## Turns around when the dog barks.
@export var reacts_to_bark := false

var _target_x := 0.0
var _is_walking := false
var _walk_time := 0.0
var _look_time := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	sprite.texture = sheet
	sprite.frame = STAND_FRAME
	if reacts_to_bark:
		add_to_group("bark_listeners")


func _physics_process(delta: float) -> void:
	if _look_time > 0.0:
		_look_time -= delta
		sprite.frame = LOOK_FRAME
		return

	if not _is_walking:
		sprite.frame = STAND_FRAME
		return

	_walk_time += delta
	sprite.frame = int(_walk_time * WALK_FPS) % WALK_FRAMES
	position.x = move_toward(position.x, _target_x, WALK_SPEED * delta)

	if is_equal_approx(position.x, _target_x):
		_is_walking = false
		arrived.emit()


func walk_to(x: float) -> void:
	_target_x = x
	_is_walking = true
	await arrived


func look_back(seconds: float) -> void:
	_look_time = maxf(_look_time, seconds)


func hear_bark(_origin: Vector2) -> void:
	look_back(BARK_LOOK_TIME)


func get_in_car() -> void:
	remove_from_group("bark_listeners")
	_look_time = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	await tween.finished
	hide()
