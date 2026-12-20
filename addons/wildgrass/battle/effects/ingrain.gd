## Ingrain's roots (design 41, batch 28), as the reference's: Aqua Ring's
## end of turn (`effects/aqua_ring.gd`), "{pokemon} absorbed nutrients
## with its roots!"; its holder can neither run away nor switch out,
## "{pokemon} anchored itself with its roots!" (a Ghost can:
## `held()` of `battle_choosing.gd`), and it is on the ground
## (`is_grounded()` of `battle_field.gd`). Roar and Whirlwind don't move
## it. Passed by Baton Pass; gone when its holder leaves.
extends "res://addons/wildgrass/battle/effects/aqua_ring.gd"


func _init() -> void:
	name = &"ingrain"
	said = "wg.battle.ingrain.restored"


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	if battler != holder:
		return false
	battle.say("wg.battle.ingrain.anchored", {"pokemon": battler.name()}, battler)
	return true
