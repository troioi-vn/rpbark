class_name Chain
extends Node2D

## Ties the dog to a post. The node's own position is where the chain is fixed.
##
## Walking to the end only rattles the chain. Running into the end after a long
## enough run-up is a yank, and each yank bends the rusty link a bit more.

signal yanked(yanks_left: int)
signal broken

const LENGTH := 260.0
## Longer than the chain, so a run-up has to start on the far side of the post.
const RUN_UP_DISTANCE := 320.0
const YANK_SPEED := 200.0
const YANKS_TO_BREAK := 3
const RECOIL_SPEED := 170.0
const WEAK_LINK_POSITION := 0.12
const CURVE_POINTS := 16
const GROUND_CLEARANCE := 4.0

@export var player: Player
@export var ground_y := 641.0

## The last yank only counts once this is true. Until then the link holds.
var can_break := false
var is_broken := false

var _yanks := 0
var _run_up := 0.0
var _run_direction := 0.0
var _last_player_x := 0.0
var _was_taut := false

@onready var line: Line2D = $Line
@onready var weak_link: Sprite2D = $WeakLink


func _ready() -> void:
	# After the player has moved this frame, before anything is drawn.
	process_physics_priority = 10
	if player != null:
		_last_player_x = player.global_position.x


func _physics_process(_delta: float) -> void:
	if is_broken or player == null:
		return

	_track_run_up()
	_hold_player()
	_last_player_x = player.global_position.x
	_draw_chain(player.get_neck_position())


## Skip the puzzle, for saves made after the chain broke.
func set_broken() -> void:
	is_broken = true
	weak_link.frame = weak_link.hframes - 1
	_draw_broken_chain()


func _track_run_up() -> void:
	var moved := player.global_position.x - _last_player_x
	var direction := signf(player.velocity.x)

	if absf(player.velocity.x) < YANK_SPEED or direction != _run_direction:
		_run_up = 0.0
		_run_direction = direction
	else:
		_run_up += absf(moved)


func _hold_player() -> void:
	var reach := player.get_neck_position().x - global_position.x
	var overshoot := absf(reach) - LENGTH
	var is_pulling := overshoot > 0.0 and signf(player.velocity.x) == signf(reach)

	if overshoot > 0.0:
		player.global_position.x -= overshoot * signf(reach)

	if is_pulling:
		if absf(player.velocity.x) >= YANK_SPEED and _run_up >= RUN_UP_DISTANCE:
			_yank(signf(reach))
		else:
			player.velocity.x = 0.0
			if not _was_taut:
				Sfx.play(&"chain_rattle", -8.0, 1.0, 0.1)

	# A little slack before the next rattle, so leaning on the chain stays quiet.
	_was_taut = overshoot > -6.0


func _yank(direction: float) -> void:
	_run_up = 0.0
	player.velocity.x = -direction * RECOIL_SPEED

	if _yanks + 1 >= YANKS_TO_BREAK and not can_break:
		Sfx.play(&"chain_yank", -2.0, 1.0, 0.05)
		return

	_yanks += 1
	weak_link.frame = mini(_yanks, weak_link.hframes - 1)

	if _yanks >= YANKS_TO_BREAK:
		player.velocity.x = direction * Player.RUN_SPEED
		set_broken()
		Sfx.play(&"chain_break")
		broken.emit()
	else:
		Sfx.play(&"chain_yank", 0.0, 1.0, 0.05)
		yanked.emit(YANKS_TO_BREAK - _yanks)


func _draw_chain(neck: Vector2) -> void:
	var end := to_local(neck)
	var slack := maxf(LENGTH - absf(end.x), 0.0)
	var floor_y := ground_y - global_position.y - GROUND_CLEARANCE
	var points := PackedVector2Array()

	for i in CURVE_POINTS + 1:
		var t := float(i) / CURVE_POINTS
		var point := end * t
		# A parabola: no sag at the ends, full sag in the middle.
		point.y = minf(point.y + slack * 0.6 * 4.0 * t * (1.0 - t), floor_y)
		points.append(point)

	_set_points(points)


func _draw_broken_chain() -> void:
	var floor_y := ground_y - global_position.y - GROUND_CLEARANCE
	_set_points(PackedVector2Array([
		Vector2.ZERO,
		Vector2(5.0, floor_y * 0.6),
		Vector2(14.0, floor_y),
		Vector2(74.0, floor_y),
	]))
	weak_link.position = Vector2(84.0, floor_y)
	weak_link.rotation = 0.0


func _set_points(points: PackedVector2Array) -> void:
	line.points = points
	var index := maxi(1, roundi(WEAK_LINK_POSITION * (points.size() - 1)))
	weak_link.position = points[index]
	weak_link.rotation = (points[index] - points[index - 1]).angle()
