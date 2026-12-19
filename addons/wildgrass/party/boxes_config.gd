## The `boxes` config (feature 33, step 4): where the Pokémon the party has
## no room for go. The defaults are the reference's.
class_name WgBoxesConfig
extends WgConfig

## How many boxes, and how many Pokémon a box holds.
@export var count := 15
@export var size := 30
## Each box's name, a label; past them, `wg.box.name` with its `number`.
@export var names: Array[String] = []
## How many wallpapers a box may take; a new game's box *n* starts on *n*.
@export var wallpapers := 16
## A new box when all are full (the reference's); else a Pokémon has
## nowhere to go and a ball is refused (the main games').
@export var grows := true
## A Pokémon stored is fully healed, as the reference's.
@export var heal_stored := true
## A story value that gets the current box's index; empty: none (the
## reference's variable 4).
@export var current_value := ""
## How many battle boxes, a third view of the PC (feature 37), and how many
## Pokémon each holds; none by default (the reference's 16 of 6). Each is
## named `wg.box.battle_name` with its `number`.
@export var battle_boxes := 0
@export var battle_size := 6
## The PC screen's keys (actions of the input map): `switch_view` goes to
## the next view, `switch_mode` to the next way of choosing, `move_marked`
## moves the Pokémon marked to the cursor, `previous_battle` and
## `next_battle` show another battle box, `details` shows or hides the
## details panel; the reference's R2, L2, X, L, R and Y. Empty: none. The
## four the joypad's shoulders and triggers drive by default (feature 44).
@export var actions := {
	"switch_view": "button_r2",
	"switch_mode": "button_l2",
	"move_marked": "",
	"previous_battle": "button_l",
	"next_battle": "button_r",
	"details": "",
}


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if count < 1:
		problems.append("count must be 1 or more, got %d; using 15" % count)
		count = 15
	if size < 1:
		problems.append("size must be 1 or more, got %d; using 30" % size)
		size = 30
	if wallpapers < 1:
		problems.append("wallpapers must be 1 or more, got %d; using 16" % wallpapers)
		wallpapers = 16
	if battle_boxes < 0:
		problems.append("battle_boxes must be 0 or more, got %d; using 0" % battle_boxes)
		battle_boxes = 0
	if battle_size < 1:
		problems.append("battle_size must be 1 or more, got %d; using 6" % battle_size)
		battle_size = 6
	return problems
