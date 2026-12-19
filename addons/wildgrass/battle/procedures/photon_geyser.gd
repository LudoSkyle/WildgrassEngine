## `photon_geyser` (design 41, batch 9): `basic`, physical when its user's
## Attack beats its Special Attack, each with its stages alone, as the
## reference's (special on a tie); past the target's abilities
## (`BREAKING_MOVES` of `WgBattle`).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func played_move(_battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	played.category = (
		WgMove.Category.PHYSICAL
		if _stat(user, &"attack") > _stat(user, &"special_attack")
		else WgMove.Category.SPECIAL
	)
	return played


func _stat(user: WgBattler, stat: StringName) -> int:
	return floori(user.basis(stat) * _BattleFormulas.stage_factor(user.stages.get(stat, 0)))
