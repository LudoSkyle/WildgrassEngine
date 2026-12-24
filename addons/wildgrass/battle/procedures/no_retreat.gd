## `no_retreat` (spec MOV-439), as the reference's: its stages (the
## move's data, every stat by 1), then its user can neither run away nor
## switch out (`effects/no_retreat.gd`), unsaid; it fails once so held. A
## Ghost, or one another move holds (Mean Look), isn't held by it, and can
## use it again.
extends WgMoveProcedure

const _NoRetreat := preload("res://addons/wildgrass/battle/effects/no_retreat.gd")


func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	return super(battle, user, move) and user.effect(&"no_retreat") == null


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	var escapes := battle.rules.ghosts_escape and user.has_type(&"ghost")
	if not escapes and user.effect(&"cant_escape") == null:
		user.add_effect(_NoRetreat.new(user))
	return true
