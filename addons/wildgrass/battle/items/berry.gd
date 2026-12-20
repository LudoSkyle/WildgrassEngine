## What every held berry shares (feature 33's items), as the reference's:
## a foe with Unnerve or As One on the field keeps it uneaten by its own
## rule; Pluck, Bug Bite and Fling eat it all the same.
extends WgItemEffect

## The foes' abilities keeping a berry uneaten, as the reference's.
const UNNERVING: Array[StringName] = [&"unnerve", &"as_one"]


## True if a foe of its holder standing on the field has Unnerve or As
## One.
func is_unnerved(battle: WgBattle) -> bool:
	for foe in battle.foes_of(holder):
		if foe.ability in UNNERVING:
			return true
	return false


## Its holder ate `berry` with no use of the item's (`eat()` of
## `battle_items.gd` gives one, then this): it counts as eaten (Belch),
## its effects told (`on_berry_eaten`: Cheek Pouch).
func tell_eaten(battle: WgBattle, berry: WgItem) -> void:
	holder.ate_berry = true
	for effect in battle.each_effects([holder]):
		effect.on_berry_eaten(battle, holder, berry)
