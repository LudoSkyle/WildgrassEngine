## `burning_jealousy`, `alluring_voice`: `basic`, then a status (`STATUSES`)
## for each target a stat of which rose this turn; no draw.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const STATUSES: Dictionary[StringName, StringName] = {
	&"burning_jealousy": &"burn", &"alluring_voice": &"confusion"
}


func effect_working(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	return targets.any(func(target: WgBattler) -> bool: return target.raised_on == battle.turn)


## Its own status, whatever the move's `statuses` say.
func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in status_targets(user, targets):
		_BattleStatuses.give_status(battle, target, STATUSES[move.effect], user, move)
	return true
