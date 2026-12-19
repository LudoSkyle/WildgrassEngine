## `transform` (design 39): Transform, as the reference's. From a user
## transformed already, it fails, "But it failed!". A target behind a doll
## (Substitute), Infiltrator or not, is left out, unsaid; none left,
## nothing more. Else its user becomes a copy of its target
## (`battle_transform.gd`), "{pokemon} transformed into {target}!".
extends WgMoveProcedure

const _BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if user.is_transformed():
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var why := super(battle, user, target, move)
	if why.is_empty() and not _BattleTransform.can_copy(target):
		return &"blocked"
	return why


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	_BattleTransform.copy(battle, user, targets[0])
	return true
