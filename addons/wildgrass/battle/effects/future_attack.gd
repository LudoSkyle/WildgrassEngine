## An attack to fall on a position of a side two turns later (feature 33,
## step 5, Future Sight's; an effect of that place): at the end of its third turn, whoever is there
## takes it, its accuracy, immunity and damage counted then, from its user
## as it is then.
extends WgBattleEffect

var side := 1
var position := 0
var user: WgBattler
var move: WgMove


func _init(launcher: WgBattler, used: WgMove, target: WgBattler, turns: int) -> void:
	name = &"future_attack"
	user = launcher
	move = used
	side = target.side
	position = target.position
	counter = turns


func on_delete(battle: WgBattle) -> void:
	var target := battle.active(side, position)
	if target == null or not target.is_alive():
		return
	battle.say("wg.battle.took_attack", {"pokemon": target.name(), "move": move.name}, target)
	var procedure := battle.procedures.procedure_for(move)
	if procedure.reach(battle, user, target, move).is_empty():
		procedure.animate(battle, user, move, [target] as Array[WgBattler])
		procedure.hit(battle, user, move, target)
