extends Node

## One-shot sounds that don't need a place in the world: Sfx.play(&"bark").
## A sound with several files picks one at random.

const SOUNDS: Dictionary[StringName, Array] = {
	&"bark": [
		preload("res://assets/audio/bark_1.wav"),
		preload("res://assets/audio/bark_2.wav"),
		preload("res://assets/audio/bark_3.wav"),
	],
	&"meow": [preload("res://assets/audio/meow.ogg")],
	&"step": [
		preload("res://assets/audio/step_1.ogg"),
		preload("res://assets/audio/step_2.ogg"),
		preload("res://assets/audio/step_3.ogg"),
	],
	&"chain_rattle": [preload("res://assets/audio/chain_rattle.ogg")],
	&"chain_yank": [preload("res://assets/audio/chain_yank.ogg")],
	&"chain_break": [preload("res://assets/audio/chain_break.ogg")],
	&"car_door": [preload("res://assets/audio/car_door.ogg")],
	&"engine_start": [preload("res://assets/audio/engine_start.wav")],
	&"text_blip": [preload("res://assets/audio/text_blip.ogg")],
	&"ui_move": [preload("res://assets/audio/ui_move.ogg")],
	&"ui_confirm": [preload("res://assets/audio/ui_confirm.ogg")],
	&"ui_open": [preload("res://assets/audio/ui_open.ogg")],
	&"ui_close": [preload("res://assets/audio/ui_close.ogg")],
}
const VOICE_COUNT := 12

var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"Effects"
		add_child(voice)
		_voices.append(voice)


func play(sound: StringName, volume_db := 0.0, pitch := 1.0, pitch_spread := 0.0) -> void:
	if not SOUNDS.has(sound):
		push_warning("Unknown sound: %s" % sound)
		return

	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICE_COUNT
	voice.stream = SOUNDS[sound].pick_random()
	voice.volume_db = volume_db
	voice.pitch_scale = pitch + randf_range(-pitch_spread, pitch_spread)
	voice.play()
