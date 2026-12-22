## An ability given, copied or swapped (design 41, batch 22), as the
## reference's: Entrainment (the user's to its target), Simple Beam
## (Simple to its target), Worry Seed (Insomnia to its target), Role Play
## (its target's to the user), Skill Swap (the two swapped:
## `swap_abilities()` of `battle_abilities.gd`). "{pokemon} acquired
## {ability}!" (19:405). A target with the ability already, or one that
## can't take it (`can_change()`), or the user itself, is left out; "But
## it failed!" when all are.
extends WgMoveProcedure

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## The ability each move gives, whatever its user's.
const GIVEN: Dictionary[StringName, StringName] = {
	&"simple_beam": &"simple",
	&"worry_seed": &"insomnia",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not targets.any(func(target: WgBattler) -> bool: return works(user, target, move)):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not works(user, target, move):
			continue
		if move.effect == &"skill_swap":
			_BattleAbilities.swap_abilities(battle, user, target)
			continue
		var receiver := user if move.effect == &"role_play" else target
		var ability: StringName = GIVEN.get(
			move.effect, (target if receiver == user else user).ability
		)
		give(battle, receiver, ability)
	return true


## `receiver` takes `ability`, "{pokemon} acquired {ability}!".
static func give(battle: WgBattle, receiver: WgBattler, ability: StringName) -> void:
	_BattleAbilities.give_ability(
		battle,
		receiver,
		ability,
		"wg.battle.acquired",
		{"pokemon": receiver.name(), "ability": _BattleAbilities.ability_name(battle, ability)}
	)


## True if `move` of `user` changes an ability with `target`.
static func works(user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if user == target:
		return false
	if move.effect == &"skill_swap":
		return (
			user.ability != target.ability
			and _BattleAbilities.can_change(target, user, move.id)
			and _BattleAbilities.can_change(user, target, move.id)
		)
	var receiver := user if move.effect == &"role_play" else target
	var giver := target if receiver == user else user
	if GIVEN.has(move.effect):
		# Its own ability already: `KEPT_FROM`.
		return _BattleAbilities.can_change(receiver, null, move.id)
	return (
		receiver.ability != giver.ability and _BattleAbilities.can_change(receiver, giver, move.id)
	)
