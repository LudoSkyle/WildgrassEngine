## `ohko` (feature 33): `basic`, all the target's HP, "It's a one-hit KO!"
## said before it faints (the reference, after). No critical hit, no
## effectiveness. Its chance is the user's level less the target's, plus
## the `battle` config's `ohko_chance`; none against a higher level ("But
## it failed to affect…"). Sheer Cold does nothing to an Ice type.
extends "res://addons/wildgrass/battle/procedures/basic.gd"


## All its HP, "It's a one-hit KO!" said before the target faints; held
## back (Endure), only the target's words; then the effects after a blow.
## Behind a doll, the doll takes its max HP (`doll_blow()`).
func hit(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler, _told := true) -> int:
	if _BattleFormulas.doll_blow(battle, user, move, target, target.max_hp, false, 1.0):
		return 0
	var said: Array[WgBattleEvent] = []
	var amount := _BattleFormulas.held_back(battle, user, move, target, target.max_hp, said)
	if amount >= target.hp:
		said.push_front(WgBattleEvent.message("wg.battle.one_hit_ko"))
	var lost := battle.hurt(target, amount, &"effective", said)
	_BattleFormulas.after_blow(battle, user, move, target, lost)
	return lost


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		(move.id == &"sheer_cold" and target.has_type(&"ice")) or super(battle, user, target, move)
	)


func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, _move: WgMove) -> float:
	if user.level < target.level:
		return 0.0
	return float(user.level - target.level + battle.config.ohko_chance)
