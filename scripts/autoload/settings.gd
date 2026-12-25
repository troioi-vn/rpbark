extends Node

## Player preferences. They live apart from the save file, so "New game" keeps them.

var settings_path := "user://settings.cfg"

var master_volume := 0.8
var effects_volume := 1.0
var fullscreen := false
## Off: hold the run button. On: press once to start, press again to stop.
var run_toggle := false


func _ready() -> void:
	load_from_disk()
	apply()


func load_from_disk() -> void:
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return

	master_volume = clampf(float(file.get_value("audio", "master", master_volume)), 0.0, 1.0)
	effects_volume = clampf(float(file.get_value("audio", "effects", effects_volume)), 0.0, 1.0)
	fullscreen = bool(file.get_value("video", "fullscreen", fullscreen))
	run_toggle = bool(file.get_value("controls", "run_toggle", run_toggle))


func save_to_disk() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "master", master_volume)
	file.set_value("audio", "effects", effects_volume)
	file.set_value("video", "fullscreen", fullscreen)
	file.set_value("controls", "run_toggle", run_toggle)
	var error := file.save(settings_path)
	if error != OK:
		push_warning("Could not save settings: %s" % error_string(error))


func apply() -> void:
	_set_bus_volume(&"Master", master_volume)
	_set_bus_volume(&"Effects", effects_volume)

	if fullscreen != is_window_fullscreen():
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(mode)


## Ask the window, because Godot's own Alt+Enter shortcut can change it too.
func is_window_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [
		DisplayServer.WINDOW_MODE_FULLSCREEN,
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
	]


func _set_bus_volume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(volume))
	AudioServer.set_bus_mute(index, volume <= 0.0)
