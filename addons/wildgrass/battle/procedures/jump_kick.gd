## `jump_kick` (feature 33): `basic`; when it reaches no target (missed,
## immune, kept off, none left), its user loses half its max HP: "{pokemon}
## kept going and crashed!". Not when its user could not move, nor with
## Magic Guard (step 6e''b).
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_failure(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler], reason: StringName
) -> void:
	if reason == &"usable_by_user" or not _BattleAbilities.hurt_indirectly(user):
		return
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(user.key("wg.battle.crashed"), {"pokemon": user.name()}, user)
	]
	@warning_ignore("integer_division")
	battle.hurt(user, user.max_hp / 2, &"", said)
