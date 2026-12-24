class_name StaminaHud
extends Control

@onready var stamina_bar: ProgressBar = %StaminaBar


func setup(player: Player) -> void:
	player.stamina_changed.connect(_on_player_stamina_changed)
	_on_player_stamina_changed(player.stamina, player.max_stamina)


func _on_player_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current
