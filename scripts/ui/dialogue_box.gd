class_name DialogueBox
extends Control

## Plays a DialogueData: `await box.play(dialogue)`. The first press finishes the
## typing, the next one moves on.

signal _advanced

const CHARACTERS_PER_SECOND := 32.0
const BLIP_EVERY := 2

var is_open := false
var _typed := 0.0

@onready var speaker_label: Label = %SpeakerLabel
@onready var text_label: Label = %TextLabel
@onready var continue_label: Label = %ContinueLabel
@onready var left_portrait: TextureRect = %LeftPortrait
@onready var right_portrait: TextureRect = %RightPortrait


func _ready() -> void:
	# The rest of the UI runs while paused. Dialogue must wait like the game does.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	hide()


func play(dialogue: DialogueData) -> void:
	is_open = true
	for line in dialogue.lines:
		_show_line(line)
		await _advanced
	is_open = false
	hide()


func _process(delta: float) -> void:
	if not is_open or _is_typed_out():
		return

	var before := text_label.visible_characters
	_typed += CHARACTERS_PER_SECOND * delta
	text_label.visible_characters = mini(int(_typed), text_label.get_total_character_count())
	continue_label.visible = _is_typed_out()

	if text_label.visible_characters != before and text_label.visible_characters % BLIP_EVERY == 1:
		Sfx.play(&"text_blip", -14.0, 1.0, 0.08)


func _input(event: InputEvent) -> void:
	if not is_open or event.is_echo():
		return

	if not (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("jump")):
		return

	get_viewport().set_input_as_handled()
	if _is_typed_out():
		_advanced.emit()
	else:
		text_label.visible_characters = text_label.get_total_character_count()
		continue_label.show()


func _show_line(line: DialogueLine) -> void:
	speaker_label.text = line.speaker_key
	speaker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if line.portrait_on_right else HORIZONTAL_ALIGNMENT_LEFT
	text_label.text = tr(line.text_key)
	text_label.horizontal_alignment = speaker_label.horizontal_alignment
	text_label.visible_characters = 0
	continue_label.text = InputPrompts.fill("{interact}")
	continue_label.hide()
	_typed = 0.0

	left_portrait.texture = null if line.portrait_on_right else line.portrait
	right_portrait.texture = line.portrait if line.portrait_on_right else null
	left_portrait.visible = left_portrait.texture != null
	right_portrait.visible = right_portrait.texture != null
	show()


func _is_typed_out() -> bool:
	return text_label.visible_characters >= text_label.get_total_character_count()
