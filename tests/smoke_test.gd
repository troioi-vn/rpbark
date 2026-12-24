extends Node

## Plays the real game with simulated input. Run it through tests/run.sh.

const STREET := "res://scenes/street.tscn"
const TITLE := "res://scenes/ui/title_screen.tscn"

var _suite := ""
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_suite = args[0] if not args.is_empty() else "story"
	SaveGame.save_path = "user://test_%s_save.cfg" % _suite
	Settings.settings_path = "user://test_%s_settings.cfg" % _suite
	_delete_test_files()

	# Leave the scene slot free, so scene changes don't take the test with them.
	await get_tree().process_frame
	get_tree().current_scene = null

	match _suite:
		"story":
			await _test_story()
		"save":
			await _test_save()
		"controls":
			await _test_controls()
		_:
			_check(false, "unknown suite " + _suite)

	_delete_test_files()
	await _shut_down()
	print("%s: %s" % [_suite, "PASS" if _failures == 0 else "%d FAILED" % _failures])
	get_tree().quit(mini(_failures, 1))


# --- Suites ------------------------------------------------------------------

func _test_story() -> void:
	await _open(TITLE)
	var title := get_tree().current_scene
	_check(not title.get_node("%ContinueButton").visible, "no Continue button without a save")
	title.get_node("%NewGameButton").pressed.emit()
	await _until(func() -> bool: return _player() != null, 5.0, "New game opens the street")

	var player := _player()
	var chain: Chain = _scene().get_node("Chain")
	var car: Car = _scene().get_node("Car")
	var ui := _ui()

	Input.action_press("move_right")
	await _seconds(2.9)
	Input.action_release("move_right")
	_check(absf(player.get_neck_position().x - chain.global_position.x) <= Chain.LENGTH + 1.0, "the chain holds a walking dog")
	_check(chain.weak_link.frame == 0, "walking doesn't bend the link")

	# Back and forth: every full-length run is one yank.
	await _run("move_left", 2.4)
	for direction: String in ["move_right", "move_left", "move_right"]:
		await _run(direction, 2.4)
	_check(not chain.is_broken, "the chain can't break before the car leaves")
	_check(chain.weak_link.frame == 2, "early yanks still bend the link")

	await _until(func() -> bool: return chain.can_break, 40.0, "the owners drive off")
	_check(not SaveGame.has_save(), "nothing is saved before the first checkpoint")
	await _until(func() -> bool: return ui.hint_label.visible, 30.0, "a stuck player gets the hint")
	await _until(func() -> bool: return car.speed == 0.0, 10.0, "the car stops at the light")
	_check(absf(car.position.x - 1560.0) < 12.0, "the car stops at the right place (%.0f)" % car.position.x)

	_check(not chain.is_broken, "the chain is still whole")
	Input.action_press("move_left")
	await _seconds(5.0)
	Input.action_release("move_left")
	await _run("move_right", 2.6)
	_check(chain.is_broken, "the next yank breaks the chain")
	_check(&"broken_link" in GameState.items, "the broken link is in the inventory")
	_check(GameState.stage == GameState.STAGE_CHASE and SaveGame.has_save(), "the broken chain is a checkpoint")

	Input.action_press("run")
	Input.action_press("move_right")
	var closest := INF
	var time := 0.0
	while GameState.stage == GameState.STAGE_CHASE and time < 60.0:
		closest = minf(closest, car.get_rear_x() - player.global_position.x)
		time += get_physics_process_delta_time()
		await get_tree().physics_frame
	print("  chase: %.1f s, closest gap %.0f px, ended at x=%.0f, stamina %.0f" % [time, closest, player.global_position.x, player.stamina])
	_check(GameState.stage == GameState.STAGE_FREE, "the chase ends")
	_check(closest > 45.0, "the dog never touches the car")
	_check(player.stamina <= 0.0, "the dog loses because it is exhausted")
	_check(player.global_position.x < 9500.0, "the chase ends before the cat")

	var cat: Cat = _scene().get_node("Cat")
	await _until(func() -> bool: return player.global_position.x > cat.global_position.x - 80.0, 40.0, "the dog reaches the cat")
	_release_all()
	await _seconds(0.5)
	_check(not is_instance_valid(car), "the car is gone")

	await _press("interact")
	_check(ui.dialogue_box.is_open, "interact starts the dialogue")
	_check(ui.dialogue_box.text_label.text == "Hello.", "the cat says Hello.")
	var before := player.global_position
	Input.action_press("move_left")
	await _press("jump")
	await _seconds(0.5)
	_check(player.global_position.is_equal_approx(before), "the dog stands still while talking")
	Input.action_release("move_left")
	await _press("jump")
	_check(ui.dialogue_box.speaker_label.text == "SPEAKER_DOG", "the dog answers")
	await _seconds(1.0)
	await _press("jump")
	await _seconds(0.2)
	_check(not ui.dialogue_box.is_open and player.controls_enabled, "the dialogue ends and controls return")
	_check(player.is_on_floor(), "closing the dialogue doesn't make the dog jump")
	_check(GameState.has_flag(GameState.FLAG_MET_CAT), "meeting the cat is remembered")


func _test_save() -> void:
	GameState.reset()
	GameState.stage = GameState.STAGE_FREE
	GameState.add_item(&"broken_link")
	await _open(STREET)
	_player().global_position = Vector2(5000.0, 641.0)
	_player().set_stamina(40.0)
	_player().face(-1.0)
	_check(SaveGame.save(_player()) == OK, "saving works")

	GameState.reset()
	_check(SaveGame.load_into_state() == OK, "loading works")
	_check(GameState.stage == GameState.STAGE_FREE and &"broken_link" in GameState.items, "stage and items come back")
	await _open(STREET)
	_check(absf(_player().global_position.x - 5000.0) < 1.0, "position comes back")
	_check(_player().facing_sign < 0.0, "facing comes back")
	_check(_player().stamina < 50.0, "stamina comes back")

	# Load from the pause menu, while paused.
	_player().global_position.x = 7000.0
	await _press("pause")
	_check(get_tree().paused, "the pause menu pauses the game")
	_ui().pause_menu.load_button.pressed.emit()
	await _seconds(1.5)
	_check(not get_tree().paused and absf(_player().global_position.x - 5000.0) < 1.0, "Load in the pause menu restores the game")

	GameState.reset()
	GameState.stage = GameState.STAGE_CHASE
	_check(SaveGame.save(_player()) == OK and SaveGame.load_into_state() == OK, "a chase checkpoint round-trips")
	_check(GameState.player_snapshot.is_empty(), "a checkpoint doesn't store the position")
	await _open(STREET)
	_check((_scene().get_node("Chain") as Chain).is_broken, "loading a chase starts with a broken chain")
	await _until(func() -> bool: return GameState.stage == GameState.STAGE_FREE, 40.0, "the car leaves without a player who stands still")

	GameState.add_item(&"broken_link")
	_write_save("[meta]\nversion=99\n[story]\nstage=\"free\"\n")
	_check(SaveGame.load_into_state() != OK, "a save from a newer version is refused")
	_write_save("[meta]\nversion=1\n[story]\nstage=\"nonsense\"\n")
	_check(SaveGame.load_into_state() != OK, "an unknown stage is refused")
	_check(&"broken_link" in GameState.items, "a refused save leaves the game alone")
	_write_save("[meta]\nversion=1\n[story]\nstage=\"free\"\n[inventory]\nitems=PackedStringArray(\"tennis_ball\", \"no_such_item\")\n")
	_check(SaveGame.load_into_state() == OK and GameState.items == [&"tennis_ball"], "unknown items are dropped")

	await _open(TITLE)
	var title := get_tree().current_scene
	_check(title.get_node("%ContinueButton").visible, "Continue appears when there is a save")
	title.get_node("%NewGameButton").pressed.emit()
	await _seconds(0.2)
	_check(title.get_node("%OverwritePanel").visible, "New game asks before replacing a save")
	title.get_node("%OverwriteNo").pressed.emit()
	_check(SaveGame.has_save() and title.get_node("%Menu").visible, "Cancel keeps the save")


func _test_controls() -> void:
	GameState.reset()
	GameState.stage = GameState.STAGE_FREE
	GameState.player_snapshot = {"position": Vector2(6000.0, 641.0), "facing": 1.0, "stamina": 100.0}
	await _open(STREET)
	var player := _player()

	var tap := await _measure_jump(2)
	var hold := await _measure_jump(40)
	print("  jump: tap %.0f px, hold %.0f px" % [tap, hold])
	_check(hold > 80.0 and tap < hold * 0.6 and tap > 8.0, "holding jump goes higher than tapping")

	var start := player.global_position.x
	Input.action_press("move_right")
	await _seconds(1.0)
	var walked := player.global_position.x - start
	Input.action_press("run")
	start = player.global_position.x
	await _seconds(1.0)
	var ran := player.global_position.x - start
	Input.action_release("run")
	await _seconds(0.3)
	_check(ran > walked * 1.7, "holding run is faster than walking")
	_check(not player.actual_run_movement, "letting go of run stops running")

	Settings.run_toggle = true
	await _press("run")
	await _seconds(0.3)
	_check(player.actual_run_movement, "toggle mode keeps running after one press")
	await _press("run")
	await _seconds(0.3)
	_check(not player.actual_run_movement, "a second press stops it")
	Settings.run_toggle = false
	_release_all()

	# Off a ledge: a late jump works. Shortly before landing: an early jump works.
	player.global_position = Vector2(6000.0, 560.0)
	player.coyote_time_remaining = Player.COYOTE_TIME
	player.velocity = Vector2.ZERO
	await _press("jump")
	_check(player.velocity.y < 0.0, "a late jump still counts")
	await _seconds(1.5)
	player.global_position.y = 632.0
	player.coyote_time_remaining = 0.0
	player.velocity = Vector2(0.0, 100.0)
	await get_tree().physics_frame
	Input.action_press("jump")
	_push("jump", true)
	await _seconds(0.12)
	_check(player.velocity.y < 0.0, "an early jump still counts")
	_release_all()
	_push("jump", false)
	await _seconds(1.5)

	player.global_position = Vector2(100.0, 641.0)
	Input.action_press("move_left")
	await _seconds(2.0)
	_check(player.global_position.x > 0.0 and player.is_on_floor(), "the dog can't leave the street on the left")
	player.global_position = Vector2(11100.0, 641.0)
	Input.action_release("move_left")
	Input.action_press("move_right")
	await _seconds(2.0)
	_check(player.global_position.x < 11200.0 and player.is_on_floor(), "nor on the right")
	_release_all()

	player.global_position = Vector2(10200.0, 641.0)
	var cat: Cat = _scene().get_node("Cat")
	await _press("bark")
	await _seconds(0.1)
	_check(cat.sprite.frame >= 6, "a bark startles the cat")

	await _press("inventory")
	_check(_ui().inventory_menu.visible and get_tree().paused, "the inventory opens and pauses")
	_check(_ui().inventory_menu.item_list.item_count == GameState.items.size(), "it lists what the dog carries")
	await _press("inventory")
	_check(not _ui().inventory_menu.visible and not get_tree().paused, "the same button closes it")

	await _press("pause")
	_ui().pause_menu.settings_button.pressed.emit()
	_ui().settings_panel.effects_slider.value = 0.3
	await _press("pause")
	_check(not _ui().settings_panel.visible and _ui().pause_menu.visible, "back leaves settings, not the pause menu")
	await _press("pause")
	_check(not get_tree().paused, "back again resumes the game")
	Settings.effects_volume = 1.0
	Settings.load_from_disk()
	_check(is_equal_approx(Settings.effects_volume, 0.3), "settings are written to disk")


# --- Helpers -----------------------------------------------------------------

## Empty the scene first, so Godot's leak report at exit means something.
func _shut_down() -> void:
	if _scene() != null:
		_scene().queue_free()
	for voice: AudioStreamPlayer in Sfx.get_children():
		voice.stop()
	await _seconds(1.0)
	# Audio runs in real time even when the game doesn't. Let it let go.
	OS.delay_msec(300)
	await _seconds(0.1)


func _run(direction: String, seconds: float) -> void:
	Input.action_press("run")
	Input.action_press(direction)
	await _seconds(seconds)
	_release_all()


func _measure_jump(hold_frames: int) -> float:
	var player := _player()
	await _until(player.is_on_floor, 3.0, "")
	var floor_y := player.global_position.y
	var top := floor_y
	Input.action_press("jump")
	_push("jump", true)
	for i in 90:
		if i == hold_frames:
			Input.action_release("jump")
			_push("jump", false)
		await get_tree().physics_frame
		top = minf(top, player.global_position.y)
	return floor_y - top


func _press(action: String) -> void:
	Input.action_press(action)
	_push(action, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	_push(action, false)
	await get_tree().physics_frame


func _push(action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	get_tree().root.push_input(event)


func _release_all() -> void:
	for action: String in ["move_left", "move_right", "run", "jump"]:
		Input.action_release(action)


func _open(path: String) -> void:
	SceneLoader.go_to(path)
	await _seconds(1.0)


func _seconds(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _until(condition: Callable, timeout: float, message: String) -> void:
	var time := 0.0
	while time < timeout and not condition.call():
		time += get_physics_process_delta_time()
		await get_tree().physics_frame
	if message != "":
		_check(condition.call(), message)


func _check(is_ok: bool, message: String) -> void:
	if is_ok:
		print("  ok    ", message)
	else:
		_failures += 1
		print("  FAIL  ", message)


func _scene() -> Node:
	return get_tree().current_scene


func _player() -> Player:
	return _scene().get_node_or_null("Player") if _scene() != null else null


func _ui() -> GameUI:
	return _scene().get_node("GameUI")


func _write_save(text: String) -> void:
	FileAccess.open(SaveGame.save_path, FileAccess.WRITE).store_string(text)


func _delete_test_files() -> void:
	for path: String in [SaveGame.save_path, Settings.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
