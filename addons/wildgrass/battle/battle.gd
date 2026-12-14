# gdlint: disable=max-public-methods
# The face games drive a battle through (its wiki page): it stays one class.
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
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const _BattleExperience := preload("res://addons/wildgrass/battle/battle_experience.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const _BattleMega := preload("res://addons/wildgrass/battle/battle_mega.gd")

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
## The order of actions: switches, items, Mega Evolutions (step 11), then
## moves.
const BRACKETS: Dictionary[StringName, int] = {&"switch": 0, &"item": 1, &"mega": 2, &"move": 3}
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
## Each place's effects, by side then position (Future Sight's attack;
## `place_effects_at()`): whoever stands there feels them; they stay when
## its Pokémon is switched.
var place_effects: Array[Array] = [[[], [], []], [[], [], []]]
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
## The trainers who Mega Evolved in this battle (step 11): `player`,
## `ally`, `foe0`…
var mega_used: Array[StringName] = []
## The blows of the move being played, for the battle's script (step 11):
## `{target, critical, effectiveness}` each.
var blows: Array[Dictionary] = []

## The choice of each of the player's Pokémon this turn, in the order
## made; after a failed escape or a ball, those not chosen yet do nothing.
var _choices: Dictionary[WgBattler, WgBattleChoice] = {}
var _turn_lost := false
var _struggle: WgMove
## The battler whose action is being played: the one that knocks a
## Pokémon out; null at the end of a turn.
var _acting: WgBattler
## The player's Pokémon leaving in the middle of a turn (U-turn), and the
## actions left: the turn goes on once the player has chosen who comes.
var _leaving: WgBattler
var _rest: Array[Dictionary] = []
## The move being played reaches more than one Pokémon (step 8).
var _spread := false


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
			var owners: Array = setup.trainer_indexes[side]
			battler.trainer_index = int(owners[index]) if index < owners.size() else 0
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


## The battle starts: the foe appears, the player's first Pokémon is sent
## out; in a double (step 8), the first two of each side able to fight.
func start() -> Array[WgBattleEvent]:
	scripted(&"prepare")
	if _first_able(1) != null:
		_BattleTrainer.challenge(self)
		_BattleTrainer.came_all(self, _send_first(1))
	var own := _send_first(0)
	if setup.ally != null:
		_BattleTrainer.came_beside(self, own)
	elif not own.is_empty():
		_say_go(own)
	_BattleField.start(self)
	_check_over()
	scripted(&"on_begin")
	return _take_events()


func is_over() -> bool:
	return not result.is_empty()


## How many of each side stand on the field: 2 in a double, else 1.
func places() -> int:
	return 2 if setup.double else 1


## Sends out the first of `side` able to fight in each place; those sent.
## Two trainers (step 8): each its first in its place.
func _send_first(side: int) -> Array[WgBattler]:
	var sent: Array[WgBattler] = []
	for position in places():
		var next := _BattleTrainer.first_able(self, side, position)
		if next != null:
			_send_out(next, position)
			sent.append(next)
	return sent


## What the logic waits for: `{kind: none}` once over; `{kind: offer,
## battler}` while the player is asked to switch before the trainer sends
## `battler` (`replace()` answers); `{kind: replace, position}` when the
## player's Pokémon there fainted and another can come, or leaves in the
## middle of a turn (U-turn); else `{kind: choice, battler}`, the player's
## next Pokémon to choose (in a double, the first, then the second).
func needs() -> Dictionary:
	if is_over():
		return {"kind": &"none"}
	if offered != null:
		return {"kind": &"offer", "battler": offered}
	var gone := _leaving if _leaving != null else _fainted_own()
	if gone != null:
		return {"kind": &"replace", "position": gone.position}
	var next := _next_to_choose()
	if next == null:
		var own := _own_on_field()
		next = own.back() if not own.is_empty() else null
	return {"kind": &"choice", "battler": next}


## The player's Pokémon on the field, alive or not, by their place; not
## the ally's (step 8).
func _own_on_field() -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for position in places():
		var own := active(0, position)
		if own != null and own.trainer_index == 0:
			found.append(own)
	return found


## The first of the player's Pokémon fainted on the field that another can
## replace; null if none (in a double, a place stays empty with none left).
func _fainted_own() -> WgBattler:
	if _BattleTrainer.first_able(self, 0, 0) == null:
		return null
	for own in _own_on_field():
		if not own.is_alive():
			return own
	return null


## The player's next Pokémon to choose this turn; null once all have.
func _next_to_choose() -> WgBattler:
	if _turn_lost:
		return null
	for own in _own_on_field():
		if own != null and own.is_alive() and not _choices.has(own) and _forced(own) == null:
			return own
	return null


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


## The allies of `battler` on the field, alive: its partner in a double.
func allies_of(battler: WgBattler) -> Array[WgBattler]:
	return _BattleTargets.allies_of(self, battler)


## Whom the player is asked to aim `move` of `user` at (step 8): the foes,
## the ally, the user itself, as the move's `target` allows; empty when it
## asks nothing (a single battle, a move on every foe or on its own side).
## `WgBattleChoice.use(index, side, position)` gives the one chosen.
func choosable_targets(user: WgBattler, move: WgMove) -> Array[WgBattler]:
	return _BattleTargets.choosable(self, user, move)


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


## The choice of the player's next Pokémon to choose (`needs()`'s
## `battler`), as `battle_choosing.gd` says: running away and a ball act
## at once; a refused choice is said and asked again.
func choose(choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var own := _next_to_choose()
	if is_over() or _leaving != null or own == null:
		return []
	_BattleChoosing.choose(self, own, choice)
	return _take_events()


## True if `battler`, the player's next to choose, may Mega Evolve with
## its move this turn (step 11): `WgBattleChoice.mega` asks it.
func can_mega_evolve(battler: WgBattler) -> bool:
	return _BattleMega.can_evolve(self, battler)


## Takes back the last choice the player made this turn (in a double, the
## first Pokémon's, to choose it again); an item chosen goes back to the
## bag. False if there was none.
func take_back() -> bool:
	return _BattleChoosing.take_back(self)


## True once each of the player's Pokémon on the field has chosen this turn
## (or lost it running away), or an effect chooses for it (a two-turn
## move's second turn).
func has_chosen() -> bool:
	return (
		_turn_lost
		or (
			_next_to_choose() == null
			and _fainted_own() == null
			and _own_on_field().any(func(own: WgBattler) -> bool: return own.is_alive())
		)
	)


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
	for own in _own_on_field():
		var own_choice: WgBattleChoice = _forced(own) if own.is_alive() else null
		if own_choice == null:
			own_choice = _choices.get(own)
		if own_choice != null:
			actions.append(_action(own, own_choice))
	for side in 2:
		for other: WgBattler in sides[side]:
			if other.on_field() and other.is_alive() and not _BattleTrainer.is_player_s(other):
				var forced := _forced(other)
				actions.append(
					_action(other, forced if forced != null else _BattleAi.choose(self, other))
				)
	_BattleMega.add_actions(self, actions)
	actions.sort_custom(_before)
	var order := 0
	for action in actions:
		action["battler"].planned_move = action["move"]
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
	_choices.clear()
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
	var gone := _leaving if _leaving != null else _fainted_own()
	if (
		gone == null
		or next == null
		or next.trainer_index != 0
		or not next.is_alive()
		or next.on_field()
		or next.pokemon.is_egg()
	):
		return []
	if _leaving != null:
		_leaving = null
		_switch(gone, next)
		var rest := _rest
		_rest = []
		_play_actions(rest)
		return _take_events()
	var position := gone.position
	gone.position = -1
	_send_out(next, position)
	_say_go([next])
	_BattleField.enter(self, gone, next)
	return _take_events()


# --- Items and catching (step 4) ------------------------------------------

# --- What effects and procedures use -------------------------------------


## A message, its key the player's, a wild one's or a trainer's when it is
## about `about`.
func say(base_key: String, values := {}, about: WgBattler = null) -> void:
	events.append(
		WgBattleEvent.message(about.key(base_key) if about != null else base_key, values, about)
	)


## The effects of `side`'s place `position` (`place_effects`), to read or
## add to.
func place_effects_at(side: int, position: int) -> Array:
	return place_effects[side][position]


## True if `battler` is on the ground (`battle_field.gd`): Gravity, an
## Iron Ball, Smack Down, Ingrain; not a Flying type, Levitate…
func is_grounded(battler: WgBattler) -> bool:
	return _BattleField.is_grounded(self, battler)


## Every effect on `battlers`, in the reference's order (`battle_field.gd`).
func each_effects(battlers: Array[WgBattler]) -> Array[WgBattleEffect]:
	return _BattleField.each_effects(self, battlers)


## The battle's script's `moment` (step 11), given the battle then
## `values`; none once the battle is over.
func scripted(moment: StringName, values := []) -> void:
	if setup.battle_script != null and not is_over():
		setup.battle_script.callv(moment, [self] + values)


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
## (`type_factors()` of the formulas). A move reaching several deals the
## `battle` config's `spread_factor` of it (a double, step 8).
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
	if _spread:
		mod1 *= config.spread_factor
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


## Switches first, then items, Mega Evolutions, then moves by priority, then the ones an
## effect lets go first (Quick Claw), then speed; a tie drawn.
static func _before(a: Dictionary, b: Dictionary) -> bool:
	var bracket_a: int = BRACKETS.get(a["choice"].kind, 3)
	var bracket_b: int = BRACKETS.get(b["choice"].kind, 3)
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
		_BattleBag.use_item(self, battler, choice)
		_check_over()
		return
	if choice.kind == &"mega":
		_BattleMega.evolve(self, battler)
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
	blows.clear()
	use_move(battler, move, choice.move, choice.target_side, choice.target_position)
	_acting = null
	battler.acted = true
	scripted(&"after_attack", [battler, move])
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
	_spread = targets.size() > 1
	var reached := procedure.proceed(self, user, played, targets)
	_spread = false
	user.remember(move, turn, reached)
	# Gone through: the screen's bars go (step 8, the reference's).
	if reached:
		events.append(WgBattleEvent.of(&"moved", user))


func _targets(user: WgBattler, move: WgMove, side: int, position: int) -> Array[WgBattler]:
	return _BattleTargets.targets(self, user, move, side, position)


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
	if _BattleTrainer.is_player_s(gone):
		say("wg.battle.come_back" + word, {"pokemon": gone.name()}, gone)
	else:
		_BattleTrainer.withdrew(self, gone)
	_recall(gone)
	_send_out(next, position)
	if _BattleTrainer.is_player_s(next):
		_say_go([next])
	else:
		_BattleTrainer.came(self, next)
	_BattleField.enter(self, gone, next)


## "Go! {pokemon}!" or another word by the foe's HP; that share is kept for
## its recall (the reference draws them by HP modulo 5 and 2: two never
## show). Two sent together (a double's start): "Go! {pokemon} and
## {other}!".
func _say_go(sent: Array[WgBattler]) -> void:
	var share := _foe_share()
	for battler in sent:
		battler.foe_share_seen = share
	if sent.size() > 1:
		say("wg.battle.go.two", {"pokemon": sent[0].name(), "other": sent[1].name()})
		return
	for words: Array in GO_WORDS:
		if share >= words[0]:
			say("wg.battle.go" + words[1], {"pokemon": sent[0].name()}, sent[0])
			return


## The foe's HP share now: its first standing on the field, else its
## first; 1 with none.
func _foe_share() -> float:
	var foe := active(1)
	for position in places():
		var standing := active(1, position)
		if standing != null and standing.is_alive():
			foe = standing
			break
	return float(foe.hp) / foe.max_hp if foe != null and foe.max_hp > 0 else 1.0


## `battler` comes on the field at `position`. A foe is seen in the
## Pokédex as it comes: a trainer's each one, an ally's too (step 8).
func _send_out(battler: WgBattler, position: int) -> void:
	battler.position = position
	battler.last_battle_turn = turn
	battler.came_out = turn
	battler.planned_move = null
	if (
		not _BattleTrainer.is_player_s(battler)
		and procedures != null
		and procedures.pokedex != null
	):
		procedures.pokedex.see(battler.pokemon.species, battler.pokemon.form)
	var event := WgBattleEvent.of(&"send_out", battler)
	event.values = {"position": position}
	events.append(event)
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
	if _BattleTrainer.is_player_s(battler):
		# Friendship lost, as the reference's: more to a foe far stronger.
		var by := _acting if _acting != null and _acting.side != battler.side else null
		var lost := 1
		if by != null and by.level - battler.level >= 30:
			lost = 5 if battler.pokemon.friendship < 200 else 10
		battler.pokemon.friendship -= lost


## The action an effect forces on `battler` this turn; null if none.
func _forced(battler: WgBattler) -> WgBattleChoice:
	if battler == null:
		return null
	for effect in each_effects([battler]):
		var forced := effect.forced_choice(self)
		if forced != null:
			return forced
	return null


## The end of turn: each effect's event, in the reference's order, those on
## the field by speed (a tie drawn); then the foes they knocked out give
## their experience together, as the reference's; then every counter goes
## down; then the foe's fainted Pokémon are replaced, place by place.
func _end_turn() -> void:
	for effect in each_effects(fighting()):
		if is_over():
			return
		if effect.holder != null and not effect.holder.is_alive():
			continue
		effect.on_end_turn_event(self)
		_check_over(false)
	if is_over():
		return
	_BattleExperience.give_experience(self)
	_BattleField.count_down(self)
	scripted(&"on_turn_end")
	for side: int in [1, 0]:
		for position in places():
			var gone := active(side, position)
			if gone == null or gone.is_alive() or _BattleTrainer.is_player_s(gone):
				continue
			var next := _BattleAi.replacement(self, gone)
			# Never asked in a double, so never for an ally's.
			if next != null and _BattleTrainer.asks_switch(self):
				offered = next
			elif next != null:
				_BattleTrainer.send_next(self, gone, next)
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
		var bench := _BattleTrainer.bench(self, who)
		if bench.is_empty():
			continue
		if _BattleTrainer.is_player_s(who) and not request.get("dragged", false):
			_leaving = who
			switch_requests.clear()
			return true
		var next: WgBattler = (
			_BattleAi.replacement(self, who)
			if (not request.get("dragged", false) and _BattleTrainer.trainer_of(self, who) != null)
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


## Ends the battle once a side has no Pokémon able to fight; the foes
## knocked out give their experience first if `give` or none is left (with
## none of the player's left, none would gain).
func _check_over(give := true) -> void:
	if is_over():
		return
	if give or not _able(1):
		_BattleExperience.give_experience(self)
	if not _able(0):
		_finish(&"lost")
	elif not _able(1):
		_finish(&"won")


## Whether `side` has a Pokémon able to fight: the player's own only, not
## the ally's (step 8).
func _able(side: int) -> bool:
	return sides[side].any(
		func(battler: WgBattler) -> bool:
			return (
				battler.is_alive()
				and not battler.pokemon.is_egg()
				and (side == 1 or battler.trainer_index == 0)
			)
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


func _take_events() -> Array[WgBattleEvent]:
	var taken := events
	events = []
	return taken
