## Purifying Salt, as the reference's: no major status reaches its holder,
## its banner then its words ("{pokemon} cannot be burned!"…), and a Ghost
## move hits it with half its user's attack; neither from a mold breaker.
## One it has already stays; Rest fails (`rest.gd`).
extends "res://addons/wildgrass/battle/abilities/status_guard.gd"


func attack_multiplier(
	user: WgBattler, target: WgBattler, move: WgMove, _stat: StringName
) -> float:
	if target != holder or move.type != &"ghost":
		return 1.0
	return 1.0 if _BattleAbilities.breaks_the_mold(current_battle, user) else 0.5


func _words(target: WgBattler, status: StringName, _launcher: WgBattler) -> String:
	return LEAF_GUARD[status] if target == holder and LEAF_GUARD.has(status) else "-"
