## `explosion` (feature 33): `basic`, its added effect always, then its user
## faints; it faints too when the move misses or is kept off, as the main
## games (the reference: only when its target is immune); not when no
## target is left, nor when its user could not move. With a Pokémon of
## Damp on the field (step 6e), "But it failed!" and its user stays, with
## no banner as the reference's; unless its user breaks the mold.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _damp(battle) and not _BattleAbilities.breaks_the_mold(battle, user):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	battle.hurt(user, user.hp)
	return true


func on_failure(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler], reason: StringName
) -> void:
	if reason not in [&"no_target", &"usable_by_user"]:
		battle.hurt(user, user.hp)


static func _damp(battle: WgBattle) -> bool:
	for side: Array in battle.sides:
		for battler: WgBattler in side:
			if battler.on_field() and battler.is_alive() and battler.ability == &"damp":
				return true
	return false
