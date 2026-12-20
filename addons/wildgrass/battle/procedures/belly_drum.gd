## `bellydrum` (Belly Drum, design 41, batch 24), as the reference's: its
## stages first (its Attack +6), then its user loses half its HP, rounded
## down, "{pokemon} cut its own HP and maximized its Attack!" (19:613), and
## its Attack is raised by 12 again ("won't go any higher"). "But it
## failed!" at half its HP or less, or with an Attack that can't rise but
## under Contrary.
extends WgMoveProcedure


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return (
		super(battle, user, move)
		and user.hp * 2 > user.max_hp
		and (
			user.ability == &"contrary"
			or _BattleStatuses.stage_changes(battle, user, &"attack", 12, user, move)
		)
	)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.hp * 2 <= target.max_hp:
			continue
		@warning_ignore("integer_division")
		battle.hurt(target, target.max_hp / 2)
		battle.say("wg.battle.belly_drum", {"pokemon": target.name()}, target)
		_BattleStatuses.change_stage(battle, target, &"attack", 12, user, move)
	return true
