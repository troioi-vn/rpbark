extends Control

const STREET_SCENE := "res://scenes/street.tscn"
const SCROLL_SPEED := 14.0

@onready var background: ParallaxBackground = $StreetBackground
@onready var menu: Control = %Menu
@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var status_label: Label = %StatusLabel
@onready var overwrite_panel: Control = %OverwritePanel
@onready var overwrite_yes: Button = %OverwriteYes
@onready var overwrite_no: Button = %OverwriteNo
@onready var settings_panel: SettingsPanel = %SettingsPanel


func _ready() -> void:
	overwrite_panel.hide()
	continue_button.visible = SaveGame.has_save()
	continue_button.pressed.connect(_continue_game)
	new_game_button.pressed.connect(_on_new_game_pressed)
	settings_button.pressed.connect(_open_settings)
	quit_button.pressed.connect(get_tree().quit)
	overwrite_yes.pressed.connect(_start_new_game)
	overwrite_no.pressed.connect(_close_overwrite_panel)
	settings_panel.closed.connect(_on_settings_closed)

	if continue_button.visible:
		continue_button.grab_focus()
	else:
		new_game_button.grab_focus()


func _process(delta: float) -> void:
	background.scroll_offset.x -= SCROLL_SPEED * delta


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return

	if settings_panel.visible:
		settings_panel.close()
	elif overwrite_panel.visible:
		_close_overwrite_panel()
	else:
		return
	get_viewport().set_input_as_handled()


func _continue_game() -> void:
	if SaveGame.load_into_state() != OK:
		status_label.text = "TITLE_LOAD_FAILED"
		return

	SceneLoader.go_to(STREET_SCENE)


func _open_settings() -> void:
	menu.hide()
	settings_panel.open()


func _on_settings_closed() -> void:
	menu.show()
	settings_button.grab_focus()


func _on_new_game_pressed() -> void:
	if not SaveGame.has_save():
		_start_new_game()
		return

	menu.hide()
	overwrite_panel.show()
	overwrite_no.grab_focus()


func _close_overwrite_panel() -> void:
	overwrite_panel.hide()
	menu.show()
	new_game_button.grab_focus()


## The old save stays on disk until the first autosave of the new game.
func _start_new_game() -> void:
	GameState.reset()
	SceneLoader.go_to(STREET_SCENE)
