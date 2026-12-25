class_name PauseMenu
extends Control

signal continue_requested
signal settings_requested

const STREET_SCENE := "res://scenes/street.tscn"
const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"

var player: Player

@onready var continue_button: Button = %ContinueButton
@onready var save_button: Button = %SaveButton
@onready var load_button: Button = %LoadButton
@onready var settings_button: Button = %SettingsButton
@onready var title_button: Button = %TitleButton
@onready var status_label: Label = %StatusLabel
@onready var controls_label: Label = %ControlsLabel


func _ready() -> void:
	hide()
	continue_button.pressed.connect(continue_requested.emit)
	save_button.pressed.connect(_save_game)
	load_button.pressed.connect(_load_game)
	settings_button.pressed.connect(settings_requested.emit)
	title_button.pressed.connect(SceneLoader.go_to.bind(TITLE_SCENE))
	InputPrompts.device_changed.connect(_refresh_controls)
	_refresh_controls()


func open() -> void:
	status_label.text = ""
	load_button.disabled = not SaveGame.has_save()
	show()
	continue_button.grab_focus()


func focus_settings() -> void:
	settings_button.grab_focus()


func _save_game() -> void:
	if SaveGame.save(player) != OK:
		status_label.text = "PAUSE_SAVE_FAILED"
		return

	Sfx.play(&"ui_confirm", -8.0)
	load_button.disabled = false
	status_label.text = "PAUSE_SAVED_CHECKPOINT" if SaveGame.is_checkpoint_only() else "PAUSE_SAVED"


func _load_game() -> void:
	if SaveGame.load_into_state() != OK:
		status_label.text = "TITLE_LOAD_FAILED"
		return

	# Rebuild the level instead of patching it, so nothing from now leaks into then.
	SceneLoader.go_to(STREET_SCENE)


func _refresh_controls() -> void:
	controls_label.text = InputPrompts.fill("PAUSE_CONTROLS")
