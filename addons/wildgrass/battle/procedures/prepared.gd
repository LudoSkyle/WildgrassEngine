## A move made ready at the start of the turn (design 41, batch 16), as
## the reference's: unless its user is asleep or frozen then, it gets the
## move's mark for the turn (`mark()`, `effects/prepared.gd`) and says
## `said()`. "But it failed!" without the mark (`usable()`). Focus Punch's
## own; Beak Blast and Shell Trap extend it.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Prepared := preload("res://addons/wildgrass/battle/effects/prepared.gd")


func prepare(battle: WgBattle, user: WgBattler, move: WgMove) -> void:
	if user.status in [&"sleep", &"freeze"]:
		return
	user.add_effect(mark(move))
	battle.say(said(), {"pokemon": user.name()}, user)


## Usable with its mark only; Focus Punch, not once its user lost HP this
## turn.
func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return user.effect(move.id) != null and focused(battle, user) and super(battle, user, move)


## The mark it gets ready with.
func mark(move: WgMove) -> WgBattleEffect:
	return _Prepared.new(move.id)


## The key said as it gets ready.
func said() -> String:
	return "wg.battle.focus_punch.focusing"


## Focus Punch: false once `user` lost HP this turn.
func focused(battle: WgBattle, user: WgBattler) -> bool:
	return user.damage_on(battle.turn).is_empty()
