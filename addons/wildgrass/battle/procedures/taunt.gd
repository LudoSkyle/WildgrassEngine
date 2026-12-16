## `taunt` (Taunt, design 39, batch 2), as the reference's: its target, not
## taunted already ("It doesn't affect…"), can't use a status move for
## `TURNS` turns, "{pokemon} fell for the taunt!" (19:568); a turn more
## when it has acted already this turn, as the main games, so it is held
## three of its own turns (the reference's always `TURNS`). It goes past a
## doll.
extends WgMoveProcedure

const _Taunt := preload("res://addons/wildgrass/battle/effects/taunt.gd")

const TURNS := 3


func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if target.effect(&"taunt") != null:
		return true
	return super(battle, user, target, move)


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		target.add_effect(_Taunt.new(TURNS + 1 if target.acted else TURNS))
		battle.say("wg.battle.taunt.fell", {"pokemon": target.name()}, target)
	return true
