## `payday` (Pay Day, design 39), as the reference's: `basic`'s damage;
## then, its blow having hurt a target whose doll did not take it, a
## Pokémon of the player's party adds its level × 5 to the battle's coins
## (`battle.coins`) and says "Coins were scattered everywhere!" (18:128),
## once a use. A foe's, or an ally trainer's, scatters none and says
## nothing. The coins are paid as the battle ends (`battle_trainer.gd`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const COINS_PER_LEVEL := 5


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	if user.side != 0 or user.trainer_index != 0:
		return true
	battle.coins += user.level * COINS_PER_LEVEL
	battle.say("wg.battle.pay_day.scattered")
	return true
