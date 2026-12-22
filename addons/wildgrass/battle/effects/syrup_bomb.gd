## Syrup Bomb's (spec MOV-442), as the reference's: its holder's Speed
## lowered by 1 at the end of `TURNS` turns, the one it is hit in included.
## Gone when its holder leaves, not passed by Baton Pass.
extends WgBattleEffect

const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
## The turns it lasts.
const TURNS := 3

var user: WgBattler:
	get:
		return _user.get_ref() as WgBattler if _user != null else null

var _user: WeakRef


func _init(by: WgBattler) -> void:
	name = &"syrup_bomb"
	_user = weakref(by)
	counter = TURNS


func on_end_turn_event(battle: WgBattle) -> void:
	_BattleStatuses.change_stage(battle, holder, &"speed", -1, user)
