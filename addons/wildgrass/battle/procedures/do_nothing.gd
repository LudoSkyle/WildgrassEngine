## `do_nothing` (spec MOV-429): nothing, and nothing said, as the
## reference's (Hold Hands); but Celebrate still congratulates the player
## (`WORDS` of `splash.gd`).
extends "res://addons/wildgrass/battle/procedures/splash.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	return super(battle, user, move, targets) if WORDS.has(move.id) else true
