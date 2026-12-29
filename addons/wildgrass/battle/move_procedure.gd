# gdlint: disable=max-public-methods
# The steps a game's own procedures override, one a step of a move's use.
## What a move does once used (feature 33), as the reference's procedure:
## each target's immunity, what keeps it off (Protect…), then accuracy,
## then its chain (damage, the added effect's draw for each target, then
## on the targets it worked on: statuses, stages, its own effect), any
## link stopping the rest. `WgMove.effect` names it, the reference's names
## without `s_`.
##
## This one is the reference's `stat` and `status` (one procedure): no
## damage, the move's statuses and stages on its targets, always.
class_name WgMoveProcedure
extends RefCounted

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const _LockOn := preload("res://addons/wildgrass/battle/effects/lock_on.gd")
const _ParentalBond := preload("res://addons/wildgrass/battle/abilities/parental_bond.gd")

## The moves that can't miss in a weather, or in snow for hail's (the
## reference's Blizzard).
const SURE_IN_WEATHER: Dictionary[StringName, StringName] = {&"blizzard": &"hail"}
## The moves super effective on a type whatever their own (Freeze-Dry on
## Water), as the main games.
const SUPER_EFFECTIVE_ON: Dictionary[StringName, StringName] = {&"freeze_dry": &"water"}
## The moves that can't miss from a user of a type (Toxic from a Poison
## type), as the main games.
const SURE_FROM_TYPE: Dictionary[StringName, StringName] = {&"toxic": &"poison"}
## The moves that fail but on their user's first turn out (First
## Impression), as the main games.
const FIRST_TURN_ONLY: Array[StringName] = [&"first_impression", &"fake_out"]
## The statuses an added effect gives that Sheer Force takes off.
const ADDED_STATUSES: Array[StringName] = [
	&"poison", &"toxic", &"sleep", &"freeze", &"paralysis", &"burn", &"flinch", &"confusion"
]

## True if the type `played_move()` gives is final, no effect changing it
## (Hidden Power's, as the reference's).
var type_kept := false
## The statuses the game registered (`register_effect()`), by name.
var own_statuses: Dictionary = {}

## Plays the move on `targets`; true if it reached one (the reference's
## successful use, kept in its user's `history`).

## True if the move goes on with every target after its blows, whether a
## doll (Substitute) took them or not, as the reference's multi-hit moves
## and drains; else a target whose doll took its blow is left out.
var goes_past_dolls := false

## True if no protection keeps the move off (Feint, Hyperspace Hole), Quick
## Guard and Wide Guard included, as the reference's.
var goes_past_protection := false

## True if the move strikes many blows of its own (Fury Attack): Parental
## Bond adds none.
var strikes_many := false

## The blow the move is striking, 0 the first, and how many it strikes
## (Parental Bond's two); 0 and 1 between moves.
var struck := 0
var strikes := 1
## True if its move strikes more than one target it reached, set as it
## proceeds: a critical hit's words then name the target (`hurt_by_move()`
## of `battle_formulas.gd`), as the reference's.
var reached_several := false


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not usable(battle, user, move):
		battle.say("wg.battle.failed")
		return false
	var reached: Array[WgBattler] = []
	var reason := &""
	for target in targets:
		var why := reach(battle, user, target, move)
		if why.is_empty():
			reached.append(target)
		else:
			reason = why
	if reached.is_empty():
		on_failure(battle, user, move, targets, reason)
		return false
	# Nothing drawn: a tie in speed would change the battle's draws.
	var told: Array[WgBattler] = [user]
	told.append_array(reached)
	for effect in _BattleField.each_effects(battle, told, false):
		effect.on_post_accuracy_check(battle, user, reached, move)
	on_reached(battle, user, move, reached)
	reached_several = reached.size() > 1
	var played := -1
	if animation_plays(battle, user, move, reached):
		played = battle.events.size()
		animate(battle, user, move, targets)
	var bond := _bond(battle, user)
	strikes = bond.blows_of(move, targets, strikes_many) if bond != null else 1
	for count in strikes:
		if count > 0:
			# The second blow (Parental Bond's), once all still stand.
			if not user.is_alive() or not targets.all(_standing) or _bond(battle, user) != bond:
				battle.say("wg.battle.hit_times", {"count": count, "plural": count != 1})
				break
			bond.show_banner(battle)
		struck = count
		if bond != null:
			bond.blow = count
		_strike(battle, user, move, reached)
	if strikes > 1 and struck == strikes - 1:
		battle.say("wg.battle.hit_times", {"count": strikes, "plural": true})
	struck = 0
	strikes = 1
	if bond != null:
		bond.blow = 0
	_leave_out_failed(battle, played)
	return true


## A move that did nothing but fail ("But it failed!") plays nothing: its
## animation, at `at` in the turn's events (-1: none), taken out.
static func _leave_out_failed(battle: WgBattle, at: int) -> void:
	if at < 0 or battle.events.size() <= at + 1:
		return
	for index in range(at + 1, battle.events.size()):
		if battle.events[index].key != "wg.battle.failed":
			return
	battle.events.remove_at(at)


## One blow of the move on `reached`: its damage, sent back (Magic Coat),
## then its added effects on those it reached past a doll.
func _strike(battle: WgBattle, user: WgBattler, move: WgMove, reached: Array[WgBattler]) -> void:
	if not deal_damage(battle, user, move, reached):
		return
	# A target sending it back plays it on its user, once (Magic Coat).
	for reflector in _BattleField.reflectors(battle, user, move, reached):
		reached.erase(reflector)
		var back: Array[WgBattler] = [user]
		_affect(battle, reflector, move, back)
	# A target whose doll took the blow, or whose blow was kept off
	# (Disguise), gets nothing after it; none left, the chain stops, as the
	# reference's (Substitute).
	if move.category != WgMove.Category.STATUS:
		reached = reached.filter(
			func(target: WgBattler) -> bool:
				return (
					not _blow_kept_off(battle, target)
					and (goes_past_dolls or not _doll_hit(battle, target))
				)
		)
	if not reached.is_empty():
		_affect(battle, user, move, reached)


## `user`'s Parental Bond, null without it (its ability changed, or kept
## off: Gastro Acid); another's never reaches it.
static func _bond(battle: WgBattle, user: WgBattler) -> _ParentalBond:
	for effect in _BattleField.each_effects(battle, [user], false):
		if effect is _ParentalBond:
			return effect
	return null


static func _standing(target: WgBattler) -> bool:
	return target.is_alive()


## Who throws `move` of `user` at `targets`, sent back or not (a move
## reaching its side whatever its foes do: Spikes): the first of them
## sending it back (`reflectors()` of `battle_field.gd`), else `user`.
static func thrower(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> WgBattler:
	var reflecting := _BattleField.reflectors(battle, user, move, targets)
	return user if reflecting.is_empty() else reflecting[0]


## Its added effects on `reached`: drawn for each target (the reference:
## once for all); on its user, once for all (step 8); then its statuses,
## stages and effect.
func _affect(battle: WgBattle, user: WgBattler, move: WgMove, reached: Array[WgBattler]) -> void:
	var affected: Array[WgBattler] = []
	if _on_user(user):
		if effect_working(battle, user, move, reached):
			affected = reached
	else:
		for target in reached:
			var one: Array[WgBattler] = [target]
			if effect_working(battle, user, move, one):
				affected.append(target)
	# Sheer Force: its statuses and stages taken off (step 6e''a).
	var taken_off := user.ability == &"sheer_force" and has_added_effect(user, move)
	if (
		not affected.is_empty()
		and (taken_off or deal_status(battle, user, move, affected))
		and (taken_off or deal_stats(battle, user, move, affected))
		and not held_for_second_blow(move)
	):
		deal_effect(battle, user, move, affected)


## True if `move`'s own effect waits for Parental Bond's second blow, this
## the first (`SECOND_ONLY` of `abilities/parental_bond.gd`).
func held_for_second_blow(move: WgMove) -> bool:
	return strikes > 1 and struck == 0 and move.effect in _ParentalBond.SECOND_ONLY


## False if `move` fails as `user` uses it, "But it failed!" before it
## reaches any target (the reference's `move_usable_by_user`): one of
## `FIRST_TURN_ONLY` after its user's first turn out (`first_turn_out()`)
## or as Instruct has it used again; one of the `battle` config's
## `one_species_moves` from another species or form. A procedure
## adds its own test (Last Resort's).
func usable(battle: WgBattle, user: WgBattler, move: WgMove) -> bool:
	if (
		move.id in FIRST_TURN_ONLY
		and (not user.first_turn_out(battle.turn) or user.effect(&"instruct") != null)
	):
		return false
	var only: String = battle.config.one_species_moves.get(String(move.id), "")
	if only.is_empty():
		return true
	var parts := only.split("/")
	return (
		String(user.looks_like().species) == parts[0]
		and (parts.size() < 2 or user.look_form() == int(parts[1]))
	)


## What keeps `move` from being chosen by `user`, the events said when the
## player tries (`move_refusal()` of `battle_field.gd`); empty: nothing.
## Nothing drawn, said or changed: the menu and the AI ask it.
func refusal(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> Array[WgBattleEvent]:
	return []


## The move played when `user` uses `move`: `move` itself, or a copy of it
## changed (Weather Ball's type and power), never `move` changed. Its
## user's effects may still change its type (`use_move()` of `WgBattle`).
func played_move(_battle: WgBattle, _user: WgBattler, move: WgMove) -> WgMove:
	return move


## True if `move` of `user` has an added effect Sheer Force takes off, as
## the reference's `can_be_boosted?`: a damaging move whose statuses go to
## its target, all in `ADDED_STATUSES` or the game's own; or whose stages
## all lower its target's, or all raise its user's.
func has_added_effect(user: WgBattler, move: WgMove) -> bool:
	if move.category == WgMove.Category.STATUS:
		return false
	if not move.statuses.is_empty() and user not in status_targets(user, []):
		for given: Dictionary in move.statuses:
			var status := StringName(str(given.get("status", "")))
			if status not in ADDED_STATUSES and not own_statuses.has(status):
				return false
		return true
	if move.stat_changes.is_empty():
		return false
	var on_user := user in stat_targets(user, [])
	for change: Dictionary in move.stat_changes:
		if (int(change.get("stages", 0)) > 0) != on_user:
			return false
	return true


## Whether `move` reaches `target`, its words said if not: "" if it does,
## else why not (`immunity`, `blocked`, `accuracy`). Its immunity (its
## types', then an ability's: Levitate), then what keeps it off
## (Protect…), then its accuracy.
func reach(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> StringName:
	var values := {"pokemon": target.name()}
	if is_immune(battle, user, target, move) or _ability_immune(battle, user, target, move):
		battle.say("wg.battle.no_effect", values, target)
		return &"immunity"
	if _blocked(battle, user, target, move):
		return &"blocked"
	var chance := chance_on(battle, user, target, move)
	if _BattleFormulas.hits(battle, chance):
		return &""
	battle.say(
		"wg.battle.avoided" if chance > 0.0 else "wg.battle.failed_to_affect", values, target
	)
	if chance > 0.0:
		for effect in _BattleField.each_effects(battle, [user], false):
			effect.on_move_missed(battle, user, target, move)
	return &"accuracy"


## True if `move` cannot touch `target`: a powder move on another, of the
## Grass type, as the reference's (the whole move: Cotton Spore lowers
## nothing); one of its types does nothing to it (not a status move, nor
## on its user); or a status move of a Prankster on a Dark type of the
## other side (step 6e). The `rules` config may turn the first and the last
## off.
func is_immune(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if (
		move.has_flag(&"powder")
		and battle.rules.grass_powder_immunity
		and target.has_type(&"grass")
		and target != user
	):
		return true
	if move.category == WgMove.Category.STATUS:
		return (
			user.ability == &"prankster"
			and battle.rules.prankster_dark_immunity
			and target.side != user.side
			and target.has_type(&"dark")
		)
	return (
		target != user
		and _BattleFormulas.product(type_factors_of(battle, user, target, move)) == 0.0
	)


## `chance_of_hit()` as its draw reads it: -1 on a target that used Glaive
## Rush (`effects/glaive_rush.gd`), whatever the procedure, unless it is 0
## (a one-hit KO on a higher level).
func chance_on(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	var chance := chance_of_hit(battle, user, target, move)
	return -1.0 if chance > 0.0 and target.effect(&"glaive_rush") != null else chance


## The chance in 100 it reaches `target`; -1: it cannot miss.
## Its user aiming at it (Lock-On: `effects/lock_on.gd`) or copying the
## move by Me First (`effects/me_first.gd`), Blizzard in hail or snow
## (`SURE_IN_WEATHER`), Toxic from a Poison type (`SURE_FROM_TYPE`); a
## target lifted by Telekinesis (a one-hit KO has its own).
func chance_of_hit(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	if (
		aims(user, target)
		or user.effect(&"me_first") != null
		or target.effect(&"telekinesis") != null
	):
		return -1.0
	if SURE_FROM_TYPE.has(move.id) and user.has_type(SURE_FROM_TYPE[move.id]):
		return -1.0
	if SURE_IN_WEATHER.has(move.id) and _BattleField.feels(battle, SURE_IN_WEATHER[move.id]):
		return -1.0
	return _BattleFormulas.chance_of_hit(battle, user, target, move)


## True if `user` has taken aim at `target` (Lock-On: `effects/lock_on.gd`).
static func aims(user: WgBattler, target: WgBattler) -> bool:
	var lock := user.effect(&"lock_on") as _LockOn
	return lock != null and lock.target == target


## The key of words about `target`: `base`, then a target of the foe's
## side, wild (`.at_wild`) or a trainer's (`.at_foe`); `say()` of
## `WgBattle` about the user then adds its side's (Lock-On, Curse).
static func at_target(base: String, target: WgBattler) -> String:
	if target.side == 0:
		return base
	return base + (".at_wild" if target.wild else ".at_foe")


## Its power against `target` (the reference's `real_base_power`).
func power_of(_battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	return move.power


## Its damage on `target`, `critical` or not.
func damage_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove, critical: bool
) -> int:
	return _BattleFormulas.damage(
		battle,
		user,
		target,
		move,
		critical,
		power_of(battle, user, target, move),
		&"",
		true,
		type_factors_of(battle, user, target, move)
	)


## How hard it hits each of `target`'s types, in their order (its
## immunity, its damage, its effectiveness); twice on the type of
## `SUPER_EFFECTIVE_ON`.
func type_factors_of(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> Array[float]:
	var factors := _BattleFormulas.type_factors(battle, move.type, target, user)
	if SUPER_EFFECTIVE_ON.has(move.id):
		for index in factors.size():
			if target.types[index] == SUPER_EFFECTIVE_ON[move.id]:
				factors[index] = 2.0
	return factors


## How hard it hits `target`, its types against the target's (1: its
## words say nothing).
func effectiveness_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	return _BattleFormulas.product(type_factors_of(battle, user, target, move))


## True if its blow on `target` is a critical hit, drawn by its stage.
func is_critical(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	return _BattleFormulas.is_critical(battle, user, target, move)


## Says that `user` uses `move`, "{pokemon} used {move}!", once nothing
## stopped it and before its targets are looked at (the reference's
## `usage_message`): Bide says its own words.
func say_used(battle: WgBattle, user: WgBattler, move: WgMove) -> void:
	battle.say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)


## Its animation on `user` and `targets` (feature 47): an `animation`
## event the screen plays with the `battle_animations` config's files for
## its move; `part` `charge`, a two-turn move's first turn. Its
## procedure writes it after the accuracy and its effects, before the
## damage, again before each blow after the first.
func animate(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler], part := &""
) -> void:
	var event := WgBattleEvent.of(&"animation", user)
	event.what = move.id
	event.values = {"targets": targets.duplicate(), "part": part}
	battle.events.append(event)


## It reached `reached`, before its animation (the reference's
## `post_accuracy_check_move`): Poltergeist names their items, Fickle Beam
## draws its power.
func on_reached(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _reached: Array[WgBattler]
) -> void:
	pass


## True if its animation plays on `reached`: always but for a status move
## with statuses or stages of which none could apply, as the reference's.
func animation_plays(
	battle: WgBattle, user: WgBattler, move: WgMove, reached: Array[WgBattler]
) -> bool:
	if move.category != WgMove.Category.STATUS:
		return true
	if move.statuses.is_empty() and move.stat_changes.is_empty():
		return true
	for target in stat_targets(user, reached):
		for change: Dictionary in move.stat_changes:
			var stat := StringName(str(change.get("stat", "")))
			var stages := int(change.get("stages", 0))
			if _BattleStatuses.stage_changes(battle, target, stat, stages, user, move):
				return true
	for target in status_targets(user, reached):
		for given: Dictionary in move.statuses:
			var status := StringName(str(given.get("status", "")))
			if _BattleStatuses.status_works(battle, target, status, user, move):
				return true
	return false


## At the start of the turn, before any action, `user` is to use `move`
## this turn (`prepare()` of `battle_order.gd`): Focus Punch, Beak Blast
## and Shell Trap get ready.
func prepare(_battle: WgBattle, _user: WgBattler, _move: WgMove) -> void:
	pass


## It reached none of its `targets`: `reason` is `usable_by_user` (its
## user could not move: asleep, recharging…), `no_target` (all fainted),
## `immunity`, `blocked` (Protect…) or `accuracy`.
func on_failure(
	_battle: WgBattle,
	_user: WgBattler,
	_move: WgMove,
	_targets: Array[WgBattler],
	_reason: StringName
) -> void:
	pass


## Its damage; false stops the chain.
func deal_damage(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## Whether its added effect happens on `targets` (`proceed()` asks for
## each target alone, or once for all when it goes on its user).
func effect_working(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## Its status, one of the move's `statuses`, for each target: the first
## whose `chance` is above a draw of 0 to 99 less the chances before it,
## else the first, as the reference's (Tri Attack's third each), drawn for
## each target (the reference: once for all).
func deal_status(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.statuses.is_empty():
		return true
	for target in status_targets(user, targets):
		var roll := battle.random.randi_range(0, 99)
		var picked: Dictionary = move.statuses[0]
		for given: Dictionary in move.statuses:
			if int(given.get("chance", 0)) > roll:
				picked = given
				break
			roll -= int(given.get("chance", 0))
		_BattleStatuses.give_status(
			battle, target, StringName(str(picked.get("status", ""))), user, move
		)
	return true


## Its stages, each of the move's `stat_changes`. A status move changing
## only stages, on a target behind a doll: "But it failed!" for it.
func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	var changed := stat_targets(user, targets)
	if move.category == WgMove.Category.STATUS and move.statuses.is_empty():
		for target: WgBattler in changed.duplicate():
			if _Substitute.meets(user, target, move) and not move.stat_changes.is_empty():
				battle.say("wg.battle.failed")
				changed.erase(target)
	for change: Dictionary in move.stat_changes:
		for target in changed:
			_BattleStatuses.change_stage(
				battle,
				target,
				StringName(str(change.get("stat", ""))),
				int(change.get("stages", 0)),
				user,
				move
			)
	return true


## What it does of its own.
func deal_effect(
	_battle: WgBattle, _user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	return true


## One blow of `move` on `target`, as the reference's: a critical hit
## drawn, its damage, the HP lost with the critical hit's and (when
## `told`) the effectiveness' words, then a faint. The HP lost.
func hit(battle: WgBattle, user: WgBattler, move: WgMove, target: WgBattler, told := true) -> int:
	var critical := is_critical(battle, user, target, move)
	return _BattleFormulas.hurt_by_move(
		battle,
		user,
		move,
		target,
		damage_of(battle, user, target, move, critical),
		critical,
		effectiveness_of(battle, user, target, move),
		told
	)


## Who gets its status.
func status_targets(_user: WgBattler, targets: Array[WgBattler]) -> Array[WgBattler]:
	return targets


## True if its added effect goes on its user alone: its stages or its
## status (`self_stat`, `self_status`).
func _on_user(user: WgBattler) -> bool:
	return user in stat_targets(user, []) or user in status_targets(user, [])


## Who gets its stages.
func stat_targets(_user: WgBattler, targets: Array[WgBattler]) -> Array[WgBattler]:
	return targets


## True if an ability of `target` keeps `move` off it (Levitate, Sturdy),
## or one of its allies' that reaches allies (Aroma Veil), its banner
## shown; never on a move its user aims at itself. Each ability looks at
## `target` itself.
static func _ability_immune(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target == user:
		return false
	for effect in battle.each_effects([target]):
		if effect.on_move_ability_immunity(battle, user, target, move):
			return true
	return false


## True if an effect on `target` or `user` keeps `move` off `target`
## (Protect…), its words given.
static func _blocked(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	for effect in battle.each_effects([user, target]):
		if effect.on_move_prevention_target(battle, user, target, move):
			return true
	return false


## True if a doll took a blow of this action on `target`.
static func _doll_hit(battle: WgBattle, target: WgBattler) -> bool:
	for blow: Dictionary in battle.blows:
		if blow.get("target") == target and blow.has("substitute"):
			return true
	return false


## True if a blow of the move on `target` was kept off (Disguise).
static func _blow_kept_off(battle: WgBattle, target: WgBattler) -> bool:
	for blow: Dictionary in battle.blows:
		if blow.get("target") == target and blow.has("kept_off"):
			return true
	return false
