## `endeavor` (design 41, batch 7): each target with more HP than its user
## loses the difference, as the reference's: a plain loss, no blow, so it
## goes past a doll (Substitute) and Revenge does not count it. "But it
## failed!" before any target is asked when none has more HP than its
## user (the same HP fails too); a Ghost type is still immune.
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(func(target: WgBattler) -> bool: return target.hp <= user.hp):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.hp > user.hp:
			battle.hurt(target, target.hp - user.hp)
	return true
