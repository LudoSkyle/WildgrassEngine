## `make_it_rain`: `self_stat`, then as Pay Day, for each target it hurt: a
## Pokémon of the player's party adds its level × 5 to the battle's coins,
## "Coins were scattered everywhere!" once.
extends "res://addons/wildgrass/battle/procedures/self_stat.gd"

const _Payday := preload("res://addons/wildgrass/battle/procedures/payday.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	if user.side != 0 or user.trainer_index != 0:
		return true
	battle.coins += user.level * _Payday.COINS_PER_LEVEL * targets.size()
	battle.say("wg.battle.pay_day.scattered")
	return true
