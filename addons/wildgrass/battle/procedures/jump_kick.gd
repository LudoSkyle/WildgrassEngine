## `jump_kick` (feature 33): `basic`; when it reaches no target (missed,
## immune, kept off, none left), its user loses half its max HP: "{pokemon}
## kept going and crashed!".
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func on_failure(
	battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(user.key("wg.battle.crashed"), {"pokemon": user.name()}, user)
	]
	@warning_ignore("integer_division")
	battle.hurt(user, user.max_hp / 2, &"", said)
