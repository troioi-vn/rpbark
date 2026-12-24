extends Node

## Turns "{jump} Jump" into "[Space] Jump" or "[A] Jump", depending on which
## device the player touched last.

signal device_changed

const KEYBOARD := {
	"move": "[←] [→]", "run": "[Shift]", "jump": "[Space]", "interact": "[E]",
	"bark": "[B]", "inventory": "[I]", "pause": "[Esc]",
}
const GAMEPAD := {
	"move": "[Left stick]", "run": "[X]", "jump": "[A]", "interact": "[Y]",
	"bark": "[B]", "inventory": "[Back]", "pause": "[Start]",
}
const STICK_NOISE := 0.4

var using_gamepad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_set_gamepad(false)
	elif event is InputEventJoypadButton:
		_set_gamepad(true)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > STICK_NOISE:
		_set_gamepad(true)


func fill(text_key: String) -> String:
	return tr(text_key).format(GAMEPAD if using_gamepad else KEYBOARD)


func _set_gamepad(value: bool) -> void:
	if using_gamepad == value:
		return

	using_gamepad = value
	device_changed.emit()
