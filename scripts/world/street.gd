extends Node2D

## The playable street. Owns its size and puts a loaded player in the right place.

const WIDTH := 11200

@onready var player: Player = $Player
@onready var ui: GameUI = $GameUI


func _ready() -> void:
	# The level knows how long it is, so it sets the camera, not the player.
	player.camera.limit_right = WIDTH
	_restore_player()
	ui.setup(player)


func _restore_player() -> void:
	var snapshot := GameState.player_snapshot
	if snapshot.is_empty():
		return

	var saved_position: Vector2 = snapshot["position"]
	player.global_position = saved_position.clamp(Vector2(60.0, 0.0), Vector2(WIDTH - 60.0, 641.0))
	player.face(float(snapshot["facing"]))
	player.set_stamina(float(snapshot["stamina"]))
	player.camera.reset_smoothing()
