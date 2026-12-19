## Its holder protected until the end of the turn (feature 33, step 5c):
## Protect and its kind, `kind` the move's id. Protect and Detect keep off
## every `protectable` move aimed at it: "{pokemon} protected itself!".
## King's Shield and Mat Block let status moves through. Quick Guard keeps
## off a move of raised priority, Wide Guard a move aimed at more than one
## Pokémon, `protectable` or not, as the reference's. A move with contact
## kept off costs its user: 1/8 of its max HP (Spiky Shield, the `battle`
## config's `spiky_shield_part`), Attack (King's Shield,
## `kings_shield_attack`) or a poisoning (Baneful Bunker).
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
## The protections a move lifting them leaves (the `battle` config's
## `protect_lifting`).
const UNLIFTED: Array[StringName] = [&"quick_guard", &"wide_guard"]
## The targets of a move aimed at one Pokémon (the reference's).
const ONE_TARGET: Array[StringName] = [
	&"any_other_pokemon",
	&"random_foe",
	&"adjacent_pokemon",
	&"adjacent_foe",
	&"user",
	&"user_or_adjacent_ally",
	&"adjacent_ally",
]

var kind: StringName


func _init(by: StringName) -> void:
	name = &"protect"
	kind = by
	counter = 1


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or user == holder or not stops(battle, user, move):
		return false
	var key := "wg.battle.protected"
	if kind == &"quick_guard":
		key = "wg.battle.quick_guard"
	elif kind == &"wide_guard":
		key = "wg.battle.wide_guard"
	battle.say(key, {"pokemon": target.name()}, target)
	if _BattleField.makes_contact(user, move) and user.is_alive():
		_punish(battle, user)
	return true


## True if it keeps `move` of `user` off; never one going past every
## protection (`goes_past_protection` of its procedure: Feint).
func stops(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if battle.procedures.procedure_for(move).goes_past_protection:
		return false
	match kind:
		&"quick_guard":
			return _BattleField.priority_of(battle, user, move) > 0
		&"wide_guard":
			return move.target not in ONE_TARGET
		&"king_s_shield", &"mat_block":
			return &"protectable" in move.flags and move.category != WgMove.Category.STATUS
	return &"protectable" in move.flags


## Lifted for the rest of the turn (Feint, Phantom Force); Quick Guard and
## Wide Guard only if `guards`. True if it was.
func lift(guards: bool) -> bool:
	if not guards and kind in UNLIFTED:
		return false
	kill()
	return true


func _punish(battle: WgBattle, user: WgBattler) -> void:
	match kind:
		&"spiky_shield":
			if not _BattleAbilities.hurt_indirectly(user):
				return
			@warning_ignore("integer_division")
			battle.hurt(user, maxi(user.max_hp / battle.config.spiky_shield_part, 1))
		&"king_s_shield":
			_BattleStatuses.change_stage(
				battle, user, &"attack", battle.config.kings_shield_attack, holder
			)
		&"baneful_bunker":
			_BattleStatuses.give_status(battle, user, &"poison", holder)
