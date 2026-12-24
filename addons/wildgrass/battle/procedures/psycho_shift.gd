## `psycho_shift` (design 41, batch 29): Psycho Shift, as the reference's:
## its user's status goes to its target, its words said, then its user is
## cured, said too. "But it failed!" when its user has none or each target
## is behind a doll; "It doesn't affect…" a target that can't have it
## (one with a status already, of a type it never reaches) or Comatose.
extends WgMoveProcedure


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		user.status.is_empty()
		or targets.all(
			func(target: WgBattler) -> bool: return _Substitute.meets(user, target, move)
		)
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		not _BattleStatuses.can_have(battle, target, user.status)
		or target.ability == &"comatose"
		or super(battle, user, target, move)
	)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _BattleStatuses.give_status(battle, target, user.status, user, move):
			battle.cure(user, true)
	return true
