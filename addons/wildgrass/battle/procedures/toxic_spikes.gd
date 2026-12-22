## `toxic_spike` (design 39, batch 5): Toxic Spikes, as the reference's: a
## layer of poison spikes on the foes' side, "Poison spikes were scattered
## all around the opposing team's feet!"; two at most, a third "But it
## failed!". It reaches its side whatever its foes do (Protect, Dig, a doll).
extends WgMoveProcedure

const _ToxicSpikes := preload("res://addons/wildgrass/battle/effects/toxic_spikes.gd")


## Sent back (Magic Coat), it lands on its user's side (`thrower()`).
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var side := 1 - thrower(battle, user, move, targets).side
	if full(battle, side):
		battle.say("wg.battle.failed")
		return false
	animate(battle, user, move, targets)
	lay(battle, side)
	return true


## True if `side` has as many layers as it can.
static func full(battle: WgBattle, side: int) -> bool:
	var spikes := _on(battle, side)
	return spikes != null and spikes.layers >= _ToxicSpikes.MOST


## A layer more on `side`, not full, with its words.
static func lay(battle: WgBattle, side: int) -> void:
	var spikes := _on(battle, side)
	if spikes == null:
		_BattleStatuses.add_side_effect(battle, side, _ToxicSpikes.new(side))
	else:
		spikes.layers += 1
	battle.say("wg.battle.toxic_spikes" + ("" if side == 0 else ".foe"))


## Those on `side`; null if none.
static func _on(battle: WgBattle, side: int) -> _ToxicSpikes:
	return _BattleStatuses.side_effect(battle, side, &"toxic_spikes") as _ToxicSpikes
