## `me_first` (design 41, batch 17), as the reference's: the move its
## target chose this turn and has yet to use, used first by its user
## (`call_move()` of `calling.gd`) with 1.5 times its damage and sure to
## hit (the `me_first` mark on its user meanwhile: `effects/me_first.gd`).
## "But it failed!" when its target already moved or uses no move this
## turn, or one of the `battle` config's `calling.me_first_excluded`. A
## status move is copied too, as the reference's (the main games fail).
extends WgMoveProcedure

const _Calling := preload("res://addons/wildgrass/battle/procedures/calling.gd")
const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const _MeFirst := preload("res://addons/wildgrass/battle/effects/me_first.gd")


## Its target's move tested before it reaches it, as the reference's.
func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if copied_move(battle, targets) == null:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	var mark := _MeFirst.new()
	user.add_effect(mark)
	_Calling.call_move(battle, user, copied_move(battle, targets))
	mark.kill()
	return true


## The move its first target is to use later this turn; null if none or
## one it never copies.
static func copied_move(battle: WgBattle, targets: Array[WgBattler]) -> WgMove:
	if targets.is_empty():
		return null
	var copied := _BattleOrder.queued_move(battle, targets[0])
	if copied == null or String(copied.id) in battle.config.calling.me_first_excluded:
		return null
	return copied
