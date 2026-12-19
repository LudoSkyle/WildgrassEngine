## Laser Focus (design 39), as the reference's: its holder's moves are
## critical hits (`forces_critical_hit()`) till the end of the next turn,
## unless one is kept off (Shell Armor). Passed by Baton Pass, anew; gone
## when its holder leaves.
extends WgBattleEffect

## The turns it lasts, the end of the turn it came included.
const TURNS := 2


func _init() -> void:
	name = &"laser_focus"
	counter = TURNS


## Passed by Baton Pass, as the reference's: a new one, its two turns.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new() as WgBattleEffect


func forces_critical_hit(user: WgBattler, _target: WgBattler, _move: WgMove) -> bool:
	return user == holder
