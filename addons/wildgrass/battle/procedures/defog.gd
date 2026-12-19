## `defog` (design 39, batch 5): Defog, as the reference's: its stages (the
## target's evasion), then the fog lifted ("The fog lifted."), then what
## holds its user takes leave (a bind, Leech Seed), then the hazards on
## each side, the player's first, and on its targets' side Reflect, Light
## Screen, Aurora Veil, Mist and Safeguard, each with its words. A doll
## keeps its target's evasion, not its side's walls.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
## What it blows away on its targets' side only.
const SCATTERED: Array[StringName] = [
	&"reflect", &"light_screen", &"aurora_veil", &"mist", &"safeguard"
]


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if battle.weather != null and battle.weather.name == &"fog":
		_Weather.end(battle)
	for effect: WgBattleEffect in user.effects.duplicate():
		if effect.rapid_spin_affected():
			_BattleStatuses.remove_effect(battle, user.effects, effect)
	for index in battle.side_effects.size():
		var side: Array = battle.side_effects[index]
		for effect: WgBattleEffect in side.duplicate():
			if effect.rapid_spin_affected() or (index != user.side and effect.name in SCATTERED):
				_BattleStatuses.remove_effect(battle, side, effect)
	return true
