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

## By move id: `user` (played on the user first), `target` (then on each
## target together), `charge` (a two-turn move's first turn, on the user)
## and `sound` (an effect played as its animation starts), each optional.
## A move with no row plays nothing.
@export var moves: Dictionary = {}
## By status (`poison`, `toxic`, `burn`, `paralysis`, `sleep`, `freeze`,
## `confusion`, `attract`): the file played on the Pokémon as it gets it,
## and as it suffers it each turn.
@export var statuses: Dictionary = {}
## `rise` and `fall`: played on a Pokémon once a stat of it changes.
@export var stats: Dictionary = {}
## By weather (`rain`, `sunny`, `sandstorm`, `hail`, `fog`, `hardsun`,
## `hardrain`, `strong_winds`): played as it starts and at each turn's end
## while it lasts.
@export var weathers: Dictionary = {}
## By terrain (`electric_terrain`…): played as it starts; a picture
## (`.png`) is its veil instead, fading out at `none`, as it ends.
@export var terrains: Dictionary = {}
## `flinch` (on the Pokémon that flinched), `strong_winds` (each turn's
## end while they blow); `berserk_gene`, `sand_spit` and `snow` are read
## for the day the engine has them.
@export var effects: Dictionary = {}


## The file of `move`'s `part` (`user`, `target`, `charge`), "" if none.
func file_of(move: StringName, part: String) -> String:
	var row: Variant = moves.get(String(move))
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
	for move: Variant in moves.keys():
		var row: Variant = moves[move]
		if not row is Dictionary:
			problems.append("moves.%s must be an object; left out" % move)
			moves.erase(move)
			continue
		for key: Variant in (row as Dictionary).keys():
			if not str(key) in KEYS:
				problems.append("moves.%s: unknown key '%s'" % [move, key])
	return problems
