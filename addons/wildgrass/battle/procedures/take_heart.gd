## `take_heart` (spec MOV-431): its stages, then its user's status is
## cured, said, as the reference's.
extends WgMoveProcedure


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not target.status.is_empty():
			battle.cure(target, true)
	return true
