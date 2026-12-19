## `final_gambit` (design 41, batch 7): its user faints, then each target
## takes the HP its user had, as a blow (a doll takes it), with no
## effectiveness said, as the reference's (the main games hit first).
## Kept off or missing, its user stays.
extends WgMoveProcedure


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var hp := user.hp
	battle.hurt(user, hp)
	for target in targets:
		_BattleFormulas.hurt_by_move(battle, user, move, target, hp, false, 1.0)
	return true
