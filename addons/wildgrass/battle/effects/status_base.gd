## A status's effect (feature 33): it keeps a second of the same out ("…is
## already…", told for a status move), and hurts or stops its holder.
extends WgBattleEffect

## The key said when the same status is given again.
var already := ""
## The statuses it keeps out.
var same: Array[StringName] = []


func _init(_battle: WgBattle, battler: WgBattler) -> void:
	holder = battler


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, move: WgMove
) -> StringName:
	if target != holder or not status in same:
		return &""
	if move == null or move.category == WgMove.Category.STATUS:
		battle.say(already, {"pokemon": target.name()}, target)
	return PREVENT


## A fraction of its max HP, at least 1.
func _part(fraction: int, times := 1) -> int:
	@warning_ignore("integer_division")
	return maxi(holder.max_hp * times / fraction, 1)
