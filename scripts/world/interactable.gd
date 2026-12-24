class_name Interactable
extends Area2D

## Something the dog can use when it stands close. Add a CollisionShape2D child,
## then connect `interacted`.

signal interacted(player: Player)

@export var prompt_key := "PROMPT_TALK"
@export var prompt_offset := Vector2(0.0, -110.0)

var _label := Label.new()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	InputPrompts.device_changed.connect(_refresh_text)

	_label.theme_type_variation = &"PromptLabel"
	_label.z_index = 30
	_label.hide()
	add_child(_label)
	_refresh_text()


func interact(player: Player) -> void:
	interacted.emit(player)


func set_prompt_visible(value: bool) -> void:
	_label.visible = value


func _refresh_text() -> void:
	_label.text = InputPrompts.fill(prompt_key)
	_label.reset_size()
	_label.position = prompt_offset - Vector2(_label.get_minimum_size().x * 0.5, 0.0)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).add_interactable(self)


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		(body as Player).remove_interactable(self)
