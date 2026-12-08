## Huge Power, Toxic Boost and Grass Pelt (feature 33, step 6e), as the
## reference's, with no banner:
## - Huge Power: the holder's Attack × 2;
## - Toxic Boost: its Attack × 1.5 while poisoned (badly too);
## - Grass Pelt: the Defense a move hits × 1.5 on Grassy Terrain
##   (grounded or not), unless the move's user breaks the mold (the
##   reference: always).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func stat_modifier(stat: StringName) -> float:
	match name:
		&"huge_power":
			if stat == &"attack":
				return 2.0
		&"toxic_boost":
			if stat == &"attack" and holder.status in [&"poison", &"toxic"]:
				return 1.5
	return 1.0


func defense_multiplier(
	user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if name != &"grass_pelt" or target != holder or stat != &"defense" or not _grassy():
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user) else 1.5


func _grassy() -> bool:
	var battle := current_battle
	return (
		battle != null
		and battle.terrain != null
		and not battle.terrain.is_dead()
		and battle.terrain.name == &"grassy_terrain"
	)
