## `memento` (design 41, batch 29): Memento, as the reference's: its
## stages (Attack and Special Attack down two), then its user faints.
## Missed or kept off, its user stays.
extends WgMoveProcedure


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	battle.hurt(user, user.max_hp)
	return true
