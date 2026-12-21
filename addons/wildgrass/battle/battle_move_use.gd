## A move used in battle (`WgBattle.use_move()`): can its user act, its
## PP, "used", its targets, then its procedure plays it; then the
## protections it lifts. Each takes the battle; and the move Struggle
## (`WgBattle.struggle()`).
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _ProtectEffect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const _Presence := preload("res://addons/wildgrass/battle/abilities/presence.gd")


## `user` uses `move` (its slot `slot`, -1: none) on the side and position
## aimed at: can it act (`prevention()` of `battle_field.gd`), its PP (none
## left, as Spite may leave it: "no PP left" and it fails, as the
## reference's), "used", its targets, then its procedure plays it as
## changed (`played()` of `battle_field.gd`), its user remembering `move`;
## stolen (Snatch: `snatcher()` of `battle_field.gd`), played by its thief
## on itself.
## Not `stoppable`: a move another calls (Mirror Move's copy), nothing
## stops it and its user's history marks it `called`. A `used_line` says
## `{move}` in place of "used" (Metronome's "Waggling a finger…").
static func use(
	battle: WgBattle,
	user: WgBattler,
	move: WgMove,
	slot: int,
	target_side: int,
	target_position: int,
	stoppable: bool,
	used_line: String
) -> void:
	var targets := battle._targets(user, move, target_side, target_position)
	var procedure := battle.procedures.procedure_for(move)
	var called := not stoppable
	var stopped := _BattleField.prevention(battle, user, targets, move) if stoppable else &""
	if stopped == WgBattleEffect.PREVENT:
		procedure.on_failure(battle, user, move, targets, &"usable_by_user")
		user.remember(move, battle.turn, false, called, target_side, target_position)
		return
	if stopped != &"":
		return
	if slot >= 0 and slot < user.moves.size() and user.moves[slot].pp <= 0:
		battle.say("wg.battle.no_pp")
		procedure.on_failure(battle, user, move, targets, &"usable_by_user")
		user.remember(move, battle.turn, false, called, target_side, target_position)
		return
	if slot >= 0 and slot < user.moves.size():
		user.moves[slot].pp = maxi(user.moves[slot].pp - _Presence.pp_cost(battle, user), 0)
	if used_line.is_empty():
		procedure.say_used(battle, user, move)
	else:
		battle.say(used_line, {"move": move.name})
	targets = targets.filter(func(target: WgBattler) -> bool: return target.is_alive())
	var alone := _BattleTargets.lacks_ally(battle, user, move)
	if targets.is_empty() or alone:
		battle.say("wg.battle.failed" if alone else "wg.battle.nothing")
		procedure.on_failure(battle, user, move, targets, &"no_target")
		user.remember(move, battle.turn, false, called, target_side, target_position)
		return
	var acting := _BattleField.snatcher(battle, user, move)
	if acting != null:
		targets = [acting]
	acting = user if acting == null else acting
	var played := _BattleField.played(battle, procedure, acting, move, targets)
	battle._spread = targets.size() > 1
	battle.mold_breaking_user = acting if played.id in WgBattle.BREAKING_MOVES else null
	var reached := procedure.proceed(battle, acting, played, targets)
	battle._spread = false
	battle.mold_breaking_user = null
	if reached and String(move.id) in battle.config.protect_lifting:
		_lift_protections(battle)
	user.remember(move, battle.turn, reached, called, target_side, target_position)
	# Gone through: the screen's bars go (step 8, the reference's).
	if reached:
		battle.events.append(WgBattleEvent.of(&"moved", user))


## Each Pokémon the move hit (`blows`) loses its protection for the rest of
## the turn, as the main games (the `battle` config's `protect_lifting`:
## Phantom Force…); Quick Guard and Wide Guard stay.
static func _lift_protections(battle: WgBattle) -> void:
	for blow: Dictionary in battle.blows:
		var shield := (blow["target"] as WgBattler).effect(&"protect") as _ProtectEffect
		if shield != null:
			shield.lift(false)


## The move Struggle: the game's (in `moves`), else a typeless one of 50
## power, its name the key `wg.battle.struggle`; a new one each call.
static func struggle(moves: WgMovesService) -> WgMove:
	var found: WgMove = (
		moves.find(&"struggle") if moves != null and moves.has(&"struggle") else null
	)
	var made: WgMove = found.duplicate() if found != null else WgMove.new()
	if found == null:
		made.id = &"struggle"
		made.name = "wg.battle.struggle"
		made.power = 50
	made.type = &""
	made.category = WgMove.Category.PHYSICAL
	made.accuracy = 0
	made.effect = &"struggle"
	return made
