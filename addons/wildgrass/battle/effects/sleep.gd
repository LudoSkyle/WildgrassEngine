## Sleep (feature 33), as the reference's: its count drawn as it falls
## asleep, one less at each try to act; above 0 it sleeps, at 0 it wakes
## and acts. Snore and Sleep Talk still work.
extends "res://addons/wildgrass/battle/effects/status_base.gd"

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")

## The turns its holder has slept so far, one more at each try to act that
## it sleeps through, as the reference's (the AI reads it: `ai_weighing.gd`).
var slept := 0


func _init(battle: WgBattle, battler: WgBattler) -> void:
	super(battle, battler)
	name = &"sleep"
	already = "wg.battle.already.sleep"
	same = [&"sleep"]


func on_move_prevention_user(
	battle: WgBattle, user: WgBattler, _targets: Array[WgBattler], move: WgMove
) -> StringName:
	if user != holder:
		return &""
	user.status_count -= 1
	if user.status_count > 0:
		slept += 1
		_BattleAnimate.play(battle, user, &"statuses", &"sleep")
		battle.say("wg.battle.fast_asleep", {"pokemon": user.name()}, user)
		return &"" if move.id in WgBattle.SLEEPING_MOVES else PREVENT
	battle.say("wg.battle.woke_up", {"pokemon": user.name()}, user)
	battle.cure(user)
	return &""
