## Focus Energy (feature 33): its holder's critical stage +2 while it stays
## out, as the reference's (Dire Hit gives it, step 4; the move, step 5).
## Dragon Cheer's (`effects/dragon_cheer.gd`) is one too, of its own stages.
extends WgBattleEffect

## The critical stages it gives.
var stages := 2


func _init(_battle: WgBattle, battler: WgBattler) -> void:
	name = &"focus_energy"
	holder = battler


## Passed by Baton Pass, as the reference's, its stages kept.
func on_baton_pass(battle: WgBattle, to: WgBattler) -> WgBattleEffect:
	var passed := new(battle, to)
	passed.stages = stages
	return passed


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return stages if user == holder else 0
