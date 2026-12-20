## Eviolite (feature 33), as the reference's: its holder's Defense and
## Special Defense × 1.5 while its form can still evolve, a Mega Evolution
## not counting; silently, never used up.
extends WgItemEffect

## The stat, times this.
const FACTOR := 1.5
## The stats it raises.
const STATS: Array[StringName] = [&"defense", &"special_defense"]
## The condition of an evolution that is a Mega Evolution.
const MEGA := "mega"


func stat_modifier(stat: StringName) -> float:
	return FACTOR if stat in STATS and _can_evolve() else 1.0


func _can_evolve() -> bool:
	for evolution: Dictionary in holder.form_data().evolutions:
		var conditions: Array = evolution.get("conditions", [])
		if not conditions.any(_is_mega):
			return true
	return false


func _is_mega(condition: Dictionary) -> bool:
	return condition.get("type") == MEGA
