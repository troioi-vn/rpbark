class_name Car
extends Node2D

## The owners' car. The node's position is on the ground, in the middle.
## It has no plan of its own: opening.gd sets target_speed.

const ACCELERATION := 200.0
const WHEEL_RADIUS := 25.0
const HALF_LENGTH := 192.0
const IDLE_PITCH := 0.45
const PITCH_PER_SPEED := 0.0016

var speed := 0.0
var target_speed := 0.0
## The car brakes in time to stop here. INF means keep going.
var stop_x := INF

@onready var body: Sprite2D = $Body
@onready var wheels: Array[Sprite2D] = [$BackWheel, $FrontWheel]
@onready var engine: AudioStreamPlayer2D = $Engine


func _physics_process(delta: float) -> void:
	# Braking distance: v^2 / 2a.
	if position.x + speed * speed / (2.0 * ACCELERATION) >= stop_x:
		target_speed = 0.0

	speed = move_toward(speed, target_speed, ACCELERATION * delta)
	position.x += speed * delta

	for wheel in wheels:
		wheel.rotation += speed * delta / WHEEL_RADIUS

	engine.pitch_scale = IDLE_PITCH + speed * PITCH_PER_SPEED


func drive_to(x: float, cruise_speed: float) -> void:
	stop_x = x
	target_speed = cruise_speed


func set_occupied() -> void:
	body.frame = 1


func start_engine() -> void:
	engine.play()


func get_rear_x() -> float:
	return global_position.x - HALF_LENGTH
