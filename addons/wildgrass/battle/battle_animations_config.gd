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

## By move id: `user` (played on the user first), `target` (then on each
## target together), `charge` (a two-turn move's first turn, on the user)
## and `sound` (an effect played as its animation starts), each optional.
## A move with no row plays nothing.
@export var moves: Dictionary = {}


## The file of `move`'s `part` (`user`, `target`, `charge`), "" if none.
func file_of(move: StringName, part: String) -> String:
	var row: Variant = moves.get(String(move))
	return str((row as Dictionary).get(part, "")) if row is Dictionary else ""


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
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
