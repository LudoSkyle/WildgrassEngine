## Transform and Imposter's copy (feature 33, design 39), as the
## reference's: who can be copied, the copy with its picture and words, and
## the Pokémon's own self back.
extends RefCounted

const _Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")


## True if `copied` can be copied by Transform: no doll (Substitute) on
## it, Infiltrator or not, as the reference's.
static func can_copy(copied: WgBattler) -> bool:
	return copied.effect(&"substitute") == null


## `user` becomes a copy of `target` (`transform_into()` of `battler.gd`):
## its picture changes, then "{pokemon} transformed into {target}!" by
## both Pokémon's sides (19:644-650).
static func copy(battle: WgBattle, user: WgBattler, target: WgBattler) -> void:
	user.transform_into(target)
	battle.events.append(look(user))
	battle.say(
		WgMoveProcedure.at_target("wg.battle.transformed", target),
		{"pokemon": user.name(), "target": target.name()},
		user
	)


## `battler` leaving the field has its slot Mimic took back (`unmimic()`
## of `battler.gd`) and its stats set in the battle gone (`clear_basis()`:
## Power Split); transformed, its own self back (`untransform()`), and its
## illusion gone (`battle_illusion.gd`), its own picture kept for its next
## time out; unsaid.
static func revert(battle: WgBattle, battler: WgBattler) -> void:
	battler.unmimic()
	battler.clear_basis()
	if not battler.is_transformed() and battler.illusion == null:
		return
	battler.illusion = null
	battler.untransform()
	battle.events.append(look(battler))


## A `form` event showing the picture `battler` has now, read as it is
## made, not as it is shown: its doll's if one stands in its place
## (Substitute: `what` `substitute`).
static func look(battler: WgBattler) -> WgBattleEvent:
	var event := WgBattleEvent.of(&"form", battler)
	event.values = battler.look_values()
	var doll := battler.effect(&"substitute") as _Substitute
	if doll != null and not doll.own_shown:
		event.what = &"substitute"
	return event
