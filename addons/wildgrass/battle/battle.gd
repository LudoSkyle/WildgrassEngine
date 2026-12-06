## A battle's logic (feature 33): turns, moves, damage, statuses, running
## away. No node, no screen: each call returns what happened as
## `WgBattleEvent`s, which a screen plays; the screen answers what the
## logic waits for (`needs()`). Made by `Wildgrass.battles.create()`.
##
## As the reference's: its turn, its formulas and their rounding, its four
## seeded draws; better where it is wrong (feature 33's table).
class_name WgBattle
extends RefCounted

const _Log := preload("res://addons/wildgrass/core/log/log.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Sleep := preload("res://addons/wildgrass/battle/effects/sleep.gd")
const _Poison := preload("res://addons/wildgrass/battle/effects/poison.gd")
const _Toxic := preload("res://addons/wildgrass/battle/effects/toxic.gd")
const _Burn := preload("res://addons/wildgrass/battle/effects/burn.gd")
const _Paralysis := preload("res://addons/wildgrass/battle/effects/paralysis.gd")
const _Freeze := preload("res://addons/wildgrass/battle/effects/freeze.gd")
const _Confusion := preload("res://addons/wildgrass/battle/effects/confusion.gd")
const _Flinch := preload("res://addons/wildgrass/battle/effects/flinch.gd")
const _Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")

## The statuses a Pokémon keeps, and their effects.
const STATUS_EFFECTS: Dictionary[StringName, GDScript] = {
	&"sleep": _Sleep, &"poison": _Poison, &"toxic": _Toxic, &"burn": _Burn,
	&"paralysis": _Paralysis, &"freeze": _Freeze,
}
## The line of a stat's messages, after the change's (Studio's file 19).
const STAT_ORDER: Array[StringName] = [&"attack", &"defense", &"special_attack", &"special_defense", &"speed", &"accuracy", &"evasion"]
## A stat's change's key starts so: then the stat and the change.
const STAT_KEY := "wg.battle.stat."
## A stat's change, by stages: 1, 2, 3 or more, up then down.
const STAT_CHANGES: Array[StringName] = [&"rose", &"rose_sharply", &"rose_drastically", &"fell", &"fell_harshly", &"fell_severely"]
## The player's words sending a Pokémon out, by the foe's HP share: the
## first share it reaches, as the main games.
const GO_WORDS := [[0.7, ""], [0.4, ".in_charge"], [0.25, ".for_it"], [0.1, ".little_more"], [0.0, ".weak"]]
## Calling one back, by the share of the foe's HP taken since it came out
## (none: `.switch`): the first share it is under.
const COME_BACK_WORDS := [[0.25, ""], [0.5, ".enough"], [0.7, ".ok"], [INF, ".good_job"]]
## The words of a status cured by an item (step 4).
const CURED_WORDS: Dictionary[StringName, String] = {
	&"poison": "wg.battle.cured.poison", &"toxic": "wg.battle.cured.poison", &"burn": "wg.battle.cured.burn",
	&"paralysis": "wg.battle.cured.paralysis", &"freeze": "wg.battle.thawed", &"sleep": "wg.battle.woke_up",
}
## The order of actions: switches, items, then moves.
const BRACKETS: Dictionary[StringName, int] = {&"switch": 0, &"item": 1, &"move": 2}
## The moves a sleeping Pokémon still uses.
const SLEEPING_MOVES: Array[StringName] = [&"snore", &"sleep_talk"]

var setup: WgBattleSetup
var config: WgBattleConfig
## The four draws, as the reference's: damage, critical hits, accuracy,
## the rest. `seed_all()` seeds them.
var damage_random := RandomNumberGenerator.new()
var critical_random := RandomNumberGenerator.new()
var accuracy_random := RandomNumberGenerator.new()
var random := RandomNumberGenerator.new()
## The turn being played; 0 before the first.
var turn := 0
## &"" while it goes on; then `won`, `lost`, `fled`, `caught` (step 4).
var result: StringName = &""
## The player's tries to run away since its Pokémon last attacked.
var flee_tries := 0
## Each side's battlers, in party order.
var sides: Array[Array] = [[], []]
## The player's Pokémon that gained a level in this battle, in order: they
## may evolve once it ends (step 3).
var leveled: Array[WgPokemon] = []
@warning_ignore("shadowed_global_identifier")
var log: _Log
## The foe caught (step 4), and the ball that caught it; null if none.
var caught: WgBattler
var caught_ball: WgItem
## Each side's effects (Mist…), the player's then the foe's.
var side_effects: Array[Array] = [[], []]

var _types: _Types
var _moves: WgMovesService
var _procedures: WgBattlesService
var _events: Array[WgBattleEvent] = []
## The player's choice this turn; `lost` after a failed escape.
var _choice: WgBattleChoice
var _turn_lost := false
var _struggle: WgMove
## The battler whose action is being played: the one that knocks a
## Pokémon out; null at the end of a turn.
var _acting: WgBattler


func _init(battle_setup: WgBattleSetup, battle_config: WgBattleConfig, types: _Types, moves: WgMovesService, procedures: WgBattlesService, logger: _Log) -> void:
	setup = battle_setup
	config = battle_config
	_types = types
	_moves = moves
	_procedures = procedures
	log = logger
	for side in 2:
		for index in setup.sides[side].size():
			var pokemon: WgPokemon = setup.sides[side][index]
			var battler := WgBattler.of(pokemon, side, index)
			battler.wild = side == 1 and setup.kind == &"wild"
			if not battler.status.is_empty() and STATUS_EFFECTS.has(battler.status):
				battler.status_effect = STATUS_EFFECTS[battler.status].new(self, battler)
			sides[side].append(battler)


## Seeds the four draws from one number.
func seed_all(value: int) -> void:
	damage_random.seed = value
	critical_random.seed = value + 1
	accuracy_random.seed = value + 2
	random.seed = value + 3


## The battle starts: the foe appears, the player's first Pokémon is sent out.
func start() -> Array[WgBattleEvent]:
	var foe := _first_able(1)
	if foe != null:
		_send_out(foe, 0)
		var species := foe.pokemon.species_data()
		say("wg.wild.appeared", {"name": species.name if species != null else String(foe.pokemon.species)})
	var own := _first_able(0)
	if own != null:
		_send_out(own, 0)
		_say_go(own)
	_check_over()
	return _take_events()


func is_over() -> bool:
	return not result.is_empty()


## What the logic waits for: `{kind: none}` once over; `{kind: replace}`
## when the player's Pokémon fainted and another can come; else
## `{kind: choice, battler}`.
func needs() -> Dictionary:
	if is_over():
		return {"kind": &"none"}
	var own := active(0)
	if own == null or not own.is_alive():
		return {"kind": &"replace"}
	return {"kind": &"choice", "battler": own}


## The battler at `position` of `side`, alive or not; null if none.
func active(side: int, position := 0) -> WgBattler:
	for battler: WgBattler in sides[side]:
		if battler.position == position:
			return battler
	return null


## Those on the field, alive.
func fighting() -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for side in 2:
		for battler: WgBattler in sides[side]:
			if battler.on_field() and battler.is_alive():
				found.append(battler)
	return found


## The foes of `battler` on the field, alive.
func foes_of(battler: WgBattler) -> Array[WgBattler]:
	return fighting().filter(func(other: WgBattler) -> bool: return other.side != battler.side)


## The moves `battler` can choose: those with PP left.
func usable_moves(battler: WgBattler) -> Array[int]:
	var usable: Array[int] = []
	for index in battler.moves.size():
		if battler.moves[index].pp > 0:
			usable.append(index)
	return usable


## The player's choice for this turn. Running away is tried at once, as the
## reference's: refused, the player chooses again; failed, the turn is the
## foe's only. A move without PP is refused; with none at all, Struggle.
func choose(choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var own := active(0)
	if is_over() or own == null or not own.is_alive():
		return []
	match choice.kind:
		&"run":
			_flee(own)
		&"item":
			_choose_item(choice)
		&"switch":
			var next: WgBattler = sides[0][choice.party_index] if choice.party_index >= 0 and choice.party_index < sides[0].size() else null
			if next != null and next.is_alive() and not next.on_field():
				_choice = choice
		_:
			if usable_moves(own).is_empty():
				choice.move = -1
				_choice = choice
			elif choice.move < 0 or choice.move >= own.moves.size() or own.moves[choice.move].pp <= 0:
				say("wg.battle.no_pp")
			else:
				_choice = choice
	return _take_events()


## True once the player has chosen this turn (or lost it running away).
func has_chosen() -> bool:
	return _choice != null or _turn_lost


## Plays a turn: the foe chooses, every action in order, the end of turn.
func play_turn() -> Array[WgBattleEvent]:
	if is_over() or not has_chosen():
		return _take_events()
	turn += 1
	for battler in fighting():
		battler.last_battle_turn = turn
		battler.acted = false
		battler.attack_order = -1
	_meet()
	var actions: Array[Dictionary] = []
	if _choice != null:
		actions.append(_action(active(0), _choice))
	for foe: WgBattler in sides[1]:
		if foe.on_field() and foe.is_alive():
			actions.append(_action(foe, _wild_choice(foe)))
	actions.sort_custom(_before)
	var order := 0
	for action in actions:
		if action["choice"].kind == &"move":
			action["battler"].attack_order = order
			order += 1
	for action in actions:
		if is_over():
			break
		_act(action)
	_choice = null
	_turn_lost = false
	if not is_over():
		_end_turn()
	return _take_events()


## The player sends `party_index` out in place of its fainted Pokémon.
func replace(party_index: int) -> Array[WgBattleEvent]:
	var next: WgBattler = sides[0][party_index] if party_index >= 0 and party_index < sides[0].size() else null
	var gone := active(0)
	if next == null or not next.is_alive() or next.on_field() or (gone != null and gone.is_alive()):
		return []
	var position := 0
	if gone != null:
		gone.position = -1
	_send_out(next, position)
	_say_go(next)
	return _take_events()


# --- Items and catching (step 4) ------------------------------------------


## Why the bag's item `id` cannot be used now: a key, "" if it can.
## `party_index`: on that Pokémon of the player's (-1: not chosen yet, or a
## ball). The bag's battle mode says it and stays open; the party screen
## shows it as "Not able".
func item_refusal(id: StringName, party_index := -1) -> String:
	var item := item_of(id)
	var bag := _procedures.bag
	if item == null or not item.battle_usable or bag == null or not bag.has(id):
		return "wg.bag.not_now"
	match item.kind:
		&"ball":
			return "" if _procedures.has_room() else "wg.bag.no_room"
		&"fleeing":
			return "wg.bag.not_now" if setup.kind == &"trainer" or not setup.can_flee else ""
	var use := _procedures.item_use_of(item.kind)
	if use.is_empty():
		return "wg.bag.not_now"
	if party_index < 0:
		return ""
	if party_index >= sides[0].size():
		return "wg.bag.no_effect"
	var battler: WgBattler = sides[0][party_index]
	if battler.pokemon.is_egg():
		return "wg.bag.no_effect"
	var refusal: Callable = use["refusal"]
	return str(refusal.call(self, battler, item))


## What the item `id` is used on: `none` (a ball, a fleeing item: at once),
## `active` (the player's Pokémon on the field, an X item) or `party` (the
## Pokémon the party screen gives).
func item_target(id: StringName) -> StringName:
	var item := item_of(id)
	if item == null or item.kind in [&"ball", &"fleeing"]:
		return &"none"
	return &"active" if bool(_procedures.item_use_of(item.kind).get("active", false)) else &"party"


## The item `id` asks a move of the Pokémon chosen first (an Ether).
func item_asks_move(id: StringName) -> bool:
	var item := item_of(id)
	return item != null and bool(_procedures.item_use_of(item.kind).get("move", false))


## The item `id`, or null if the game has none.
func item_of(id: StringName) -> WgItem:
	var bag := _procedures.bag
	return bag.item(id) if bag != null and not id.is_empty() else null


## The name of the move `id`, for messages.
func move_name(id: StringName) -> String:
	var move: WgMove = _moves.find(id) if _moves != null and _moves.has(id) else null
	return move.name if move != null else String(id)


## `battler` gains `amount` HP, at most its most, with its words; the HP
## gained.
func restore_hp(battler: WgBattler, amount: int) -> int:
	var before := battler.hp
	var after := mini(before + amount, battler.max_hp)
	if after <= before:
		return 0
	var event := WgBattleEvent.of(&"hp", battler)
	event.from = before
	event.to = after
	battler.hp = after
	_events.append(event)
	say("wg.battle.hp_restored", {"pokemon": battler.name()}, battler)
	return after - before


## The effect of that name on `side`, else null.
func side_effect(side: int, effect_name: StringName) -> WgBattleEffect:
	for found: WgBattleEffect in side_effects[side]:
		if found.name == effect_name and not found.is_dead():
			return found
	return null


func add_side_effect(side: int, added: WgBattleEffect) -> void:
	side_effects[side].append(added)


## The player chose an item: refused, said; else it leaves the bag if used
## up. A ball or a fleeing item acts at once, as running away; another
## waits for its turn, in the items' place.
func _choose_item(choice: WgBattleChoice) -> void:
	var refusal := item_refusal(choice.item, choice.party_index)
	if not refusal.is_empty():
		say(refusal, {"player": setup.player})
		return
	var item := item_of(choice.item)
	if item.consumed:
		_procedures.bag.remove(item.id)
	match item.kind:
		&"ball":
			_throw(item)
		&"fleeing":
			say("wg.battle.item.fled", {"item": item.name})
			say("wg.battle.got_away")
			_finish(&"fled")
		_:
			_choice = choice


## "{player} used {item}.", then its kind's use on the Pokémon chosen. One
## that can no longer do anything: "But it had no effect!", the item back in
## the bag, as the reference's Dire Hit.
func _use_item(user: WgBattler, choice: WgBattleChoice) -> void:
	var item := item_of(choice.item)
	var target: WgBattler = sides[user.side][choice.party_index] if choice.party_index >= 0 and choice.party_index < sides[user.side].size() else null
	say("wg.battle.item.used", {"player": setup.player, "item": item.name if item != null else String(choice.item)})
	var use := _procedures.item_use_of(item.kind) if item != null else {}
	var worked := false
	if target != null and not use.is_empty():
		var refusal: Callable = use["refusal"]
		var used: Callable = use["use"]
		worked = str(refusal.call(self, target, item)).is_empty() and bool(used.call(self, target, item, choice.move))
	if not worked:
		say("wg.battle.item.no_effect")
		if item != null and item.consumed and _procedures.bag != null:
			_procedures.bag.add(item.id)


## A ball thrown at the foe: blocked (a trainer's Pokémon, a species that
## cannot be caught, the no-catch flag), its shakes, caught or not. Caught:
## "Gotcha!", the experience, the battle over. Else the foe's turn.
func _throw(ball: WgItem) -> void:
	var target := active(1)
	if target == null:
		return
	var event := WgBattleEvent.of(&"throw", target)
	event.what = ball.id
	var form := target.pokemon.form_data()
	if (setup.kind == &"trainer" and not bool(ball.data.get("thief", false))) or setup.no_catch or (form != null and form.catch_rate <= 0):
		event.values = {"shakes": 0, "caught": false, "critical": false, "blocked": true}
		_events.append(event)
		say("wg.battle.ball.blocked")
		if not config.blocked_ball_lost and ball.consumed:
			_procedures.bag.add(ball.id)
		_turn_lost = true
		return
	var thrown := _Catch.throw(self, target, ball, _procedures.catch_rules())
	thrown["blocked"] = false
	event.values = thrown
	event.to = int(thrown["shakes"])
	_events.append(event)
	if not bool(thrown["caught"]):
		say("wg.battle.ball.shake_%d" % int(thrown["shakes"]))
		_turn_lost = true
		return
	caught = target
	caught_ball = ball
	# What the battle did to it stays: its HP, its status, its PP.
	target.write_back()
	_events.append(WgBattleEvent.of(&"caught", target))
	say("wg.battle.caught", {"pokemon": target.name()})
	_give_experience()
	_finish(&"caught")


# --- What effects and procedures use -------------------------------------


## A message, its key the player's, a wild one's or a trainer's when it is
## about `about`.
func say(base_key: String, values := {}, about: WgBattler = null) -> void:
	_events.append(WgBattleEvent.message(about.key(base_key) if about != null else base_key, values, about))


## True `percent` times in 100, on the generic draw.
func chance(percent: float) -> bool:
	return random.randf() * 100.0 < percent


## Every effect on `battlers`, in the reference's order: theirs, then their
## statuses (later: positions, sides, the field, abilities, items).
func each_effects(battlers: Array[WgBattler]) -> Array[WgBattleEffect]:
	var found: Array[WgBattleEffect] = []
	for battler in battlers:
		for effect in battler.effects:
			if not effect.is_dead():
				found.append(effect)
	for battler in battlers:
		if battler.status_effect != null and not battler.status_effect.is_dead():
			found.append(battler.status_effect)
	for side in 2:
		if battlers.any(func(battler: WgBattler) -> bool: return battler.side == side):
			for effect: WgBattleEffect in side_effects[side]:
				if not effect.is_dead():
					found.append(effect)
	return found


## `battler` loses `amount` HP (at least 1, at most its HP); it may faint.
## `hit`: a move's, by its effectiveness (the event's `what`). The HP lost.
func hurt(battler: WgBattler, amount: int, hit := &"") -> int:
	if not battler.is_alive():
		return 0
	var lost := clampi(amount, 1, battler.hp)
	var event := WgBattleEvent.of(&"hp", battler)
	event.what = hit
	event.from = battler.hp
	battler.hp -= lost
	event.to = battler.hp
	_events.append(event)
	if battler.hp == 0:
		_faint(battler)
	return lost


## How hard `type` hits `battler`: each of its types' factors multiplied.
func type_factor(type: StringName, battler: WgBattler) -> float:
	if type.is_empty():
		return 1.0
	var factor := 1.0
	for defending in battler.types:
		factor *= _types.factor(type, [defending])
	return factor


## A stat as it counts now: its basis × its stage, then × each effect's
## modifier, rounded down at each step, as the reference's.
func stat_of(battler: WgBattler, stat: StringName) -> int:
	var value := floori(battler.basis(stat) * stage_factor(battler.stages.get(stat, 0)))
	for effect in each_effects([battler]):
		value = floori(value * effect.stat_modifier(stat))
	return value


## A stat's stage as a factor: `(2 + s) / 2` up, `2 / (2 - s)` down.
static func stage_factor(stage: int) -> float:
	return (2.0 + stage) / 2.0 if stage >= 0 else 2.0 / (2.0 - stage)


## Accuracy and evasion's: in thirds.
static func accuracy_factor(stage: int) -> float:
	return (3.0 + stage) / 3.0 if stage >= 0 else 3.0 / (3.0 - stage)


## True if `move` reaches `target`: the move's accuracy × one stage, the
## user's accuracy less the target's evasion, bounded (the reference
## multiplies the two apart). Never misses at 0 accuracy, nor on its user.
func hits(user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	if move.accuracy <= 0 or target == user:
		return true
	var stage := clampi(user.stages.get(&"accuracy", 0) - target.stages.get(&"evasion", 0), -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE)
	var chance_of_hit := move.accuracy * accuracy_factor(stage)
	return accuracy_random.randi_range(0, 99) < chance_of_hit


## True if `move` is a critical hit on `target`, by its stage.
func is_critical(user: WgBattler, target: WgBattler, move: WgMove) -> bool:
	var stage := move.critical_rate
	for effect in each_effects([user, target]):
		stage += effect.critical_count_modifier(user, target, move)
	if stage <= 0:
		return false
	var rates := config.critical_rates
	var rate := rates[mini(stage, rates.size() - 1)]
	return critical_random.randi_range(0, 99999) < rate


## The damage of `move` on `target`, the reference's formula and its
## rounding at each step: at least 1, at most the target's HP.
func damage(user: WgBattler, target: WgBattler, move: WgMove, critical: bool, power := -1) -> int:
	var physical := move.category == WgMove.Category.PHYSICAL
	var attack_stat := &"attack" if physical else &"special_attack"
	var defense_stat := &"defense" if physical else &"special_defense"
	var attack_stage: int = user.stages.get(attack_stat, 0)
	var defense_stage: int = target.stages.get(defense_stat, 0)
	if critical:
		attack_stage = maxi(attack_stage, 0)
		defense_stage = mini(defense_stage, 0)
	var attack := floori(user.basis(attack_stat) * stage_factor(attack_stage))
	for effect in each_effects([user]):
		attack = floori(attack * effect.stat_modifier(attack_stat))
	var defense := floori(target.basis(defense_stat) * stage_factor(defense_stage))
	for effect in each_effects([target]):
		defense = floori(defense * effect.stat_modifier(defense_stat))
	defense = maxi(defense, 1)
	var mod1 := 1.0
	for effect in each_effects([user, target]):
		mod1 *= effect.mod1_multiplier(user, target, move)
	@warning_ignore("integer_division")
	var dealt := user.level * 2 / 5 + 2
	dealt = floori(dealt * (move.power if power < 0 else power))
	@warning_ignore("integer_division")
	dealt = floori(dealt * attack) / 50
	dealt = floori(float(dealt) / defense)
	dealt = floori(dealt * mod1) + 2
	dealt = floori(dealt * (config.critical_factor if critical else 1.0))
	dealt *= damage_random.randi_range(config.random_min, config.random_max)
	@warning_ignore("integer_division")
	dealt /= 100
	if not move.type.is_empty() and user.has_type(move.type):
		dealt = floori(dealt * config.stab)
	if not move.type.is_empty():
		for defending in target.types:
			dealt = floori(dealt * _types.factor(move.type, [defending]))
	return clampi(dealt, 1, maxi(target.hp, 1))


## `move` hurts `target` by `amount`: its HP, the critical hit's and the
## effectiveness' words, its fainting.
func hurt_by_move(target: WgBattler, amount: int, critical: bool, effectiveness: float) -> void:
	hurt(target, amount, &"very_effective" if effectiveness > 1.0 else &"not_very_effective" if effectiveness < 1.0 else &"effective")
	if critical:
		say("wg.battle.critical")
	if effectiveness > 1.0:
		say("wg.battle.super_effective", {"pokemon": target.name()}, target)
	elif effectiveness > 0.0 and effectiveness < 1.0:
		say("wg.battle.not_very_effective", {"pokemon": target.name()}, target)


## Gives `status` to `target` (a status, `confusion` or `flinch`), unless
## something keeps it out; their words shown for a status move. True if
## given.
func give_status(target: WgBattler, status: StringName, launcher: WgBattler = null, move: WgMove = null) -> bool:
	if not target.is_alive():
		return false
	var told := move == null or move.category == WgMove.Category.STATUS
	for effect in each_effects([target]):
		if effect.on_status_prevention(self, target, status, launcher, move) == WgBattleEffect.PREVENT:
			return false
	match status:
		&"confusion":
			target.add_effect(_Confusion.new(self, target))
			say("wg.battle.confused", {"pokemon": target.name()}, target)
			return true
		&"flinch":
			if target.acted or target.attack_order < 0:
				return false
			target.add_effect(_Flinch.new(self, target))
			return true
	if not STATUS_EFFECTS.has(status):
		log.warn(&"battle", "unknown status '%s', not given" % status)
		return false
	var refused := _refusal(target, status, move)
	if not refused.is_empty():
		if told or status == &"sleep":
			say(refused, {"pokemon": target.name()}, target)
		return false
	target.status = status
	target.status_count = random.randi_range(config.sleep_min, config.sleep_max) if status == &"sleep" else 0
	target.status_effect = STATUS_EFFECTS[status].new(self, target)
	var event := WgBattleEvent.of(&"status", target)
	event.what = status
	_events.append(event)
	say("wg.battle.status." + status, {"pokemon": target.name()}, target)
	return true


## `battler`'s status ends; `told`: with its words (an item's, step 4).
func cure(battler: WgBattler, told := false) -> void:
	if battler.status.is_empty():
		return
	if told:
		say(CURED_WORDS.get(battler.status, "wg.battle.cured.poison"), {"pokemon": battler.name()}, battler)
	battler.status = &""
	battler.status_count = 0
	if battler.status_effect != null:
		battler.status_effect.kill()
	battler.status_effect = null
	var event := WgBattleEvent.of(&"status", battler)
	_events.append(event)


## Changes `target`'s `stat` by `stages`, bounded to ±6, with its words.
## True if it changed.
func change_stage(target: WgBattler, stat: StringName, stages: int, launcher: WgBattler = null, move: WgMove = null) -> bool:
	if stages == 0 or not target.is_alive() or not stat in WgBattler.STAGED:
		return false
	if stages < 0:
		for effect in each_effects([target]):
			if effect.on_stat_decrease_prevention(self, target, stat, stages, launcher, move) == WgBattleEffect.PREVENT:
				return false
	var now: int = target.stages[stat]
	var values := {"pokemon": target.name()}
	if stages > 0 and now >= WgBattler.MOST_STAGE:
		say(STAT_KEY + "%s.max" % stat, values, target)
		return false
	if stages < 0 and now <= -WgBattler.MOST_STAGE:
		say(STAT_KEY + "%s.min" % stat, values, target)
		return false
	var after := clampi(now + stages, -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE)
	target.stages[stat] = after
	var event := WgBattleEvent.of(&"stat", target)
	event.what = stat
	event.from = now
	event.to = after
	_events.append(event)
	var size := mini(absi(after - now), 3) - 1
	say(STAT_KEY + "%s.%s" % [stat, STAT_CHANGES[size + (0 if stages > 0 else 3)]], values, target)
	return true


## The move Struggle: the game's, else a typeless one of 50 power, its
## name the key `wg.battle.struggle`.
func struggle() -> WgMove:
	if _struggle == null:
		var found: WgMove = _moves.find(&"struggle") if _moves != null and _moves.has(&"struggle") else null
		_struggle = found.duplicate() if found != null else WgMove.new()
		if found == null:
			_struggle.id = &"struggle"
			_struggle.name = "wg.battle.struggle"
			_struggle.power = 50
		_struggle.type = &""
		_struggle.category = WgMove.Category.PHYSICAL
		_struggle.accuracy = 0
		_struggle.effect = &"struggle"
	return _struggle


# --- The turn --------------------------------------------------------------


func _action(battler: WgBattler, choice: WgBattleChoice) -> Dictionary:
	var move := _move_of(battler, choice)
	return {
		"battler": battler, "choice": choice, "move": move,
		"priority": move.priority if move != null else 0,
		"speed": stat_of(battler, &"speed"), "tie": random.randf(),
	}


## Switches first, then items, then moves by priority, then speed; a tie
## drawn.
static func _before(a: Dictionary, b: Dictionary) -> bool:
	var bracket_a: int = BRACKETS.get(a["choice"].kind, 2)
	var bracket_b: int = BRACKETS.get(b["choice"].kind, 2)
	if bracket_a != bracket_b:
		return bracket_a < bracket_b
	if a["priority"] != b["priority"]:
		return a["priority"] > b["priority"]
	if a["speed"] != b["speed"]:
		return a["speed"] > b["speed"]
	return a["tie"] < b["tie"]


func _move_of(battler: WgBattler, choice: WgBattleChoice) -> WgMove:
	if choice.kind != &"move":
		return null
	if choice.move < 0 or choice.move >= battler.moves.size():
		return struggle()
	var found: WgMove = _moves.find(battler.moves[choice.move].move) if _moves != null else null
	return found


func _act(action: Dictionary) -> void:
	var battler: WgBattler = action["battler"]
	var choice: WgBattleChoice = action["choice"]
	if not battler.on_field() or not battler.is_alive():
		return
	if choice.kind == &"switch":
		_switch(battler, sides[battler.side][choice.party_index])
		return
	if choice.kind == &"item":
		_use_item(battler, choice)
		_check_over()
		return
	var move: WgMove = action["move"]
	if move == null:
		log.warn(&"battle", "%s: unknown move '%s'" % [battler, battler.moves[choice.move].move])
		battler.acted = true
		return
	if battler.side == 0:
		flee_tries = 0
	_acting = battler
	use_move(battler, move, choice.move, choice.target_side, choice.target_position)
	_acting = null
	battler.acted = true
	_check_over()


## `user` uses `move` (its slot `slot`, -1: none) on the side and position
## aimed at: can it act, its PP, "used", its targets, then its procedure.
func use_move(user: WgBattler, move: WgMove, slot: int, target_side: int, target_position: int) -> void:
	var targets := _targets(user, move, target_side, target_position)
	for effect in each_effects([user]):
		if effect.on_move_prevention_user(self, user, targets, move) == WgBattleEffect.PREVENT:
			return
		if not user.is_alive():
			return
	if slot >= 0 and slot < user.moves.size():
		user.moves[slot].pp = maxi(user.moves[slot].pp - 1, 0)
	say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	targets = targets.filter(func(target: WgBattler) -> bool: return target.is_alive())
	if targets.is_empty():
		say("wg.battle.nothing")
		return
	_procedures.procedure_for(move).proceed(self, user, move, targets)


func _targets(user: WgBattler, move: WgMove, side: int, position: int) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	if move.target in [&"user", &"all_ally", &"user_or_adjacent_ally"]:
		found.append(user)
		return found
	var aimed := active(side, position)
	if aimed == null or not aimed.is_alive() or aimed == user:
		var foes := foes_of(user)
		aimed = foes[0] if not foes.is_empty() else null
	if aimed != null:
		found.append(aimed)
	return found


## The wild AI (the reference's level 0): a usable move at random; with none,
## Struggle.
func _wild_choice(battler: WgBattler) -> WgBattleChoice:
	var usable := usable_moves(battler)
	var index := usable[random.randi_range(0, usable.size() - 1)] if not usable.is_empty() else -1
	return WgBattleChoice.use(index, 0, 0)


func _switch(gone: WgBattler, next: WgBattler) -> void:
	if not next.is_alive() or next.on_field():
		return
	var position := gone.position
	var taken := gone.foe_share_seen - _foe_share()
	var word := ".switch"
	if taken > 0.0:
		for words: Array in COME_BACK_WORDS:
			if taken < words[0]:
				word = words[1]
				break
	say("wg.battle.come_back" + word, {"pokemon": gone.name()}, gone)
	_recall(gone)
	_send_out(next, position)
	_say_go(next)


## "Go! {pokemon}!" or another word by the foe's HP; that share is kept for
## its recall (the reference draws them by HP modulo 5 and 2: two never
## show).
func _say_go(battler: WgBattler) -> void:
	var share := _foe_share()
	battler.foe_share_seen = share
	for words: Array in GO_WORDS:
		if share >= words[0]:
			say("wg.battle.go" + words[1], {"pokemon": battler.name()}, battler)
			return


## The foe's HP share now: its first on the field; 1 with none.
func _foe_share() -> float:
	var foe := active(1)
	return float(foe.hp) / foe.max_hp if foe != null and foe.max_hp > 0 else 1.0


func _send_out(battler: WgBattler, position: int) -> void:
	battler.position = position
	battler.last_battle_turn = turn
	_events.append(WgBattleEvent.of(&"send_out", battler))
	_meet()


## Each of the player's Pokémon on the field meets each foe on the field.
func _meet() -> void:
	for own: WgBattler in sides[0]:
		if not own.on_field():
			continue
		for foe: WgBattler in sides[1]:
			if foe.on_field() and not foe in own.met:
				own.met.append(foe)


## Off the field: its stages and effects end; toxic's count starts again.
func _recall(battler: WgBattler) -> void:
	battler.position = -1
	battler.reset_stages()
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	if battler.status_effect != null and battler.status_effect.has_method(&"reset"):
		battler.status_effect.call(&"reset")
	_events.append(WgBattleEvent.of(&"recall", battler))


func _faint(battler: WgBattler) -> void:
	battler.status = &""
	battler.status_count = 0
	battler.status_effect = null
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	_events.append(WgBattleEvent.of(&"faint", battler))
	say("wg.battle.fainted", {"pokemon": battler.name()}, battler)
	if battler.side == 0:
		# Friendship lost, as the reference's: more to a foe far stronger.
		var by := _acting if _acting != null and _acting.side != battler.side else null
		var lost := 1
		if by != null and by.level - battler.level >= 30:
			lost = 5 if battler.pokemon.friendship < 200 else 10
		change_friendship(battler.pokemon, -lost)


## The end of turn: each effect's event, in the reference's order, those on
## the field by speed (a tie drawn); then every counter goes down; then the
## foe's fainted Pokémon are replaced.
func _end_turn() -> void:
	var order := fighting()
	var ties := {}
	for battler in order:
		ties[battler] = random.randf()
	order.sort_custom(func(a: WgBattler, b: WgBattler) -> bool:
		if a.basis(&"speed") != b.basis(&"speed"):
			return a.basis(&"speed") > b.basis(&"speed")
		return ties[a] < ties[b])
	for effect in each_effects(order):
		if is_over():
			return
		if effect.holder != null and not effect.holder.is_alive():
			continue
		effect.on_end_turn_event(self)
		_check_over()
	if is_over():
		return
	for side in 2:
		for battler: WgBattler in sides[side]:
			for effect in battler.effects:
				effect.count_down()
			battler.effects = battler.effects.filter(func(effect: WgBattleEffect) -> bool: return not effect.is_dead())
		for effect: WgBattleEffect in side_effects[side]:
			effect.count_down()
			if effect.is_dead():
				effect.on_delete(self)
		side_effects[side] = side_effects[side].filter(func(effect: WgBattleEffect) -> bool: return not effect.is_dead())
	var foe := active(1)
	if foe != null and not foe.is_alive():
		var next := _first_able(1)
		if next != null:
			foe.position = -1
			_send_out(next, 0)
	_check_over()


func _first_able(side: int) -> WgBattler:
	for battler: WgBattler in sides[side]:
		if battler.is_alive() and not battler.on_field() and not battler.pokemon.is_egg():
			return battler
	return null


## Ends the battle once a side has no Pokémon able to fight.
func _check_over() -> void:
	if is_over():
		return
	_give_experience()
	if not _able(0):
		_finish(&"lost")
	elif not _able(1):
		_finish(&"won")


func _able(side: int) -> bool:
	return sides[side].any(func(battler: WgBattler) -> bool: return battler.is_alive() and not battler.pokemon.is_egg())


# --- Experience (step 3) -------------------------------------------------------


## Each foe knocked out that has not given yet gives its experience and its
## EVs, as the reference's: right after the action, else at the end of the
## turn.
func _give_experience() -> void:
	for foe: WgBattler in sides[1]:
		if (foe.is_alive() and foe != caught) or foe.experience_given:
			continue
		foe.experience_given = true
		if not setup.experience:
			continue
		_give_evs(foe)
		var shared: Array[WgBattler] = []
		var shares := experience_shares(foe)
		for share: Array in shares:
			var receiver: WgBattler = share[0]
			var amount: int = share[1]
			if amount <= 0:
				continue
			if setup.exp_share and receiver.last_battle_turn != turn:
				shared.append(receiver)
				continue
			say("wg.battle.gained" + (".boosted" if share[2] else ""), {"pokemon": receiver.name(), "exp": amount, "plural": amount != 1})
			_grant(receiver, amount)
		if not shared.is_empty():
			say("wg.battle.gained.shared")
			for share: Array in shares:
				if share[0] in shared:
					_grant(share[0], share[1])


## Who gains what from `foe`: `[receiver, experience, boosted]` in party
## order, by the reference's formula and its three ways of sharing (the
## Exp. Share in the bag; without it the whole party; only those that met
## the foe or hold the Exp. Share when `hard_experience`).
func experience_shares(foe: WgBattler) -> Array[Array]:
	var receivers := _receivers(foe, true)
	var d := 5 if setup.scaled_experience else 7
	var form := foe.pokemon.form_data()
	var base := float(form.base_experience if form != null else 0) * foe.level * (1.5 if setup.kind == &"trainer" else 1.0)
	var holders := receivers.filter(func(receiver: WgBattler) -> bool: return _holds_exp_share(receiver)).size()
	var fought := clampi(receivers.filter(func(receiver: WgBattler) -> bool: return receiver.last_battle_turn == turn).size(), 1, 6)
	var share_factor := (10 if setup.scaled_experience else 14) * (holders + 1)
	var fought_factor := d * (2.0 if holders > 0 else 1.0) * fought
	var found: Array[Array] = []
	for receiver in receivers:
		var level_factor := 1.0
		if setup.scaled_experience:
			level_factor = pow((2.0 * foe.level + 10.0) / (foe.level + receiver.level + 10.0), 2.5)
		var boosted := String(receiver.held_item) in config.lucky_items or not receiver.pokemon.caught_by_player
		var exp := floori(base * level_factor * _experience_factor(receiver))
		var did_fight := receiver.last_battle_turn == turn
		var amount := 0
		if setup.exp_share:
			@warning_ignore("integer_division")
			amount = exp / ((1 if did_fight else 2) * d)
		elif not did_fight:
			@warning_ignore("integer_division")
			amount = exp / share_factor
		else:
			@warning_ignore("integer_division")
			amount = int(exp / fought_factor) + (exp / share_factor if _holds_exp_share(receiver) else 0)
		found.append([receiver, amount, boosted])
	return found


## The reference's `exp_multipliers`: the Lucky Egg, not caught by the
## player, friendship over 200, evolving by level now.
func _experience_factor(receiver: WgBattler) -> float:
	var factor := 1.0
	if String(receiver.held_item) in config.lucky_items:
		factor *= 1.5
	if not receiver.pokemon.caught_by_player:
		factor *= 1.5
	if receiver.pokemon.friendship > 200:
		factor *= 1.2
	if setup.evolves.is_valid() and bool(setup.evolves.call(receiver.pokemon)):
		factor *= 1.2
	return factor


## The player's Pokémon that gain from `foe`: alive, not eggs; for
## experience (`for_experience`) not at the level limit; when
## `hard_experience` without the Exp. Share in the bag, only those that met
## it or hold the Exp. Share.
func _receivers(foe: WgBattler, for_experience: bool) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for receiver: WgBattler in sides[0]:
		if not receiver.is_alive() or receiver.pokemon.is_egg():
			continue
		if for_experience and receiver.pokemon.maker != null and receiver.level >= receiver.pokemon.maker.level_limit:
			continue
		if setup.hard_experience and not setup.exp_share and not (foe in receiver.met or _holds_exp_share(receiver)):
			continue
		found.append(receiver)
	return found


func _holds_exp_share(battler: WgBattler) -> bool:
	return not config.exp_share_item.is_empty() and String(battler.held_item) == config.exp_share_item


## `foe`'s EVs to each that gains from it, at once as the reference's:
## doubled by the Macho Brace and the Pokérus, a Power item's bonus added;
## each stat capped, and the total, stat after stat.
func _give_evs(foe: WgBattler) -> void:
	var form := foe.pokemon.form_data()
	if form == null:
		return
	for receiver in _receivers(foe, false):
		var pokemon := receiver.pokemon
		var factor := 2 if String(receiver.held_item) in config.ev_doubling_items else 1
		if pokemon.pokerus > 0:
			factor *= 2
		var gains := {}
		for stat in WgPokemon.STATS:
			gains[stat] = int(form.effort.get(stat, 0)) * factor
		var bonus_stat := StringName(config.ev_items.get(String(receiver.held_item), ""))
		if gains.has(bonus_stat):
			gains[bonus_stat] += config.ev_item_bonus
		for stat in WgPokemon.STATS:
			var total := 0
			for counted: StringName in pokemon.evs:
				total += pokemon.evs[counted]
			var held: int = pokemon.evs.get(stat, 0)
			var added := clampi(gains[stat], 0, mini(setup.ev_limits[0] - held, setup.ev_limits[1] - total))
			if added > 0:
				pokemon.evs[stat] = held + added


## `receiver` gains `amount`: an experience event up to each level's
## threshold, then that level's event, its friendship and its moves to
## learn; the last experience event to where it stops. Its battler takes
## the new stats.
func _grant(receiver: WgBattler, amount: int) -> void:
	var pokemon := receiver.pokemon
	pokemon.hp = receiver.hp
	var from := pokemon.experience
	var grown := pokemon.gain_experience(amount)
	var form := pokemon.form_data()
	var curve := form.growth_rate if form != null else WgExperience.Growth.NORMAL
	for level: Dictionary in grown:
		var reached := WgExperience.total(curve, level["level"])
		_experience_event(receiver, from, reached)
		from = reached
		receiver.refresh()
		var gains := config.friendship_levels
		var gained := float(gains[0] if pokemon.friendship < 100 else (gains[1] if pokemon.friendship < 200 else gains[2]))
		gained *= config.friendship_balls.get(String(pokemon.ball), 1.0)
		gained *= config.friendship_items.get(String(receiver.held_item), 1.0)
		change_friendship(pokemon, floori(gained))
		var shown := WgBattleEvent.of(&"level", receiver)
		shown.from = level["level"] - 1
		shown.to = level["level"]
		shown.values = {"before": level["before"], "after": level["after"]}
		_events.append(shown)
		for move in form.moves_at(level["level"]) if form != null else ([] as Array[StringName]):
			if not pokemon.knows(move):
				var learnt := WgBattleEvent.of(&"learn", receiver)
				learnt.what = move
				_events.append(learnt)
		if not pokemon in leveled:
			leveled.append(pokemon)
	if pokemon.experience > from or grown.is_empty():
		_experience_event(receiver, from, pokemon.experience)


func _experience_event(receiver: WgBattler, from: int, to: int) -> void:
	var event := WgBattleEvent.of(&"experience", receiver)
	event.from = from
	event.to = to
	_events.append(event)


## Changes `pokemon`'s friendship by `amount`, kept in 0–255.
static func change_friendship(pokemon: WgPokemon, amount: int) -> void:
	pokemon.friendship = clampi(pokemon.friendship + amount, 0, 255)


func _finish(how: StringName) -> void:
	result = how
	write_back_party()


## Writes back on the party's Pokémon what the battle keeps (HP, status,
## PP, held item): done at the end; a screen showing the party during the
## battle does it first.
func write_back_party() -> void:
	for battler: WgBattler in sides[0]:
		battler.write_back()


## Running away, as the reference's: refused in a trainer's battle or when
## not allowed; always with a Ghost; else by speed (stages not counted).
func _flee(own: WgBattler) -> void:
	if setup.kind == &"trainer":
		say("wg.battle.no_running")
		return
	if not setup.can_flee:
		say("wg.battle.cannot_escape")
		return
	var foe := active(1)
	var fled := own.has_type(&"ghost")
	if not fled:
		var speed := own.basis(&"speed")
		var foe_speed := maxi(foe.basis(&"speed") if foe != null else 0, 4)
		@warning_ignore("integer_division")
		fled = speed > foe_speed or random.randi_range(0, 255) < speed * config.flee_speed / (foe_speed / 4) + config.flee_try * flee_tries
		flee_tries += 1
	if fled:
		say("wg.battle.got_away")
		_finish(&"fled")
	else:
		say("wg.battle.no_escape")
		_turn_lost = true


## Why `target` cannot have `status`: a message key, or "" if it can.
func _refusal(target: WgBattler, status: StringName, move: WgMove) -> String:
	if move != null and move.has_flag(&"powder") and target.has_type(&"grass"):
		return "wg.battle.unaffected"
	match status:
		&"sleep":
			return "wg.battle.stays_awake" if not target.status.is_empty() else ""
		&"freeze":
			return "wg.battle.cannot.freeze" if not target.status.is_empty() or target.has_type(&"ice") else ""
		&"poison", &"toxic":
			return "wg.battle.cannot.poison" if not target.status.is_empty() or target.has_type(&"poison") or target.has_type(&"steel") else ""
		&"paralysis":
			if move != null and move.id == &"thunder_wave" and target.has_type(&"ground"):
				return "wg.battle.cannot.paralysis"
			return "wg.battle.cannot.paralysis" if not target.status.is_empty() or target.has_type(&"electric") else ""
		&"burn":
			return "wg.battle.cannot.burn" if not target.status.is_empty() or target.has_type(&"fire") else ""
	return ""


func _take_events() -> Array[WgBattleEvent]:
	var taken := _events
	_events = []
	return taken
