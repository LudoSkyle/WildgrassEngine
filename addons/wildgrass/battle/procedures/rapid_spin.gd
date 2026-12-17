## `rapid_spin` (design 39, batch 5): Rapid Spin, as the reference's: its
## damage, then, once it has landed, what holds its user takes leave: a
## bind ("… was freed from Wrap!"), Leech Seed (silently), then the hazards
## on its side, each with its words ("The spikes disappeared from around
## your team's feet!"). Not when its blow fell on a doll.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	for effect: WgBattleEffect in user.effects.duplicate():
		if effect.rapid_spin_affected():
			_BattleStatuses.remove_effect(battle, user.effects, effect)
	var side: Array = battle.side_effects[user.side]
	for effect: WgBattleEffect in side.duplicate():
		if effect.rapid_spin_affected():
			_BattleStatuses.remove_effect(battle, side, effect)
	return true
