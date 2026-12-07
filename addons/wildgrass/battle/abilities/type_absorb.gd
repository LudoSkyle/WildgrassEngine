## Water Absorb, Volt Absorb (feature 33, step 6c) and Dry Skin's Water
## (step 6d, `dry_skin.gd`), as the reference's:
## a move of its type from another, status moves too, doesn't reach the
## holder: its banner, then 1/4 of its max HP back, "{pokemon}'s HP was
## restored." or "{pokemon}'s HP is full!". Unless the move's user breaks
## the mold.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The type each takes.
const TYPES: Dictionary[StringName, StringName] = {
	&"water_absorb": &"water",
	&"volt_absorb": &"electric",
	&"dry_skin": &"water",
}


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user == holder or move.type != TYPES.get(name, &""):
		return false
	if _BattleAbilities.breaks_the_mold(battle, user):
		return false
	show_banner(battle)
	@warning_ignore("integer_division")
	if _BattleHealth.heal(battle, holder, holder.max_hp / 4) == 0:
		battle.say("wg.battle.hp_full", {"pokemon": holder.name()}, holder)
	return true
