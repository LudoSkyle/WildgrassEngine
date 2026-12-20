## `spike` (design 39, batch 5): Spikes, as the reference's: a layer of
## spikes on the foes' side, "Spikes were scattered all around the
## opposing team's feet!"; three at most, a fourth "But it failed!". It
## reaches its side whatever its foes do (Protect, Dig, a doll).
extends WgMoveProcedure

const _Spikes := preload("res://addons/wildgrass/battle/effects/spikes.gd")


## Sent back (Magic Coat), it lands on its user's side (`thrower()`).
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var side := 1 - thrower(battle, user, move, targets).side
	var spikes := _BattleStatuses.side_effect(battle, side, &"spikes") as _Spikes
	if spikes != null and spikes.layers >= _Spikes.MOST:
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	if spikes == null:
		_BattleStatuses.add_side_effect(battle, side, _Spikes.new(side))
	else:
		spikes.layers += 1
	battle.say("wg.battle.spikes" + ("" if side == 0 else ".foe"))
	return true
