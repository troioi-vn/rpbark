class_name InventoryMenu
extends Control

signal close_requested

@onready var close_button: Button = %CloseButton
@onready var item_list: ItemList = %ItemList
@onready var description_label: Label = %DescriptionLabel
@onready var empty_label: Label = %EmptyLabel


func _ready() -> void:
	hide()
	close_button.pressed.connect(close_requested.emit)
	item_list.item_selected.connect(_show_description)


func open() -> void:
	_refresh_items()
	show()
	if item_list.item_count > 0:
		item_list.grab_focus()
		item_list.select(0)
		_show_description(0)
	else:
		close_button.grab_focus()


func _refresh_items() -> void:
	item_list.clear()
	for id in GameState.items:
		var item := GameState.get_item(id)
		item_list.add_item(tr(item.name_key), item.icon)

	var is_empty := item_list.item_count == 0
	empty_label.visible = is_empty
	item_list.visible = not is_empty
	description_label.visible = not is_empty


func _show_description(index: int) -> void:
	description_label.text = tr(GameState.get_item(GameState.items[index]).description_key)
