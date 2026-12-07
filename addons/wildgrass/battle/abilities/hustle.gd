## Hustle (feature 33, step 6d), as the reference's: Attack × 1.5, and
## the chance its physical moves reach × 0.8.
extends WgAbilityEffect


func stat_modifier(stat: StringName) -> float:
	return 1.5 if stat == &"attack" else 1.0


func chance_of_hit_multiplier(user: WgBattler, _target: WgBattler, move: WgMove) -> float:
	return 0.8 if user == holder and move.category == WgMove.Category.PHYSICAL else 1.0
