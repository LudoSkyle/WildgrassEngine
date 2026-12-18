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


## Seeded by `by`'s `used`, drained to `by`'s place, or `at_side`'s
## `at_position` if given (passed by Baton Pass).
func _init(by: WgBattler, used: WgMove, at_side := -1, at_position := -1) -> void:
	name = &"leech_seed"
	_seeder = weakref(by)
	move = used
	side = by.side if at_side < 0 else at_side
	position = by.position if at_position < 0 else at_position


## Who gets the HP: the seeder on the field, else the one on its place.
func drainer(battle: WgBattle) -> WgBattler:
	var by := seeder
	if by != null and by.on_field() and by.is_alive():
		return by
	return battle.active(side, position)


## Passed by Baton Pass, as the reference's: the same seeder, drained to
## the same place.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new(seeder, move, side, position) as WgBattleEffect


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
