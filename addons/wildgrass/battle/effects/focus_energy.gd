## Focus Energy (feature 33): its holder's critical stage +2 while it stays
## out, as the reference's (Dire Hit gives it, step 4; the move, step 5).
extends WgBattleEffect


func _init(_battle: WgBattle, battler: WgBattler) -> void:
	name = &"focus_energy"
	holder = battler


## Passed by Baton Pass, as the reference's.
func on_baton_pass(battle: WgBattle, to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(battle, to) as WgBattleEffect


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return 2 if user == holder else 0
