## `outrage` (feature 33, step 5, Thrash's): `basic`, used again for 2 or 3
## turns in all (one of the `battle` config's `rampage_turns`), chosen by
## no one and without PP; its user is confused after the last. Stopped
## before its last turn (asleep, missed…), the rampage ends without
## confusion; at its last, with it. Danced by a Dancer holder (Petal
## Dance), none of this, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const _Dancer := preload("res://addons/wildgrass/battle/abilities/dancer.gd")


func _init() -> void:
	sure_effect = true


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if _dancing(user):
		return true
	var rampage := user.effect(&"forced_move")
	if rampage == null:
		var turns := battle.config.rampage_turns
		var drawn := turns[battle.random.randi_range(0, turns.size() - 1)]
		if drawn > 1:
			user.add_effect(_ForcedMove.new(move, targets[0], drawn))
		else:
			_calm_down(battle, user, user)
	elif rampage.counter <= 1:
		rampage.kill()
		_calm_down(battle, user, user)
	return true


func on_failure(
	battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	var rampage := user.effect(&"forced_move")
	if rampage == null or _dancing(user):
		return
	rampage.kill()
	if rampage.counter <= 1:
		_calm_down(battle, user)


## Confused by fatigue, unless it already is: by itself at its last turn
## (Safeguard lets it through), by nothing when stopped, as the
## reference's.
static func _calm_down(battle: WgBattle, user: WgBattler, launcher: WgBattler = null) -> void:
	if user.is_alive() and user.effect(&"confusion") == null:
		_BattleStatuses.give_status(battle, user, &"confusion", launcher)


static func _dancing(user: WgBattler) -> bool:
	var dancer := user.ability_effect as _Dancer
	return dancer != null and dancer.dancing
