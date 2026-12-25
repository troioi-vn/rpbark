class_name GameUI
extends CanvasLayer

## Everything drawn over the game: HUD, hints, dialogue and menus. A level adds
## this scene and calls setup(player).

const TOAST_TIME := 2.0

var player: Player
var _hint_key := ""
var _toasts: Array[String] = []
var _is_showing_toast := false

@onready var stamina_hud: StaminaHud = %StaminaHud
@onready var hint_label: Label = %HintLabel
@onready var toast_label: Label = %ToastLabel
@onready var dialogue_box: DialogueBox = %DialogueBox
@onready var inventory_menu: InventoryMenu = %InventoryMenu
@onready var pause_menu: PauseMenu = %PauseMenu
@onready var settings_panel: SettingsPanel = %SettingsPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hint_label.hide()
	toast_label.hide()
	InputPrompts.device_changed.connect(_refresh_hint)
	GameState.item_added.connect(_on_item_added)
	inventory_menu.close_requested.connect(_close_inventory)
	pause_menu.continue_requested.connect(_close_pause_menu)
	pause_menu.settings_requested.connect(_open_settings)
	settings_panel.closed.connect(pause_menu.focus_settings)


func setup(new_player: Player) -> void:
	player = new_player
	stamina_hud.setup(player)
	pause_menu.player = player


func _input(event: InputEvent) -> void:
	if event.is_echo():
		return

	var is_back := event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")

	if settings_panel.visible:
		if is_back:
			settings_panel.close()
		else:
			return
	elif pause_menu.visible:
		if is_back:
			_close_pause_menu()
		else:
			return
	elif inventory_menu.visible:
		if is_back or event.is_action_pressed("inventory"):
			_close_inventory()
		else:
			return
	elif event.is_action_pressed("pause"):
		_open_pause_menu()
	elif event.is_action_pressed("inventory") and not dialogue_box.is_open:
		_open_inventory()
	else:
		return

	get_viewport().set_input_as_handled()


## Shows a hint until hide_hint(). The text follows the device in use.
func show_hint(text_key: String) -> void:
	_hint_key = text_key
	_refresh_hint()
	hint_label.show()


func hide_hint() -> void:
	hint_label.hide()


func show_toast(text: String) -> void:
	_toasts.append(text)
	if not _is_showing_toast:
		_run_toasts()


func autosave() -> void:
	var is_saved := SaveGame.save(player) == OK
	show_toast(tr("TOAST_AUTOSAVE") if is_saved else tr("PAUSE_SAVE_FAILED"))


func play_dialogue(dialogue: DialogueData) -> void:
	player.set_controls_enabled(false)
	await dialogue_box.play(dialogue)
	player.set_controls_enabled(true)


func _run_toasts() -> void:
	_is_showing_toast = true
	while not _toasts.is_empty():
		toast_label.text = _toasts.pop_front()
		toast_label.show()
		var tween := create_tween()
		tween.tween_interval(TOAST_TIME)
		await tween.finished
	toast_label.hide()
	_is_showing_toast = false


func _refresh_hint() -> void:
	hint_label.text = InputPrompts.fill(_hint_key)


func _on_item_added(item: ItemData) -> void:
	show_toast(tr("TOAST_ITEM").format({"item": tr(item.name_key)}))


func _open_pause_menu() -> void:
	get_tree().paused = true
	Sfx.play(&"ui_open", -8.0)
	pause_menu.open()


func _close_pause_menu() -> void:
	pause_menu.hide()
	_resume()


func _open_inventory() -> void:
	get_tree().paused = true
	Sfx.play(&"ui_open", -8.0)
	inventory_menu.open()


func _close_inventory() -> void:
	inventory_menu.hide()
	_resume()


func _open_settings() -> void:
	settings_panel.open()


func _resume() -> void:
	Sfx.play(&"ui_close", -8.0)
	get_tree().paused = false
