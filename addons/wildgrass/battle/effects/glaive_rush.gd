## Glaive Rush's: the moves of others cannot miss its holder (`chance_on()` of
## `move_procedure.gd`) and hurt it twice as much, till it tries its next
## move, or the next turn ends. Gone when its holder leaves.
extends WgBattleEffect

var _since: int


func _init(turn: int) -> void:
	name = &"glaive_rush"
	_since = turn


func mod3_multiplier(
	user: WgBattler, target: WgBattler, _move: WgMove, _effectiveness: float
) -> float:
	return 2.0 if target == holder and user != holder else 1.0


func on_move_prevention_user(
	_battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], _move: WgMove
) -> StringName:
	if user == holder:
		kill()
	return &""


func on_end_turn_event(battle: WgBattle) -> void:
	if battle.turn > _since:
		kill()
