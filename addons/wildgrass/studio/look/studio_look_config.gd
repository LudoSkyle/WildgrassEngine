## The `look` config (feature 27): what Studio's screens are drawn with.
## Written by the maps importer for a game made from a Studio project;
## given by the Studio layer for a Studio project.
class_name WgStudioLookConfig
extends WgConfig

## Where the fonts, the windowskins and the interface pictures are.
@export var fonts_folder := "res://fonts/"
@export var skins_folder := "res://graphics/windowskins/"
@export var interface_folder := "res://graphics/interface/"
## Font ids (as text) -> `{file, size, line}`: Studio's `texts_config.json`.
@export var fonts: Dictionary = {"0": {"file": "PokemonDS.ttf", "size": 13, "line": 16}}
## Builder name -> `[x, y, width, height, left, top(, right, bottom)]`:
## how a windowskin is cut; `message_box` for a skin named `m_…`, else
## `generic`.
@export
var builders: Dictionary = {"generic": [16, 16, 8, 8, 16, 8], "message_box": [14, 7, 8, 8, 16, 8]}
## The frames the player may pick: `[{skin, name}]`, the first the default.
@export var frames: Array = [{"skin": "message", "name": "X/Y"}]
## A frame's skin -> its message kit (`studio_message_kit.gd`): what its box,
## name plate, choices, selector, arrow and item window are drawn with. A
## frame without one is drawn as Studio's.
@export var message_kits: Dictionary = {}
## The message box's lines and its spacing from the screen's edges.
@export var message_lines := 2
@export var border := 2
## A message's text color and its shadow (Studio's color 0).
@export var text_color := Color("101821")
@export var shadow_color := Color("d0d0c8")
## Whether a battle's background comes with its platforms, the pictures
## `ground_<name>` and `ground_<name>_back` beside `back_<name>`, under the
## foe's Pokémon and the player's; and how far each is from its place, in
## game pixels.
@export var battle_platforms := false
@export var foe_platform_shift := Vector2.ZERO
@export var player_platform_shift := Vector2.ZERO
## The pause menu's icons: an entry's row in `menu_icons.png`; an entry
## without one shows none. The Bag's row when a girl is played.
@export var menu_icons: Dictionary = {
	"pokedex": 0, "pokemon": 1, "bag": 2, "trainer_card": 3, "options": 4, "save": 5, "exit": 6
}
@export var menu_girl_bag := 7
## The bag's pockets: a pocket's cell, from 0, in `bag/pockets_active.png` and
## `bag/pockets_inactive.png`, and its drawing in `bag/bag.png` and
## `bag/bag_girl.png`. A pocket not named shows Studio's own, one of the
## game's the items'. Studio's sheets hold eight, 0 to 7; a game adds cells of
## the same size after them, 20 wide in the pockets', 58 high in the bags'.
@export var pocket_icons: Dictionary = {}
## A type's row in the types' sheet (`types_<language>.png`, 14 high a
## row), as Studio numbers its types; row 0 is empty.
@export var type_rows: Dictionary = {
	"normal": 1,
	"fire": 2,
	"water": 3,
	"electric": 4,
	"grass": 5,
	"ice": 6,
	"fighting": 7,
	"poison": 8,
	"ground": 9,
	"flying": 10,
	"psychic": 11,
	"bug": 12,
	"rock": 13,
	"ghost": 14,
	"dragon": 15,
	"steel": 16,
	"dark": 17,
	"fairy": 18,
}

## What was built from this look, kept for the game (`studio_look.gd`):
## fonts and pictures by file, themes by the fields they are made of.
var built: Dictionary = {}


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for skin_name: Variant in message_kits.keys():
		if not message_kits[skin_name] is Dictionary:
			problems.append("message_kits: %s is no object; left out" % skin_name)
			message_kits.erase(skin_name)
	return problems
