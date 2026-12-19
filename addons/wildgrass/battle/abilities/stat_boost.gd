## Huge Power, Toxic Boost and Grass Pelt (feature 33, step 6e), as the
## reference's, with no banner:
## - Huge Power and Pure Power (design 41, batch 35): the holder's
##   Attack × 2;
## - Toxic Boost: its Attack × 1.5 while poisoned (badly too);
## - Grass Pelt: the Defense a move hits × 1.5 on Grassy Terrain
##   (grounded or not), unless the move's user breaks the mold (the
##   reference: always);
## - Fur Coat (batch 35): the Defense a move hits × 2, unless the move's
##   user breaks the mold;
## - Flare Boost (batch 35): the Special Attack of its special moves × 1.5
##   while burned.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func stat_modifier(stat: StringName) -> float:
	match name:
		&"huge_power", &"pure_power":
			if stat == &"attack":
				return 2.0
		&"toxic_boost":
			if stat == &"attack" and holder.status in [&"poison", &"toxic"]:
				return 1.5
	return 1.0


func defense_multiplier(
	user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if target != holder or stat != &"defense":
		return 1.0
	var factor := 1.0
	match name:
		&"grass_pelt":
			if _grassy():
				factor = 1.5
		&"fur_coat":
			factor = 2.0
	if factor == 1.0 or _BattleAbilities.breaks_the_mold(current_battle, user):
		return 1.0
	return factor


func attack_multiplier(
	user: WgBattler, _target: WgBattler, move: WgMove, _stat: StringName
) -> float:
	if (
		name == &"flare_boost"
		and user == holder
		and move.category == WgMove.Category.SPECIAL
		and holder.status == &"burn"
	):
		return 1.5
	return 1.0


func _grassy() -> bool:
	var battle := current_battle
	return (
		battle != null
		and battle.terrain != null
		and not battle.terrain.is_dead()
		and battle.terrain.name == &"grassy_terrain"
	)
