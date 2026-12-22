## What a form changes in a move, read from the `battle` config's
## `form_moves` (Water Shuriken from Ash-Greninja): the user's species and
## form as it looks (transformed into it counts), else its species alone.
extends RefCounted


## The changes to `move` of `user` (`power`, `blows`); {} if none.
static func change(battle: WgBattle, user: WgBattler, move: WgMove) -> Dictionary:
	var forms: Dictionary = battle.config.form_moves.get(String(move.id), {})
	var species := String(user.looks_like().species)
	return forms.get("%s/%d" % [species, user.look_form()], forms.get(species, {}))
