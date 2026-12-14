## `follow_me` (feature 33, step 8): Follow Me and Rage Powder make their
## user the center of attention until the end of the turn, "{pokemon}
## became the center of attention!": it draws its foes' moves on one
## (`effects/center_of_attention.gd`). "But it failed!" in a single
## battle, when its user acts last this turn, or when its ally did it
## this turn, as the reference's.
extends WgMoveProcedure

const _CenterOfAttention := preload("res://addons/wildgrass/battle/effects/center_of_attention.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not usable(battle, user):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


## True if it may work this turn.
func usable(battle: WgBattle, user: WgBattler) -> bool:
	if battle.places() < 2:
		return false
	var last := -1
	for other in battle.fighting():
		last = maxi(last, other.attack_order)
	if user.attack_order == last:
		return false
	for ally in _BattleTargets.near(user, _BattleTargets.allies_of(battle, user)):
		if ally.effect(&"center_of_attention") != null:
			return false
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_CenterOfAttention.new(move))
	battle.say("wg.battle.center_of_attention", {"pokemon": user.name()}, user)
	return true
