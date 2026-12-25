class_name Cat
extends Node2D

## The first cat. Sheet frames: 0-3 idle, 4-5 talk, 6-7 startled.

signal talk_requested(player: Player)

const IDLE_FPS := 2.5
const TALK_FPS := 7.0
const STARTLED_FPS := 10.0
const STARTLED_TIME := 0.9

var is_talking := false

var _time := 0.0
var _startled_time := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group("bark_listeners")
	interactable.interacted.connect(talk_requested.emit)


func _process(delta: float) -> void:
	_time += delta
	_startled_time = maxf(_startled_time - delta, 0.0)

	if _startled_time > 0.0:
		sprite.frame = 6 + int(_time * STARTLED_FPS) % 2
	elif is_talking:
		sprite.frame = 4 + int(_time * TALK_FPS) % 2
	else:
		sprite.frame = int(_time * IDLE_FPS) % 4


func look_at_x(x: float) -> void:
	# The art faces left.
	sprite.flip_h = x > global_position.x


func hear_bark(origin: Vector2) -> void:
	look_at_x(origin.x)
	_startled_time = STARTLED_TIME
