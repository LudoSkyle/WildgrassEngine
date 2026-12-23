## Queenly Majesty and Dazzling (design 41, batch 32), as the reference's:
## a move of priority 1 or more (as its user's effects make it) that
## Protect would stop, on its holder, is kept off, unless its user breaks
## the mold: its banner, then "{pokemon} cannot use {move}!". It does not
## reach allies; its holder's own such move on an ally is kept off too.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target.side != holder.side or not &"protectable" in move.flags:
		return false
	if _BattleField.priority_of(battle, user, move) < 1:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	battle.say("wg.battle.cannot_use", {"pokemon": user.name(), "move": move.name}, user)
	return true
