## Sap Sipper (feature 33, step 6c), Storm Drain (step 6d), Motor Drive and
## Lightning Rod (design 41, batch 36), as the reference's: a move of its
## type (`TAKEN`) from another, status moves too but Aromatherapy, doesn't
## reach the holder: its banner, then a stage of its stat, with its words.
## Unless the move's user breaks the mold. Lightning Rod and Storm Drain
## (`DRAWING`) reach allies, as the reference's: asked on the user's side
## and the target's, they take a move aimed at another too when it aims at
## one Pokémon (`SINGLE`); never while one on the field draws moves to
## itself (Follow Me). They and Motor Drive take status moves too, Thunder
## Wave with them; the reference, damaging moves only. Well-Baked Body takes
## Fire moves, two stages of Defense (Will-O-Wisp too, as the main games; the
## reference, damaging moves only).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

## The type each takes, the stat it raises and its stages.
const TAKEN: Dictionary[StringName, Array] = {
	&"sap_sipper": [&"grass", &"attack", 1],
	&"storm_drain": [&"water", &"special_attack", 1],
	&"motor_drive": [&"electric", &"speed", 1],
	&"lightning_rod": [&"electric", &"special_attack", 1],
	&"well_baked_body": [&"fire", &"defense", 2],
}
## Those taking a move aimed at another.
const DRAWING: Array[StringName] = [&"lightning_rod", &"storm_drain"]
## The kinds of moves aimed at one Pokémon, which they draw.
const SINGLE: Array[StringName] = [
	&"adjacent_pokemon", &"adjacent_foe", &"random_foe", &"any_other_pokemon"
]


func reaches_allies() -> bool:
	return name in DRAWING


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	var taken: Array = TAKEN.get(name, [&"", &"", 0])
	if user == holder or move.type != taken[0] or move.id == &"aromatherapy":
		return false
	if name in DRAWING:
		if (target != holder and move.target not in SINGLE) or _attention(battle):
			return false
	elif target != holder:
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	_BattleStatuses.change_stage(battle, holder, taken[1], taken[2], holder, move)
	return true


## True if one on the field draws moves to itself (Follow Me).
static func _attention(battle: WgBattle) -> bool:
	for battler in battle.fighting():
		if battler.effect(&"center_of_attention") != null:
			return true
	return false
