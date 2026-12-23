## `sky_drop` (design 39): Sky Drop, as the reference's. Its first turn,
## with no accuracy nor protection read, it carries its target up,
## "{pokemon} took {target} into the sky!": both out of reach (the moves
## reaching a Pokémon flying), its target's moves failing, its target held
## (`effects/sky_drop.gd`, `effects/sky_dropped.gd`). It fails, "But it
## failed!", on a target of its user's side, out of reach, behind a doll
## or of 200 kg or more. The next turn, on the target it carries only:
## "{pokemon} was freed from the Sky Drop!", then its blow, which doesn't
## affect a Flying type nor one with Levitate. Stopped, the target is free.
extends "res://addons/wildgrass/battle/procedures/two_turns.gd"

const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const _SkyDrop := preload("res://addons/wildgrass/battle/effects/sky_drop.gd")
const _SkyDropped := preload("res://addons/wildgrass/battle/effects/sky_dropped.gd")
## The weight, in kg, from which a Pokémon is too heavy to carry.
const HEAVY := 200.0


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if is_second_turn(user, move):
		var carried: Array[WgBattler] = []
		carried.assign(
			targets.filter(func(target: WgBattler) -> bool: return carries(user, target))
		)
		return super(battle, user, move, carried)
	var lifted := targets.filter(
		func(target: WgBattler) -> bool: return can_lift(battle, user, target)
	)
	if lifted.is_empty():
		battle.say("wg.battle.failed")
		return false
	var target: WgBattler = lifted[0]
	# Its first turn's animation, the table's `charge`, as a two-turn move's.
	animate(battle, user, move, [target], &"charge")
	var reaching: Array = battle.config.out_of_reach_moves.get(String(move.id), [])
	user.add_effect(_ForcedMove.new(move, target, 2))
	user.add_effect(_OutOfReach.new(reaching, battle.config.reaching_procedures))
	user.add_effect(_SkyDrop.new(target))
	target.add_effect(_SkyDropped.new(user, reaching, battle.config.reaching_procedures))
	battle.say(
		at_target("wg.battle.sky_drop", target),
		{"pokemon": user.name(), "target": target.name()},
		user
	)
	battle.show_reach()
	return true


func on_failure(
	battle: WgBattle,
	user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	_SkyDrop.end(user)
	battle.show_reach()


## True if `user` may carry `target` up: of the other side, not out of
## reach, behind no doll, lighter than `HEAVY`.
static func can_lift(battle: WgBattle, user: WgBattler, target: WgBattler) -> bool:
	return (
		target.side != user.side
		and target.effect(&"out_of_reach") == null
		and target.effect(&"substitute") == null
		and _Items.weight_of(battle, target) < HEAVY
	)


## True if `user` carries `target` (`effects/sky_drop.gd`).
static func carries(user: WgBattler, target: WgBattler) -> bool:
	var drop := user.effect(&"sky_drop") as _SkyDrop
	return drop != null and drop.target == target


## A Flying type, or one with Levitate, is not affected, as the reference's.
func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return (
		target.has_type(&"flying")
		or target.ability == &"levitate"
		or super(battle, user, target, move)
	)


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	_SkyDrop.end(user)
	battle.show_reach()
	for target in targets:
		battle.say("wg.battle.freed_from_sky_drop", {"pokemon": target.name()}, target)
	return super(battle, user, move, targets)
