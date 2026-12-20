## Lansat Berry's stage (held items, batch 2), as the reference's: its
## holder's critical stage +2 while it stays out, Focus Energy's added to
## it; not passed by Baton Pass.
extends WgBattleEffect

const NAME := &"lansat_berry"


func _init(battler: WgBattler) -> void:
	name = NAME
	holder = battler


func critical_count_modifier(user: WgBattler, _target: WgBattler, _move: WgMove) -> int:
	return 2 if user == holder else 0
