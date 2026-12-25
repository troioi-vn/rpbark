extends Node

## What the story remembers: the current chapter, flags, and the inventory.
## Runtime only. SaveGame writes it to disk and reads it back.

signal item_added(item: ItemData)

## The dog is on the chain.
const STAGE_OPENING := &"opening"
## The chain is broken and the car is still within reach.
const STAGE_CHASE := &"chase"
## The car is gone. The dog can roam.
const STAGE_FREE := &"free"
const STAGES: Array[StringName] = [STAGE_OPENING, STAGE_CHASE, STAGE_FREE]

const FLAG_MET_CAT := &"met_cat"

const STARTER_ITEMS: Array[StringName] = [&"tennis_ball", &"old_collar_tag", &"street_snack"]

var stage := STAGE_OPENING
var flags: Dictionary[StringName, bool] = {}
var items: Array[StringName] = []
## Where to put the player after loading. Empty means "use the scene's own start".
var player_snapshot: Dictionary = {}


func _ready() -> void:
	reset()


func reset() -> void:
	stage = STAGE_OPENING
	flags.clear()
	items = STARTER_ITEMS.duplicate()
	player_snapshot = {}


func set_flag(flag: StringName) -> void:
	flags[flag] = true


func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)


func add_item(id: StringName) -> void:
	var item := get_item(id)
	if item == null or id in items:
		return

	items.append(id)
	item_added.emit(item)


func get_item(id: StringName) -> ItemData:
	var path := "res://data/items/%s.tres" % id
	if not ResourceLoader.exists(path):
		return null

	return load(path) as ItemData
