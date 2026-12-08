## Sand Force (feature 33, step 6c), as the reference's: in a sandstorm
## felt, the holder's Steel, Rock and Ground moves at ×1.3 power; the
## sandstorm spares it (`weather.gd`).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

const TYPES: Array[StringName] = [&"steel", &"rock", &"ground"]


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	if user == holder and move.type in TYPES and _BattleAbilities.weather_of(self) == &"sandstorm":
		return 1.3
	return 1.0
