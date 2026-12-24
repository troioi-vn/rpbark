extends CanvasLayer

## Changes scenes behind a short fade.

const FADE_TIME := 0.35

var is_busy := false
var _cover := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover.color = Color(0.02, 0.025, 0.03)
	_cover.modulate.a = 0.0
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)


func go_to(scene_path: String) -> void:
	if is_busy:
		return

	is_busy = true
	# No events reach any scene during the fade, so a second press does nothing.
	get_viewport().set_disable_input(true)
	await _fade_to(1.0)
	get_tree().change_scene_to_file(scene_path)
	await get_tree().scene_changed
	get_tree().paused = false
	get_viewport().set_disable_input(false)
	is_busy = false
	await _fade_to(0.0)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", alpha, FADE_TIME)
	await tween.finished
