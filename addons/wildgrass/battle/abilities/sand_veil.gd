## Sand Veil (feature 33, step 6d), as the reference's: in a sandstorm
## felt, the chance a move reaches the holder × 0.8, unless the move's
## user breaks the mold. The sandstorm spares it (`weather.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func chance_of_hit_multiplier(user: WgBattler, target: WgBattler, _move: WgMove) -> float:
	if target != holder or _BattleAbilities.weather_of(self) != &"sandstorm":
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user) else 0.8
