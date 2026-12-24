class_name SettingsPanel
extends Control

## Used by both the title screen and the pause menu. Changes apply at once.

signal closed

@onready var master_slider: HSlider = %MasterSlider
@onready var effects_slider: HSlider = %EffectsSlider
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var run_toggle_check: CheckButton = %RunToggleCheck
@onready var back_button: Button = %BackButton


func _ready() -> void:
	hide()
	master_slider.value_changed.connect(_on_master_changed)
	effects_slider.value_changed.connect(_on_effects_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	run_toggle_check.toggled.connect(_on_run_toggle_toggled)
	back_button.pressed.connect(close)


func open() -> void:
	Settings.fullscreen = Settings.is_window_fullscreen()
	master_slider.set_value_no_signal(Settings.master_volume)
	effects_slider.set_value_no_signal(Settings.effects_volume)
	fullscreen_check.set_pressed_no_signal(Settings.fullscreen)
	run_toggle_check.set_pressed_no_signal(Settings.run_toggle)
	show()
	master_slider.grab_focus()


func close() -> void:
	Settings.save_to_disk()
	hide()
	closed.emit()


func _on_master_changed(value: float) -> void:
	Settings.master_volume = value
	Settings.apply()
	Sfx.play(&"ui_move", -6.0)


func _on_effects_changed(value: float) -> void:
	Settings.effects_volume = value
	Settings.apply()
	Sfx.play(&"ui_move", -6.0)


func _on_fullscreen_toggled(value: bool) -> void:
	Settings.fullscreen = value
	Settings.apply()


func _on_run_toggle_toggled(value: bool) -> void:
	Settings.run_toggle = value
