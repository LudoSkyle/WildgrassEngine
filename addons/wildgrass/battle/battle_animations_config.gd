## The `battle_animations` config (feature 47): the table linking each move
## to its animations, as the reference's. Each names a file of
## `graphics/animations/`: a sheet (`.png`, played cell by cell, 192 by 192,
## 20 a second), a `WgBattleAnimation` (`.tres`) or a scene whose root is a
## `WgBattleAnimationScene` (`.tscn`). The Studio import fills it; a game
## maker edits it by hand.
class_name WgBattleAnimationsConfig
extends WgConfig

## The keys of a move's row.
const KEYS: Array[String] = ["user", "target", "charge", "sound"]
## The tables beside `moves`, each a file by its name.
const TABLES: Array[StringName] = [&"statuses", &"stats", &"weathers", &"terrains", &"effects"]
## The suffix of a name whose file plays on the player's side instead.
const BACK := "_back"
## A move's categories, as `defaults` names them.
const CATEGORIES: Dictionary[WgMove.Category, String] = {
	WgMove.Category.PHYSICAL: "physical",
	WgMove.Category.SPECIAL: "special",
	WgMove.Category.STATUS: "status",
}

## By move id: `user` (played on the user first), `target` (then on each
## target together), `charge` (a two-turn move's first turn, on the user)
## and `sound` (an effect played as its animation starts), each optional.
## A move with no row plays its default (`defaults`); an empty row (`{}`),
## nothing.
@export var moves: Dictionary = {}
## The row of a move `moves` does not name, by its type and category
## (`fire_special`), else by its category alone (`physical`, `special`,
## `status`); none: the move plays nothing.
@export var defaults: Dictionary = {}
## By status (`poison`, `toxic`, `burn`, `paralysis`, `sleep`, `freeze`,
## `confusion`, `attract`): the file played on the Pokémon as it gets it,
## and as it suffers it each turn.
@export var statuses: Dictionary = {}
## `rise` and `fall`: played on a Pokémon once a stat of it changes.
@export var stats: Dictionary = {}
## By weather (`rain`, `sunny`, `sandstorm`, `hail`, `snow`, `fog`, `hardsun`,
## `hardrain`, `strong_winds`): played as it starts and at each turn's end
## while it lasts.
@export var weathers: Dictionary = {}
## By terrain (`electric_terrain`…): played as it starts; a picture
## (`.png`) is its veil instead, fading out at `none`, as it ends.
@export var terrains: Dictionary = {}
## `flinch` (on the Pokémon that flinched), `strong_winds` and `snow` (each
## turn's end while they last), `shiny` (on a shiny Pokémon as it comes in, the
## battle not waiting for it), `berserk_gene` (on the holder it confuses),
## `sand_spit` (on the holder of Sand Spit, its sandstorm started).
@export var effects: Dictionary = {}


## The file of move `id`'s `part` (`user`, `target`, `charge`, `sound`), ""
## if none: its row's, whole, else its default's by the type and category
## of `move`, its data (null: no default).
func file_of(id: StringName, part: String, move: WgMove = null) -> String:
	var row: Variant = moves.get(String(id))
	if row == null and move != null:
		var category := CATEGORIES[move.category]
		row = defaults.get("%s_%s" % [move.type, category], defaults.get(category))
	return str((row as Dictionary).get(part, "")) if row is Dictionary else ""


## The file of `what` in `table` (`statuses`…), "" if none: its `_back`
## file first for the player's side (`back`), when named.
func file_for(table: StringName, what: StringName, back := false) -> String:
	if not table in TABLES:
		return ""
	var rows: Dictionary = get(table)
	if back and rows.has(String(what) + BACK):
		return str(rows[String(what) + BACK])
	return str(rows.get(String(what), ""))


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for table in TABLES:
		var rows: Dictionary = get(table)
		for key: Variant in rows.keys():
			if not rows[key] is String:
				problems.append("%s.%s must name a file; left out" % [table, key])
				rows.erase(key)
	_validate_rows("moves", moves, problems)
	_validate_rows("defaults", defaults, problems)
	for key: Variant in defaults.keys():
		var words := str(key).split("_")
		if not words[-1] in CATEGORIES.values():
			problems.append("defaults.%s: ends with no category (%s)" % [key, _categories()])
	return problems


static func _categories() -> String:
	return ", ".join(CATEGORIES.values())


## The `rows` of `table` that are not objects left out, their unknown keys
## told.
static func _validate_rows(table: String, rows: Dictionary, problems: PackedStringArray) -> void:
	for id: Variant in rows.keys():
		var row: Variant = rows[id]
		if not row is Dictionary:
			problems.append("%s.%s must be an object; left out" % [table, id])
			rows.erase(id)
			continue
		for key: Variant in (row as Dictionary).keys():
			if not str(key) in KEYS:
				problems.append("%s.%s: unknown key '%s'" % [table, id, key])
