## Dancer (design 41, batch 38), as the reference's: once a Pokémon's
## action used a move flagged `dance`, each other Dancer holder on the
## field, slowest first, dances it too, its banner shown. One gone out of
## reach (Fly) or flinching does not. An ally aims it at the same target,
## a foe at its user; a dance on its user (Lunar Dance) is danced on the
## holder itself, its aim aside, as the reference's. Played as its holder's
## own move, the acting one (`_acting`, its `blows`), no PP spent and none
## of it kept in its history; danced whether its user's move went through
## or not, as the reference's; none after a move stolen (Snatch). Petal
## Dance danced does not rampage (`outrage.gd`).
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _Dancer := preload("res://addons/wildgrass/battle/abilities/dancer.gd")


## `launcher` used `move`, aimed at the side and position `choice` says.
static func follow(
	battle: WgBattle, launcher: WgBattler, move: WgMove, choice: WgBattleChoice
) -> void:
	if not move.has_flag(&"dance") or launcher.effect(&"snatched") != null:
		return
	var dancers: Array[WgBattler] = battle.fighting().filter(
		func(battler: WgBattler) -> bool:
			return battler != launcher and _BattleField.ability_of(battle, battler) is _Dancer
	)
	dancers.sort_custom(
		func(a: WgBattler, b: WgBattler) -> bool:
			return (
				_BattleFormulas.stat_of(battle, a, &"speed")
				< _BattleFormulas.stat_of(battle, b, &"speed")
			)
	)
	for dancer in dancers:
		var dancing := _BattleField.ability_of(battle, dancer) as _Dancer
		if (
			not dancer.is_alive()
			or dancer.effect(&"out_of_reach") != null
			or dancer.effect(&"flinch") != null
		):
			continue
		dancing.show_banner(battle)
		dancing.dancing = true
		var side := launcher.side
		var position := launcher.position
		if launcher.side == dancer.side:
			side = choice.target_side
			position = choice.target_position
		var kept := dancer.history.size()
		battle._acting = dancer
		battle.blows.clear()
		battle.use_move(dancer, move, -1, side, position)
		battle._acting = null
		dancer.history.resize(kept)
		dancing.dancing = false
