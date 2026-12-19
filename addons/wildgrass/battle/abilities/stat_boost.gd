## Huge Power, Toxic Boost and Grass Pelt (feature 33, step 6e), as the
## reference's, with no banner:
## - Huge Power: the holder's Attack × 2;
## - Toxic Boost: its Attack × 1.5 while poisoned (badly too);
## - Grass Pelt: the Defense a move hits × 1.5 on Grassy Terrain
##   (grounded or not), unless the move's user breaks the mold (the
##   reference: always);
## - Quick Feet (design 41, batch 34): its Speed × 1.5 with a major status
##   (paralysis then slows it no more: `effects/paralysis.gd`);
## - Surge Surfer (batch 34): its Speed × 2 on Electric Terrain (grounded
##   or not).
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
		&"quick_feet":
			if stat == &"speed" and not holder.status.is_empty():
				return 1.5
		&"surge_surfer":
			if stat == &"speed" and _terrain() == &"electric_terrain":
				return 2.0
	return 1.0


func defense_multiplier(
	user: WgBattler, target: WgBattler, _move: WgMove, stat: StringName
) -> float:
	if (
		name != &"grass_pelt"
		or target != holder
		or stat != &"defense"
		or _terrain() != &"grassy_terrain"
	):
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user) else 1.5


## The name of the terrain on; empty if none.
func _terrain() -> StringName:
	var battle := current_battle
	if battle == null or battle.terrain == null or battle.terrain.is_dead():
		return &""
	return battle.terrain.name
