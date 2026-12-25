extends Node

## Reads and writes the single save file.

const CURRENT_VERSION := 1

## Tests point this at another file so they never touch a real save.
var save_path := "user://save_1.cfg"


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## The player's position is saved only when they roam freely. In the opening and
## the chase, loading goes back to the start of that chapter instead.
func is_checkpoint_only() -> bool:
	return GameState.stage != GameState.STAGE_FREE


func save(player: Player) -> Error:
	var file := ConfigFile.new()
	file.set_value("meta", "version", CURRENT_VERSION)
	file.set_value("story", "stage", String(GameState.stage))
	file.set_value("story", "flags", _to_strings(GameState.flags.keys()))
	file.set_value("inventory", "items", _to_strings(GameState.items))

	if not is_checkpoint_only():
		file.set_value("player", "position", player.global_position)
		file.set_value("player", "facing", player.facing_sign)
		file.set_value("player", "stamina", player.stamina)

	return file.save(save_path)


## Fills GameState from disk. Leaves it alone if the file can't be used.
func load_into_state() -> Error:
	var file := ConfigFile.new()
	var error := file.load(save_path)
	if error != OK:
		return error

	var version: Variant = file.get_value("meta", "version", 0)
	if not version is int or version < 1 or version > CURRENT_VERSION:
		return ERR_FILE_UNRECOGNIZED

	var stage := StringName(str(file.get_value("story", "stage", "")))
	if stage not in GameState.STAGES:
		return ERR_FILE_CORRUPT

	GameState.reset()
	GameState.stage = stage

	for flag: String in _read_strings(file, "story", "flags"):
		GameState.set_flag(StringName(flag))

	GameState.items.clear()
	for id: String in _read_strings(file, "inventory", "items"):
		if GameState.get_item(StringName(id)) != null:
			GameState.items.append(StringName(id))

	var position: Variant = file.get_value("player", "position", false)
	if stage == GameState.STAGE_FREE and position is Vector2:
		GameState.player_snapshot = {
			"position": position,
			"facing": file.get_value("player", "facing", 1.0),
			"stamina": file.get_value("player", "stamina", 100.0),
		}

	return OK


func _to_strings(names: Array) -> PackedStringArray:
	var result := PackedStringArray()
	for item: StringName in names:
		result.append(String(item))
	return result


func _read_strings(file: ConfigFile, section: String, key: String) -> PackedStringArray:
	var value: Variant = file.get_value(section, key, PackedStringArray())
	return value if value is PackedStringArray else PackedStringArray()
