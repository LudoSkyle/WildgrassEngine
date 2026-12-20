## Heals with their own share (design 41, batch 27), `heal`'s, as the
## reference's: Shore Up two thirds of its user's max HP in a sandstorm
## (the weather felt), Floral Healing two thirds of its target's on Grassy
## Terrain, half otherwise; Roost half, its user then losing its Flying
## type till the end of the turn (`effects/roost.gd`), only once healed.
extends "res://addons/wildgrass/battle/procedures/heal.gd"

const _Roost := preload("res://addons/wildgrass/battle/effects/roost.gd")

## What gives each move two thirds: the weather felt or the terrain.
const WEATHER_SHARES: Dictionary[StringName, StringName] = {&"shore_up": &"sandstorm"}
const TERRAIN_SHARES: Dictionary[StringName, StringName] = {&"floral_healing": &"grassy_terrain"}


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var before: Array[int] = []
	for target in targets:
		before.append(target.hp)
	super(battle, user, move, targets)
	if move.effect == &"roost":
		for index in targets.size():
			if targets[index].hp > before[index]:
				_Roost.land(targets[index])
	return true


func amount_of(battle: WgBattle, target: WgBattler, move: WgMove) -> int:
	var weather: StringName = WEATHER_SHARES.get(move.effect, &"-")
	var terrain: StringName = TERRAIN_SHARES.get(move.effect, &"-")
	if (
		_BattleField.weather_felt(battle) == weather
		or (battle.terrain != null and battle.terrain.name == terrain)
	):
		@warning_ignore("integer_division")
		return target.max_hp * 2 / 3
	return super(battle, target, move)
