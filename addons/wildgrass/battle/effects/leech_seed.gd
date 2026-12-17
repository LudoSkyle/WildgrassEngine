## Its holder seeded by Leech Seed (design 39, batch 1), as the reference's:
## at each end of turn, in its holder's own band, its seeder, still on the
## field, else the Pokémon on the seeder's place, alive, drains it. "{pokemon}'s
## health is sapped by Leech Seed!" (19:610), the holder loses 1/8 of its max
## HP, at least 1, and the drainer gets back as much, even past what the
## holder had left (`_BattleHealth.drain()`, given the move: Big Root's
## × 1.3), "{pokemon} had its energy drained!" (19:905) only if it heals;
## the holder's Liquid Ooze hurts the drainer instead.
## Nothing with Magic Guard, nor with no one alive on that place. Gone when
## its holder leaves.
extends WgBattleEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The part of its holder's max HP drained each turn.
const PART := 8

## The move that seeded it.
var move: WgMove
## The seeder's side and place.
var side := 0
var position := 0
var seeder: WgBattler:
	get:
		return _seeder.get_ref() as WgBattler if _seeder != null else null

var _seeder: WeakRef


func _init(by: WgBattler, used: WgMove) -> void:
	name = &"leech_seed"
	_seeder = weakref(by)
	move = used
	side = by.side
	position = by.position


## Who gets the HP: the seeder on the field, else the one on its place.
func drainer(battle: WgBattle) -> WgBattler:
	var by := seeder
	if by != null and by.on_field() and by.is_alive():
		return by
	return battle.active(side, position)


func rapid_spin_affected() -> bool:
	return true


func on_end_turn_event(battle: WgBattle) -> void:
	var by := drainer(battle)
	if by == null or not by.is_alive() or not holder.is_alive():
		return
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	battle.say("wg.battle.leech_seed.sapped", {"pokemon": holder.name()}, holder)
	@warning_ignore("integer_division")
	var part := maxi(holder.max_hp / PART, 1)
	battle.hurt(holder, part)
	_BattleHealth.drain(battle, by, holder, part, 1.0, move)
