## `rollout` (design 41, batch 14), Rollout's and Ice Ball's, as the
## reference's: used five turns in a row, chosen by no one and without PP
## (`effects/rollout.gd`), its power doubled by each blow before it in the
## roll, and once more if its user used Defense Curl with success this
## battle. A use that fails ends the roll; the next one starts another.
## A blow its target's doll took counts.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _Rollout := preload("res://addons/wildgrass/battle/effects/rollout.gd")
## The turns of a roll, its first included.
const TURNS := 5
## The move whose success doubles it once more.
const CURL := &"defense_curl"


func _init() -> void:
	sure_effect = true
	goes_past_dolls = true


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var roll := user.effect(&"forced_move") as _Rollout
	var doublings := roll.uses if roll != null else 0
	if user.history.any(_curled):
		doublings += 1
	return super(battle, user, target, move) * int(pow(2.0, doublings))


func deal_effect(
	_battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	var roll := user.effect(&"forced_move") as _Rollout
	if roll == null:
		var other := user.effect(&"forced_move")
		if other != null:
			other.kill()
		roll = _Rollout.new(move, targets[0], TURNS)
		user.add_effect(roll)
	roll.uses += 1
	return true


func on_failure(
	_battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	var roll := user.effect(&"forced_move") as _Rollout
	if roll != null:
		roll.kill()


static func _curled(used: Dictionary) -> bool:
	return used["success"] and (used["move"] as WgMove).id == CURL
