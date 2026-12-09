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
const _Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")

## The statuses a Pokémon keeps, and their effects.
const STATUS_EFFECTS: Dictionary[StringName, GDScript] = {
	&"sleep": _Sleep,
	&"poison": _Poison,
	&"toxic": _Toxic,
	&"burn": _Burn,
	&"paralysis": _Paralysis,
	&"freeze": _Freeze,
}
## The line of a stat's messages, after the change's (Studio's file 19).
const STAT_ORDER: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed", &"accuracy", &"evasion"
]
## A stat's change's key starts so: then the stat and the change.
const STAT_KEY := "wg.battle.stat."
## A stat's change, by stages: 1, 2, 3 or more, up then down.
const STAT_CHANGES: Array[StringName] = [
	&"rose", &"rose_sharply", &"rose_drastically", &"fell", &"fell_harshly", &"fell_severely"
]
## The player's words sending a Pokémon out, by the foe's HP share: the
## first share it reaches, as the main games.
const GO_WORDS := [
	[0.7, ""], [0.4, ".in_charge"], [0.25, ".for_it"], [0.1, ".little_more"], [0.0, ".weak"]
]
## Calling one back, by the share of the foe's HP taken since it came out
## (none: `.switch`): the first share it is under.
const COME_BACK_WORDS := [[0.25, ""], [0.5, ".enough"], [0.7, ".ok"], [INF, ".good_job"]]
## The words of a status cured by an item (step 4).
const CURED_WORDS: Dictionary[StringName, String] = {
	&"poison": "wg.battle.cured.poison",
	&"toxic": "wg.battle.cured.poison",
	&"burn": "wg.battle.cured.burn",
	&"paralysis": "wg.battle.cured.paralysis",
	&"freeze": "wg.battle.thawed",
	&"sleep": "wg.battle.woke_up",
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
## &"" while it goes on; then `won`, `lost`, `fled`, `caught` (step 4),
## `blown_away` (a wild Pokémon roared away, step 5f).
var result: StringName = &""
## The money won from the trainer once won (step 7).
var prize := 0
## The trainer's Pokémon coming next while the player is asked to switch
## (step 7c); null otherwise.
var offered: WgBattler
## The player's tries to run away since its Pokémon last attacked.
var flee_tries := 0
## Each side's battlers, in party order.
var sides: Array[Array] = [[], []]
## The player's Pokémon that gained a level in this battle, in order: they
## may evolve once it ends (step 3).
var leveled: Array[WgPokemon] = []
@warning_ignore("shadowed_global_identifier") var log: _Log
## The foe caught (step 4), and the ball that caught it; null if none.
var caught: WgBattler
var caught_ball: WgItem
## Each side's effects (Mist…), the player's then the foe's.
var side_effects: Array[Array] = [[], []]
## The field's effects, every Pokémon's (Mud Sport…).
var field_effects: Array[WgBattleEffect] = []
## The weather (rain…); null: none.
var weather: WgBattleEffect
## The terrain (Electric Terrain…); null: none.
var terrain: WgBattleEffect
## The switches the action just played asked for, made right after it, as
## the reference's: `{who}` leaves, its trainer choosing who comes (U-turn;
## the player: `needs()` asks, `replace()` goes on); `{who, dragged: true}`
## leaves, one of its side drawn to come (Roar); `{who, away: true}` is
## blown away, the battle over (Roar on a wild Pokémon).
var switch_requests: Array[Dictionary] = []
## The services the battle reads, for its helpers (`battle_*.gd`): the
## types' chart, the moves, the battles' procedures and item uses.
var types: _Types
var moves: WgMovesService
var procedures: WgBattlesService
## What happened since the last call, not yet given to the screen: the
## battle and its helpers add to it.
var events: Array[WgBattleEvent] = []

## The player's choice this turn; `lost` after a failed escape.
var _choice: WgBattleChoice
var _turn_lost := false
var _struggle: WgMove
## The battler whose action is being played: the one that knocks a
## Pokémon out; null at the end of a turn.
var _acting: WgBattler
## The player's Pokémon leaving in the middle of a turn (U-turn), and the
## actions left: the turn goes on once the player has chosen who comes.
var _leaving: WgBattler
var _rest: Array[Dictionary] = []


func _init(
	battle_setup: WgBattleSetup,
	battle_config: WgBattleConfig,
	battle_types: _Types,
	battle_moves: WgMovesService,
	battle_procedures: WgBattlesService,
	logger: _Log
) -> void:
	setup = battle_setup
	config = battle_config
	types = battle_types
	moves = battle_moves
	procedures = battle_procedures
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
		_BattleTrainer.challenge(self)
		_send_out(foe, 0)
		_BattleTrainer.came(self, foe, true)
	var own := _first_able(0)
	if own != null:
		_send_out(own, 0)
		_say_go(own)
	_BattleField.start(self)
	_check_over()
	return _take_events()


func is_over() -> bool:
	return not result.is_empty()


## What the logic waits for: `{kind: none}` once over; `{kind: offer,
## battler}` while the player is asked to switch before the trainer sends
## `battler` (`replace()` answers); `{kind: replace}` when the player's
## Pokémon fainted or leaves in the middle of a turn (U-turn) and another
## can come; else `{kind: choice, battler}`.
func needs() -> Dictionary:
	if is_over():
		return {"kind": &"none"}
	if offered != null:
		return {"kind": &"offer", "battler": offered}
	var own := active(0)
	if _leaving != null or own == null or not own.is_alive():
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


## The moves `battler` can choose: those with PP left that no effect
## refuses (`move_refusal()` of `battle_field.gd`: a Choice item, Disable).
func usable_moves(battler: WgBattler) -> Array[int]:
	var usable: Array[int] = []
	for index in battler.moves.size():
		if battler.moves[index].pp > 0 and _refusal(battler, index).is_empty():
			usable.append(index)
	return usable


func _refusal(battler: WgBattler, index: int) -> Array[WgBattleEvent]:
	var move: WgMove = moves.find(battler.moves[index].move) if moves != null else null
	return _BattleField.move_refusal(self, battler, move) if move != null else []


## The player's choice for this turn. Running away is tried at once, as the
## reference's: refused, the player chooses again; failed, the turn is the
## foe's only. A switch is refused while an effect holds the Pokémon in
## (Wrap). A move without PP is refused, or one an effect refuses (its
## words said); with none left, Struggle.
func choose(choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var own := active(0)
	if is_over() or _leaving != null or own == null or not own.is_alive():
		return []
	match choice.kind:
		&"run":
			_flee(own)
		&"item":
			_choose_item(choice)
		&"switch":
			var next: WgBattler = (
				sides[0][choice.party_index]
				if choice.party_index >= 0 and choice.party_index < sides[0].size()
				else null
			)
			if next != null and next.is_alive() and not next.on_field() and not _held(own, false):
				_choice = choice
		_:
			if usable_moves(own).is_empty():
				choice.move = -1
				_choice = choice
			elif (
				choice.move < 0 or choice.move >= own.moves.size() or own.moves[choice.move].pp <= 0
			):
				say("wg.battle.no_pp")
			elif not _refusal(own, choice.move).is_empty():
				events.append_array(_refusal(own, choice.move))
			else:
				_choice = choice
	return _take_events()


## True once the player has chosen this turn (or lost it running away),
## or an effect chooses for it (a two-turn move's second turn).
func has_chosen() -> bool:
	return _choice != null or _turn_lost or _forced(active(0)) != null


## Plays a turn: the foe chooses, every action in order, the end of turn.
func play_turn() -> Array[WgBattleEvent]:
	if is_over() or _leaving != null or offered != null or not has_chosen():
		return _take_events()
	turn += 1
	for battler in fighting():
		battler.last_battle_turn = turn
		battler.acted = false
		battler.attack_order = -1
	_meet()
	var actions: Array[Dictionary] = []
	var own_choice := _forced(active(0))
	if own_choice == null:
		own_choice = _choice
	if own_choice != null:
		actions.append(_action(active(0), own_choice))
	for foe: WgBattler in sides[1]:
		if foe.on_field() and foe.is_alive():
			var forced := _forced(foe)
			actions.append(_action(foe, forced if forced != null else _BattleAi.choose(self, foe)))
	actions.sort_custom(_before)
	var order := 0
	for action in actions:
		if action["choice"].kind == &"move":
			action["battler"].attack_order = order
			order += 1
	_play_actions(actions)
	return _take_events()


## Plays `actions`, then the end of turn; stops for the player's choice
## when its Pokémon leaves (U-turn), the actions left kept.
func _play_actions(actions: Array[Dictionary]) -> void:
	for index in actions.size():
		if is_over():
			break
		_act(actions[index])
		for effect in each_effects(fighting()):
			effect.on_post_action_event(self)
		if _switch_as_asked():
			_rest = actions.slice(index + 1)
			return
	_choice = null
	_turn_lost = false
	if not is_over():
		_end_turn()


## The player sends `party_index` out in place of its fainted Pokémon, or
## of the one leaving in the middle of a turn (U-turn): the turn goes on.
## Asked to switch (`needs()`'s `offer`), -1 answers no.
func replace(party_index: int) -> Array[WgBattleEvent]:
	if offered != null:
		return _BattleTrainer.answer(self, party_index)
	var next: WgBattler = (
		sides[0][party_index] if party_index >= 0 and party_index < sides[0].size() else null
	)
	var gone := active(0)
	if (
		next == null
		or not next.is_alive()
		or next.on_field()
		or next.pokemon.is_egg()
		or (gone != null and gone.is_alive() and gone != _leaving)
	):
		return []
	if _leaving != null:
		_leaving = null
		_switch(gone, next)
		var rest := _rest
		_rest = []
		_play_actions(rest)
		return _take_events()
	var position := 0
	if gone != null:
		gone.position = -1
	_send_out(next, position)
	_say_go(next)
	_BattleField.enter(self, gone, next)
	return _take_events()


# --- Items and catching (step 4) ------------------------------------------


## The player chose an item: refused, said; else it leaves the bag if used
## up. A ball or a fleeing item acts at once, as running away; another
## waits for its turn, in the items' place.
func _choose_item(choice: WgBattleChoice) -> void:
	var refusal := _BattleBag.item_refusal(self, choice.item, choice.party_index)
	if not refusal.is_empty():
		say(refusal, {"player": setup.player})
		return
	var item := _BattleBag.item_of(self, choice.item)
	if item.consumed:
		procedures.bag.remove(item.id)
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
	var item := _BattleBag.item_of(self, choice.item)
	var target: WgBattler = (
		sides[user.side][choice.party_index]
		if choice.party_index >= 0 and choice.party_index < sides[user.side].size()
		else null
	)
	_BattleTrainer.used_item(self, user, item.name if item != null else String(choice.item))
	var use := procedures.item_use_of(item.kind) if item != null else {}
	var worked := false
	if target != null and not use.is_empty():
		var refusal: Callable = use["refusal"]
		var used: Callable = use["use"]
		worked = (
			str(refusal.call(self, target, item)).is_empty()
			and bool(used.call(self, target, item, choice.move))
		)
	if not worked:
		say("wg.battle.item.no_effect")
		if item != null and item.consumed and procedures.bag != null and user.side == 0:
			procedures.bag.add(item.id)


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
	if (
		(setup.kind == &"trainer" and not bool(ball.data.get("thief", false)))
		or setup.no_catch
		or (form != null and form.catch_rate <= 0)
	):
		event.values = {"shakes": 0, "caught": false, "critical": false, "blocked": true}
		events.append(event)
		say("wg.battle.ball.blocked")
		if not config.blocked_ball_lost and ball.consumed:
			procedures.bag.add(ball.id)
		_turn_lost = true
		return
	var thrown := _Catch.throw(self, target, ball, procedures.catch_rules())
	thrown["blocked"] = false
	event.values = thrown
	event.to = int(thrown["shakes"])
	events.append(event)
	if not bool(thrown["caught"]):
		say("wg.battle.ball.shake_%d" % int(thrown["shakes"]))
		_turn_lost = true
		return
	caught = target
	caught_ball = ball
	# What the battle did to it stays: its HP, its status, its PP.
	target.write_back()
	events.append(WgBattleEvent.of(&"caught", target))
	say("wg.battle.caught", {"pokemon": target.name()})
	_BattleExperience.give_experience(self)
	_finish(&"caught")


# --- What effects and procedures use -------------------------------------


## A message, its key the player's, a wild one's or a trainer's when it is
## about `about`.
func say(base_key: String, values := {}, about: WgBattler = null) -> void:
	events.append(
		WgBattleEvent.message(about.key(base_key) if about != null else base_key, values, about)
	)


## Every effect on `battlers`, in the reference's order (`battle_field.gd`).
func each_effects(battlers: Array[WgBattler]) -> Array[WgBattleEffect]:
	return _BattleField.each_effects(self, battlers)


## `battler` loses `amount` HP (at most its HP; 0 only when asked: False
## Swipe on a Pokémon at 1 HP); it may faint.
## `hit`: a move's, by its effectiveness (the event's `what`). `said`
## comes between the HP and a faint, as the reference's (a critical hit's
## words). The HP lost.
func hurt(battler: WgBattler, amount: int, hit := &"", said: Array[WgBattleEvent] = []) -> int:
	if not battler.is_alive():
		return 0
	var lost := clampi(amount, 0, battler.hp)
	var event := WgBattleEvent.of(&"hp", battler)
	event.what = hit
	event.from = battler.hp
	battler.hp -= lost
	event.to = battler.hp
	events.append(event)
	events.append_array(said)
	if battler.hp == 0:
		_faint(battler)
	return lost


## The damage of `move` on `target`, the reference's formula and its
## rounding at each step: at least 1, at most the target's HP. `power`:
## the move's, unless given; `defended`: the target's stat it hits
## (Psyshock's defense), else its category's; `defense_stages` false
## leaves that stat's stages out (Sacred Sword); `factors`: how hard it
## hits each of the target's types, else as its effects say
## (`type_factors()` of the formulas).
func damage(
	user: WgBattler,
	target: WgBattler,
	move: WgMove,
	critical: bool,
	power := -1,
	defended := &"",
	defense_stages := true,
	factors: Array[float] = []
) -> int:
	var physical := move.category == WgMove.Category.PHYSICAL
	var attack_stat := &"attack" if physical else &"special_attack"
	var defense_stat := (
		defended if not defended.is_empty() else &"defense" if physical else &"special_defense"
	)
	var attack_stage: int = user.stages.get(attack_stat, 0)
	var defense_stage: int = target.stages.get(defense_stat, 0) if defense_stages else 0
	if critical:
		attack_stage = maxi(attack_stage, 0)
		defense_stage = mini(defense_stage, 0)
	var attack := floori(user.basis(attack_stat) * _BattleFormulas.stage_factor(attack_stage))
	for effect in each_effects([user]):
		attack = floori(attack * effect.stat_modifier(attack_stat))
	var defense := floori(target.basis(defense_stat) * _BattleFormulas.stage_factor(defense_stage))
	for effect in each_effects([target]):
		defense = floori(defense * effect.stat_modifier(defense_stat))
	var both := each_effects([user, target])
	for effect in both:
		attack = floori(attack * effect.attack_multiplier(user, target, move, attack_stat))
		defense = floori(defense * effect.defense_multiplier(user, target, move, defense_stat))
	defense = maxi(defense, 1)
	var mod1 := 1.0
	var own_power := move.power if power < 0 else power
	var base_power := own_power
	for effect in both:
		mod1 *= effect.mod1_multiplier(user, target, move, critical)
		base_power = floori(
			base_power * effect.base_power_multiplier(user, target, move, own_power)
		)
	@warning_ignore("integer_division")
	var dealt := user.level * 2 / 5 + 2
	dealt = floori(dealt * base_power)
	@warning_ignore("integer_division")
	dealt = floori(dealt * attack) / 50
	dealt = floori(float(dealt) / defense)
	dealt = floori(dealt * mod1) + 2
	if critical:
		dealt = floori(dealt * config.critical_factor)
		# Sniper: × 1.5 more, as the reference's.
		if user.ability == &"sniper":
			dealt = floori(dealt * 1.5)
	for effect in both:
		dealt = floori(dealt * effect.mod2_multiplier(user, target, move))
	dealt *= damage_random.randi_range(config.random_min, config.random_max)
	@warning_ignore("integer_division")
	dealt /= 100
	if not move.type.is_empty() and user.has_type(move.type):
		# Adaptability: × 2, as the reference's (step 6e).
		dealt = floori(dealt * (2.0 if user.ability == &"adaptability" else config.stab))
	if factors.is_empty():
		factors = _BattleFormulas.type_factors(self, move.type, target)
	for factor in factors:
		dealt = floori(dealt * factor)
	dealt = floori(dealt * _BattleFormulas.mod3(both, user, target, move, factors))
	return clampi(dealt, 1, maxi(target.hp, 1))


## `battler`'s status ends; `told`: with its words (an item's, step 4).
func cure(battler: WgBattler, told := false) -> void:
	if battler.status.is_empty():
		return
	if told:
		say(
			CURED_WORDS.get(battler.status, "wg.battle.cured.poison"),
			{"pokemon": battler.name()},
			battler
		)
	battler.status = &""
	battler.status_count = 0
	if battler.status_effect != null:
		battler.status_effect.kill()
	battler.status_effect = null
	var event := WgBattleEvent.of(&"status", battler)
	events.append(event)


## The move Struggle: the game's, else a typeless one of 50 power, its
## name the key `wg.battle.struggle`.
func struggle() -> WgMove:
	if _struggle == null:
		var found: WgMove = (
			moves.find(&"struggle") if moves != null and moves.has(&"struggle") else null
		)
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
		"battler": battler,
		"choice": choice,
		"move": move,
		"priority": _BattleField.priority_of(self, battler, move) if move != null else 0,
		"speed": _BattleFormulas.stat_of(self, battler, &"speed"),
		"tie": random.randf(),
		"first": _BattleField.first_in_priority(self, battler, move) if move != null else [],
	}


## Switches first, then items, then moves by priority, then the ones an
## effect lets go first (Quick Claw), then speed; a tie drawn.
static func _before(a: Dictionary, b: Dictionary) -> bool:
	var bracket_a: int = BRACKETS.get(a["choice"].kind, 2)
	var bracket_b: int = BRACKETS.get(b["choice"].kind, 2)
	if bracket_a != bracket_b:
		return bracket_a < bracket_b
	if a["priority"] != b["priority"]:
		return a["priority"] > b["priority"]
	var first_a: Array = a["first"]
	var first_b: Array = b["first"]
	if first_a.is_empty() != first_b.is_empty():
		return not first_a.is_empty()
	if a["speed"] != b["speed"]:
		return a["speed"] > b["speed"]
	return a["tie"] < b["tie"]


func _move_of(battler: WgBattler, choice: WgBattleChoice) -> WgMove:
	if choice.kind != &"move":
		return null
	if choice.forced != null:
		return choice.forced
	if choice.move < 0 or choice.move >= battler.moves.size():
		return struggle()
	var found: WgMove = moves.find(battler.moves[choice.move].move) if moves != null else null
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
	var first: Array = action["first"]
	events.append_array(first)
	_acting = battler
	use_move(battler, move, choice.move, choice.target_side, choice.target_position)
	_acting = null
	battler.acted = true
	_check_over()


## `user` uses `move` (its slot `slot`, -1: none) on the side and position
## aimed at: can it act, its PP, "used", its targets, then its procedure
## plays it as changed (`played()` of `battle_field.gd`), its user
## remembering `move`.
## Not `stoppable`, nothing stops it (a move Mirror Move uses).
func use_move(
	user: WgBattler,
	move: WgMove,
	slot: int,
	target_side: int,
	target_position: int,
	stoppable := true
) -> void:
	var targets := _targets(user, move, target_side, target_position)
	var procedure := procedures.procedure_for(move)
	var stoppers: Array[WgBattler] = []
	if stoppable:
		stoppers.append(user)
	for effect in each_effects(stoppers):
		if effect.on_move_prevention_user(self, user, targets, move) == WgBattleEffect.PREVENT:
			procedure.on_failure(self, user, move, targets, &"usable_by_user")
			user.remember(move, turn, false)
			return
		if not user.is_alive():
			return
	if slot >= 0 and slot < user.moves.size():
		user.moves[slot].pp = maxi(user.moves[slot].pp - 1, 0)
	say("wg.battle.used", {"pokemon": user.name(), "move": move.name}, user)
	targets = targets.filter(func(target: WgBattler) -> bool: return target.is_alive())
	if targets.is_empty():
		say("wg.battle.nothing")
		procedure.on_failure(self, user, move, targets, &"no_target")
		user.remember(move, turn, false)
		return
	var played := _BattleField.played(self, procedure, user, move, targets)
	user.remember(move, turn, procedure.proceed(self, user, played, targets))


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
	if gone.side == 0:
		say("wg.battle.come_back" + word, {"pokemon": gone.name()}, gone)
	else:
		_BattleTrainer.withdrew(self, gone)
	_recall(gone)
	_send_out(next, position)
	if next.side == 0:
		_say_go(next)
	else:
		_BattleTrainer.came(self, next)
	_BattleField.enter(self, gone, next)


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


## `battler` comes on the field at `position`. A foe is seen in the
## Pokédex as it comes: a trainer's each one.
func _send_out(battler: WgBattler, position: int) -> void:
	battler.position = position
	battler.last_battle_turn = turn
	battler.came_out = turn
	if battler.side == 1 and procedures != null and procedures.pokedex != null:
		procedures.pokedex.see(battler.pokemon.species, battler.pokemon.form)
	events.append(WgBattleEvent.of(&"send_out", battler))
	_meet()


## Each of the player's Pokémon on the field meets each foe on the field.
func _meet() -> void:
	for own: WgBattler in sides[0]:
		if not own.on_field():
			continue
		for foe: WgBattler in sides[1]:
			if foe.on_field() and not foe in own.met:
				own.met.append(foe)


## Off the field: its stages, effects and type added end; toxic's count
## starts again.
func _recall(battler: WgBattler) -> void:
	battler.position = -1
	battler.reset_stages()
	battler.add_type(&"")
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	if battler.status_effect != null and battler.status_effect.has_method(&"reset"):
		battler.status_effect.call(&"reset")
	events.append(WgBattleEvent.of(&"recall", battler))


func _faint(battler: WgBattler) -> void:
	battler.status = &""
	battler.status_count = 0
	battler.status_effect = null
	battler.add_type(&"")
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	events.append(WgBattleEvent.of(&"faint", battler))
	say("wg.battle.fainted", {"pokemon": battler.name()}, battler)
	if battler.side == 0:
		# Friendship lost, as the reference's: more to a foe far stronger.
		var by := _acting if _acting != null and _acting.side != battler.side else null
		var lost := 1
		if by != null and by.level - battler.level >= 30:
			lost = 5 if battler.pokemon.friendship < 200 else 10
		battler.pokemon.friendship -= lost


## The end of turn: each effect's event, in the reference's order, those on
## the field by speed (a tie drawn); then every counter goes down; then the
## foe's fainted Pokémon are replaced.
## The action an effect forces on `battler` this turn; null if none.
func _forced(battler: WgBattler) -> WgBattleChoice:
	if battler == null:
		return null
	for effect in each_effects([battler]):
		var forced := effect.forced_choice(self)
		if forced != null:
			return forced
	return null


func _end_turn() -> void:
	for effect in each_effects(fighting()):
		if is_over():
			return
		if effect.holder != null and not effect.holder.is_alive():
			continue
		effect.on_end_turn_event(self)
		_check_over()
	if is_over():
		return
	_BattleField.count_down(self)
	var foe := active(1)
	if foe != null and not foe.is_alive():
		var next := _BattleAi.replacement(self, foe)
		if next != null and _BattleTrainer.asks_switch(self):
			offered = next
		elif next != null:
			_BattleTrainer.send_next(self, foe, next)
	_check_over()


## Makes the switches the action just played asked for; true if the turn
## waits for the player's choice (its Pokémon leaving).
func _switch_as_asked() -> bool:
	while not switch_requests.is_empty() and not is_over():
		var request: Dictionary = switch_requests.pop_front()
		var who: WgBattler = request["who"]
		if request.get("away", false):
			_finish(&"blown_away")
			break
		var bench := sides[who.side].filter(
			func(other: WgBattler) -> bool:
				return other.is_alive() and not other.on_field() and not other.pokemon.is_egg()
		)
		if bench.is_empty():
			continue
		if who.side == 0 and not request.get("dragged", false):
			_leaving = who
			switch_requests.clear()
			return true
		var next: WgBattler = (
			_BattleAi.replacement(self, who)
			if who.side == 1 and not request.get("dragged", false) and not setup.trainers.is_empty()
			else bench[random.randi_range(0, bench.size() - 1)]
		)
		var position := who.position
		_recall(who)
		_send_out(next, position)
		if request.get("dragged", false):
			say("wg.battle.dragged_out", {"pokemon": next.name()}, next)
		_BattleField.enter(self, who, next)
	switch_requests.clear()
	return false


func _first_able(side: int) -> WgBattler:
	for battler: WgBattler in sides[side]:
		if battler.is_alive() and not battler.on_field() and not battler.pokemon.is_egg():
			return battler
	return null


## Ends the battle once a side has no Pokémon able to fight.
func _check_over() -> void:
	if is_over():
		return
	_BattleExperience.give_experience(self)
	if not _able(0):
		_finish(&"lost")
	elif not _able(1):
		_finish(&"won")


func _able(side: int) -> bool:
	return sides[side].any(
		func(battler: WgBattler) -> bool: return battler.is_alive() and not battler.pokemon.is_egg()
	)


func _finish(how: StringName) -> void:
	result = how
	_BattleTrainer.finish(self, how)
	if how != &"lost":
		_BattleItems.gather_honey(self)
	write_back_party()


## Writes back on the party's Pokémon what the battle keeps (HP, status,
## PP, held item): done at the end; a screen showing the party during the
## battle does it first.
func write_back_party() -> void:
	for battler: WgBattler in sides[0]:
		battler.write_back()


## Running away, as the reference's: refused in a trainer's battle, when
## not allowed; let through by an effect (Run Away), with no draw; held
## by an effect (Wrap); always with a Ghost; else by speed (stages not
## counted).
func _flee(own: WgBattler) -> void:
	if setup.kind == &"trainer":
		say("wg.battle.no_running")
		return
	if not setup.can_flee:
		say("wg.battle.cannot_escape")
		return
	for effect in each_effects([own]):
		if effect.on_flee_passthrough(self, own):
			_finish(&"fled")
			return
	if _held(own, true):
		return
	var foe := active(1)
	var fled := own.has_type(&"ghost")
	if not fled:
		var speed := own.basis(&"speed")
		var foe_speed := maxi(foe.basis(&"speed") if foe != null else 0, 4)
		@warning_ignore("integer_division")
		fled = (
			speed > foe_speed
			or (
				random.randi_range(0, 255)
				< speed * config.flee_speed / (foe_speed / 4) + config.flee_try * flee_tries
			)
		)
		flee_tries += 1
	if fled:
		say("wg.battle.got_away")
		_finish(&"fled")
	else:
		say("wg.battle.no_escape")
		_turn_lost = true


## True if an effect of a battler on the field keeps `battler` from
## running away (`running`) or switching out (Wrap, Mean Look, a foe's
## Arena Trap), its words said; the player then chooses again. A Ghost is never held, as the main
## games'.
func _held(battler: WgBattler, running: bool) -> bool:
	if battler.has_type(&"ghost"):
		return false
	for effect in each_effects(fighting()):
		if effect.escape_refusal(self, battler, running):
			return true
	return false


func _take_events() -> Array[WgBattleEvent]:
	var taken := events
	events = []
	return taken
