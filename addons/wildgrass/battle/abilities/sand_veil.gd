## Sand Veil (feature 33, step 6d) and Snow Cloak (step 6e), as the
## reference's: in a sandstorm (Sand Veil) or hail or snow (Snow Cloak) felt, the
## chance a move reaches the holder × 0.8, unless the move's user breaks
## the mold. That weather spares it (`weather.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The weather each needs.
const WEATHERS: Dictionary[StringName, StringName] = {
	&"sand_veil": &"sandstorm",
	&"snow_cloak": &"hail",
}


func chance_of_hit_multiplier(user: WgBattler, target: WgBattler, _move: WgMove) -> float:
	if target != holder or not _BattleAbilities.feels(self, WEATHERS.get(name, &"-")):
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user, holder) else 0.8
