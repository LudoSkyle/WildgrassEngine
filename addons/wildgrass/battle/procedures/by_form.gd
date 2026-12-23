## What a form changes in a move, read from the `battle` config's
## `form_moves` (Water Shuriken from Ash-Greninja): the user's species and
## form as it looks (transformed into it counts), else its species alone.
extends RefCounted


## A copy of `move` of the `type` its user's form gives it, or `move` itself.
static func typed(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var type := StringName(str(change(battle, user, move).get("type", "")))
	if type.is_empty():
		return move
	var played := move.duplicate() as WgMove
	played.type = type
	return played


## The changes to `move` of `user` (`power`, `blows`, `type`); {} if none.
static func change(battle: WgBattle, user: WgBattler, move: WgMove) -> Dictionary:
	var forms: Dictionary = battle.config.form_moves.get(String(move.id), {})
	var species := String(user.looks_like().species)
	return forms.get("%s/%d" % [species, user.look_form()], forms.get(species, {}))
