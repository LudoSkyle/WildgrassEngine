## `pledge` (feature 33, step 8): Fire, Water and Grass Pledge. In a
## double battle, two Pledges of different kinds a side's two Pokémon use
## the same turn join: the first waits, "{pokemon} is waiting for
## {other}'s move..." (a success in its history, not gone through); the
## second says "The two moves have
## become one! It's a combined move!", hits with a power of 150 as the
## main games (the reference: 160), its type
## kept, and leaves for 4 turns a rainbow on its user's side (Water and
## Fire), a sea of fire (Fire and Grass) or a swamp (Grass and Water) on
## its target's (`effects/pledge_field.gd`), as the reference's. Alone, a
## plain move.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _PledgeField := preload("res://addons/wildgrass/battle/effects/pledge_field.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
## What two Pledges leave, by their two moves.
const FIELDS: Dictionary[StringName, Array] = {
	&"rainbow": [&"water_pledge", &"fire_pledge"],
	&"sea_of_fire": [&"fire_pledge", &"grass_pledge"],
	&"swamp": [&"grass_pledge", &"water_pledge"],
}
## The power of the second, joined.
const JOINED_POWER := 150

## What the move being played leaves, joined; empty when alone.
var _joined: StringName = &""


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var partner := _partner(battle, user, move)
	if partner != null and user.attack_order < partner.attack_order:
		battle.say(
			"wg.battle.pledge.waiting", {"pokemon": user.name(), "other": partner.name()}, user
		)
		# A success in its history, then its use, as the reference's; it
		# did not go through: the bars stay.
		user.remember(move, battle.turn, true)
		return false
	_joined = field_of(move, partner.planned_move) if partner != null else &""
	var reached := super(battle, user, move, targets)
	_joined = &""
	return reached


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	return JOINED_POWER if not _joined.is_empty() else super(battle, user, target, move)


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if not _joined.is_empty():
		battle.say("wg.battle.pledge.joined")
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	if _joined.is_empty():
		return true
	var side := user.side if _joined == &"rainbow" else targets[0].side
	if _BattleStatuses.side_effect(battle, side, _joined) != null:
		return true
	var field := _PledgeField.new(_joined, side)
	_BattleStatuses.add_side_effect(battle, side, field)
	battle.say(field.said_coming())
	return true


## What `move` and `other` leave joined; empty if they don't join.
static func field_of(move: WgMove, other: WgMove) -> StringName:
	for field: StringName in FIELDS:
		var pair: Array = FIELDS[field]
		if move.id != other.id and move.id in pair and other.id in pair:
			return field
	return &""


## The ally whose Pledge joins `move` of `user` this turn; null if none
## (in a single battle, there is no ally).
static func _partner(battle: WgBattle, user: WgBattler, move: WgMove) -> WgBattler:
	for ally in _BattleTargets.allies_of(battle, user):
		if ally.planned_move != null and not field_of(move, ally.planned_move).is_empty():
			return ally
	return null
