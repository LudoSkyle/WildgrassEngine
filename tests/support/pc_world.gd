## A world for what the PC asks (`Wildgrass.pc.open()`) and the bag screen's
## modes of the PC: the bag screen's, its items kept at the PC, the sounds
## played recorded.
extends "res://tests/support/bag_screen_world.gd"

const BoxesWorld := preload("res://tests/support/boxes_screen_world.gd")

var sounds: BoxesWorld.Sounds
## True once the player left the PC `turn_on()` opened.
var is_left := false


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	(
		sandbox
		. write_json(
			"config/bag.json",
			{
				"pockets":
				[
					{"id": "medicine", "name": "Medicine"},
					{"id": "key_items", "name": "Key Items", "reveal": true},
					{"id": "berries", "name": "Berries"},
				]
			}
		)
	)
	pc.config().item_storage = true
	sounds = BoxesWorld.Sounds.new(paths, logger, config, species, root)
	services.audio = sounds
	pc.menu.audio = sounds


## Turns the PC on, not waiting for the player to leave it.
func turn_on() -> void:
	is_left = false
	await pc.open()
	is_left = true


## What is asked or said now, and its choices, written at once.
func asked() -> Array:
	write()
	return [box_text(), choices()]


## Takes the choice `text`, from wherever the cursor is.
func take(text: String) -> void:
	write()
	var at := choices().find(text)
	_suite.assert_int(at).is_greater_equal(0)
	while dialogue.box._selected != at:
		press("ui_down")
	press("ui_accept")


## Cancels what is asked now, once written.
func cancel() -> void:
	write()
	press("ui_cancel")


## The bag's screen open now, null if another is.
func bag_screen() -> WgBagScreen:
	return screens.top() as WgBagScreen


## The PC's sounds played.
func pc_sounds() -> Array[StringName]:
	return sounds.played.filter(
		func(role: StringName) -> bool: return role in [&"pc_on", &"pc_off"]
	)


func settle() -> void:
	for _frame in 3:
		await _suite.get_tree().process_frame
