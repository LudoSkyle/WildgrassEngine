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
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _BattleChoosing := preload("res://addons/wildgrass/battle/battle_choosing.gd")
const _BattleMega := preload("res://addons/wildgrass/battle/battle_mega.gd")
const _BattleOrder := preload("res://addons/wildgrass/battle/battle_order.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")
const _BattleRotation := preload("res://addons/wildgrass/battle/battle_rotation.gd")
const _BattleGo := preload("res://addons/wildgrass/battle/battle_go.gd")
const _ProtectEffect := preload("res://addons/wildgrass/battle/effects/protect.gd")
const _BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")
const _BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const _BattleDancer := preload("res://addons/wildgrass/battle/battle_dancer.gd")
const _BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")
const _BatonPass := preload("res://addons/wildgrass/battle/effects/baton_pass.gd")
const _Presence := preload("res://addons/wildgrass/battle/abilities/presence.gd")

## The moves that ignore their targets' abilities, as Mold Breaker
## (Moongeist Beam, Sunsteel Strike), as the main games.
const BREAKING_MOVES: Array[StringName] = [&"moongeist_beam", &"sunsteel_strike", &"photon_geyser"]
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
## `blown_away` (roared away, step 5f), `foe_fled` (the wild foe ran away).
var result: StringName = &""
## The money won from the trainer once won (step 7), or the coins picked up.
var prize := 0
## The coins Pay Day scattered (design 39), paid as the battle ends.
var coins := 0
## The trainer's Pokémon coming next while the player is asked to switch
## (step 7c); null otherwise.
var offered: WgBattler
## The player's tries to run away since its Pokémon last attacked.
var flee_tries := 0
## Each side's battlers, in party order.
var sides: Array[Array] = [[], []]
## The player's Pokémon that gained a level in this battle, in order, then
## those whose count may make them evolve (`battle_growth.gd`): they may
## evolve once it ends (step 3).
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
## The weather felt the effects were last told of (`tell_weather()` of
## `battle_field.gd`).
var weather_told: StringName = &""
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
## The user of the move being played when that move ignores its targets'
## abilities (`BREAKING_MOVES`), as the main games; null otherwise.
var mold_breaking_user: WgBattler

## The choice of each of the player's Pokémon this turn, in the order
## made; after a failed escape or a ball, those not chosen yet do nothing.
var _choices: Dictionary[WgBattler, WgBattleChoice] = {}
var _turn_lost := false
var _struggle: WgMove
## The battler whose action is being played: the one that knocks a
## Pokémon out; null at the end of a turn.
var _acting: WgBattler
## The player's Pokémon leaving in the middle of a turn (U-turn): the turn
## goes on once the player has chosen who comes; not once the turn is over
## (`_mid_turn` false: Emergency Exit).
var _leaving: WgBattler
## The turn's actions left, the next first: a move may change them
## (`battle_order.gd`: After You, Quash, Round, Instruct).
var _rest: Array[Dictionary] = []
var _mid_turn := false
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
			_BattleForms.by_held_item(self, battler)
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
	if not setup.allies.is_empty():
		_BattleTrainer.came_beside(self, own)
	elif not own.is_empty():
		_BattleGo.say_go(self, own)
	_BattleField.start(self)
	_BattleEnd.check_over(self)
	scripted(&"on_begin")
	return _take_events()


## Hides each Pokémon on the field gone out of reach (Fly, Dig, Sky
## Drop…) and shows each one back, as the reference's: a `reach` event,
## `what` `out` or `back`, for each changed since it was last called.
## Fainted or recalled, it is no longer hidden, unsaid: the next one sent
## out is seen.
func show_reach() -> void:
	_BattleField.reach(self)


func is_over() -> bool:
	return not result.is_empty()


## True if `battler` counts as asleep for a move that reads it (Dream
## Eater, Snore, Wake-Up Slap): asleep, or of Comatose. Beside
## `SLEEPING_MOVES`, the one test such moves ask.
static func acts_asleep(battler: WgBattler) -> bool:
	return battler.status == &"sleep" or battler.ability == &"comatose"


## Where the battle is fought (design 41, batch 12), as the reference's
## location: the terrain's name while one is on (`electric_terrain`…), else
## the setup's `place`, else `regular_ground`.
func current_place() -> StringName:
	if terrain != null:
		return terrain.name
	return setup.place if not setup.place.is_empty() else &"regular_ground"


## How many of each side stand on the field: 3 in a triple, 2 in a
## double, else 1.
func places() -> int:
	if setup.triple:
		return 3
	return 2 if setup.double else 1


## Sends out the first of `side` able to fight in each place; those sent.
## Two trainers (step 8): each its first in its place; a rotation's back.
func _send_first(side: int) -> Array[WgBattler]:
	var sent: Array[WgBattler] = []
	for position in places():
		var next := _BattleTrainer.first_able(self, side, position)
		if next != null:
			# Placed before any is sent: each sees the others out (Illusion).
			next.position = position
			sent.append(next)
	for next in sent:
		_send_out(next, next.position)
	sent.append_array(_BattleRotation.stand_back(self, side))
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
	for own in _own_on_field():
		if not own.is_alive() and not _BattleRotation.replacements(self, own).is_empty():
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


## The allies of `battler` on the field, alive: its partner in a double,
## the two others in a triple.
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


## True if `battler` may move to a triple's middle this turn
## (`WgBattleChoice.shift()`, `battle_shift.gd`): at an end, nothing
## holding it in.
func can_shift(battler: WgBattler) -> bool:
	return _BattleShift.can_shift(self, battler)


## True if `battler` may bring the one at its back on the `way` side to the
## front this turn (a rotation battle, feature 46: `WgBattleChoice.rotate`).
func can_rotate(battler: WgBattler, way: StringName) -> bool:
	return _BattleRotation.can_rotate(self, battler, way)


## `side`'s three in a rotation battle (feature 46): `[front, left, right]`.
func ring(side: int) -> Array[WgBattler]:
	return _BattleRotation.ring(self, side)


## Takes back the last choice the player made this turn (in a double, the
## first Pokémon's, to choose it again); an item chosen goes back to the
## bag. False if there was none.
func take_back() -> bool:
	return _BattleChoosing.take_back(self)


## True once each of the player's Pokémon on the field has chosen this turn
## (or lost it running away), or an effect chooses for it (a two-turn
## move's second turn); with all of them down beside an ally that may win
## alone (`ally_can_win`), at once: the ally fights on.
func has_chosen() -> bool:
	return (
		_turn_lost
		or (
			_next_to_choose() == null
			and _fainted_own() == null
			and (
				setup.ally_can_win
				or _own_on_field().any(func(own: WgBattler) -> bool: return own.is_alive())
			)
		)
	)


## Plays a turn: the foe chooses, every action in order, the end of turn.
func play_turn() -> Array[WgBattleEvent]:
	if is_over() or _leaving != null or offered != null or not has_chosen():
		return _take_events()
	turn += 1
	_mid_turn = true
	for battler in fighting():
		battler.last_battle_turn = turn
		battler.acted = false
		battler.used_item = false
		battler.attack_order = -1
	_meet()
	scripted(&"before_others_choose")
	var actions: Array[Dictionary] = []
	for own in _own_on_field():
		var own_choice: WgBattleChoice = _forced(own) if own.is_alive() else null
		if own_choice == null:
			own_choice = _choices.get(own)
		if own_choice != null:
			actions.append(_BattleOrder.action(self, own, own_choice))
	for side in 2:
		for other: WgBattler in sides[side]:
			if other.on_field() and other.is_alive() and not _BattleTrainer.is_player_s(other):
				var forced := _forced(other)
				actions.append(
					_BattleOrder.action(
						self, other, forced if forced != null else _BattleAi.choice_for(self, other)
					)
				)
	_BattleRotation.add_actions(self, actions)
	_BattleMega.add_actions(self, actions)
	_BattleOrder.mark_pursuits(self, actions)
	actions.sort_custom(_BattleOrder.before)
	var order := 0
	for action in actions:
		action["battler"].planned_move = action["move"]
		if action["choice"].kind == &"move":
			action["battler"].attack_order = order
			order += 1
	_BattleOrder.prepare(self, actions)
	_play_actions(actions)
	return _take_events()


## Plays `actions`, the next first, then the end of turn; stops for the
## player's choice when its Pokémon leaves (U-turn), the actions left kept.
func _play_actions(actions: Array[Dictionary]) -> void:
	_rest = actions
	while not _rest.is_empty() and not is_over():
		_act(_rest.pop_front())
		for effect in each_effects(fighting()):
			effect.on_post_action_event(self)
		if _switch_as_asked():
			return
	scripted(&"after_actions")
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
		or not next.in_ball()
		or next.pokemon.is_egg()
	):
		return []
	if _leaving != null:
		_leaving = null
		_switch(gone, next)
		if not _switch_as_asked() and _mid_turn:
			_play_actions(_rest)
		return _take_events()
	var position := gone.position
	gone.position = -1
	_send_out(next, position)
	_BattleGo.say_go(self, [next])
	_BattleField.enter(self, gone, next)
	_switch_as_asked()
	_BattleRotation.fill_fronts(self)
	if _fainted_own() == null:
		_BattleShift.center(self)
	return _take_events()


# --- Items and catching (step 4) ------------------------------------------

# --- What effects and procedures use -------------------------------------


## A message, its key the player's, a wild one's or a trainer's when it is
## about `about`.
## An `animation` event of `table`'s row `what` (feature 47) on `battler`, null: the screen;
## none out of reach, nor a status's behind a doll, as the reference's.
func animate(battler: WgBattler, table: StringName, what: StringName) -> void:
	var doll := table == &"statuses" and battler != null and battler.effect(&"substitute") != null
	if doll or battler != null and battler.hidden:
		return
	var event := WgBattleEvent.of(&"animation", battler)
	event.what = what
	event.values = {"table": table}
	events.append(event)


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
## words). Not a move's blow (no `hit`), its effects are told if it stands
## (`on_post_hurt`). `from` and `move`: the user and the move that dealt
## it, kept with the HP lost in its `damage_taken`. The HP lost.
func hurt(
	battler: WgBattler,
	amount: int,
	hit := &"",
	said: Array[WgBattleEvent] = [],
	from: WgBattler = null,
	move: WgMove = null
) -> int:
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
	battler.take_damage(turn, lost, from, move)
	if battler.hp == 0:
		_BattleGrowth.fainted(battler, from)
		_faint(battler)
	elif hit.is_empty():
		for effect in each_effects([battler]):
			effect.on_post_hurt(self, battler, lost)
	return lost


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


func _act(action: Dictionary) -> void:
	var battler: WgBattler = action["battler"]
	var choice: WgBattleChoice = action["choice"]
	if not battler.on_field() or not battler.is_alive():
		return
	match choice.kind:
		&"switch":
			_switch(battler, sides[battler.side][choice.party_index])
		&"item":
			_BattleBag.use_item(self, battler, choice)
			battler.used_item = true
			_BattleEnd.check_over(self)
		&"mega":
			_BattleMega.evolve(self, battler)
		&"run":
			_BattleAi.run_away(self, battler)
		&"shift":
			_BattleShift.shift(self, battler)
		&"rotate":
			_BattleRotation.rotate(self, battler, choice.rotate)
		_:
			_attack(action)


## The action's move, used: its "first" (Quick Claw) said, then the move
## on its target, then the battle's script's `after_attack`, then the
## move danced again (Dancer).
func _attack(action: Dictionary) -> void:
	var battler: WgBattler = action["battler"]
	var choice: WgBattleChoice = action["choice"]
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
	_BattleDancer.follow(self, battler, move, choice)
	_BattleEnd.check_over(self)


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
func use_move(
	user: WgBattler,
	move: WgMove,
	slot: int,
	target_side: int,
	target_position: int,
	stoppable := true,
	used_line := ""
) -> void:
	var targets := _targets(user, move, target_side, target_position)
	var procedure := procedures.procedure_for(move)
	var called := not stoppable
	var stopped := _BattleField.prevention(self, user, targets, move) if stoppable else &""
	if stopped == WgBattleEffect.PREVENT:
		procedure.on_failure(self, user, move, targets, &"usable_by_user")
		user.remember(move, turn, false, called, target_side, target_position)
		return
	if stopped != &"":
		return
	if slot >= 0 and slot < user.moves.size() and user.moves[slot].pp <= 0:
		say("wg.battle.no_pp")
		procedure.on_failure(self, user, move, targets, &"usable_by_user")
		user.remember(move, turn, false, called, target_side, target_position)
		return
	if slot >= 0 and slot < user.moves.size():
		user.moves[slot].pp = maxi(user.moves[slot].pp - _Presence.pp_cost(self, user), 0)
	if used_line.is_empty():
		procedure.say_used(self, user, move)
	else:
		say(used_line, {"move": move.name})
	targets = targets.filter(func(target: WgBattler) -> bool: return target.is_alive())
	var alone := _BattleTargets.lacks_ally(self, user, move)
	if targets.is_empty() or alone:
		say("wg.battle.failed" if alone else "wg.battle.nothing")
		procedure.on_failure(self, user, move, targets, &"no_target")
		user.remember(move, turn, false, called, target_side, target_position)
		return
	var acting := _BattleField.snatcher(self, user, move)
	if acting != null:
		targets = [acting]
	acting = user if acting == null else acting
	var played := _BattleField.played(self, procedure, acting, move, targets)
	_spread = targets.size() > 1
	mold_breaking_user = acting if played.id in BREAKING_MOVES else null
	var reached := procedure.proceed(self, acting, played, targets)
	_spread = false
	mold_breaking_user = null
	if reached and String(move.id) in config.protect_lifting:
		_lift_protections()
	user.remember(move, turn, reached, called, target_side, target_position)
	# Gone through: the screen's bars go (step 8, the reference's).
	if reached:
		events.append(WgBattleEvent.of(&"moved", user))


## Each Pokémon the move hit (`blows`) loses its protection for the rest of
## the turn, as the main games (the `battle` config's `protect_lifting`:
## Phantom Force…); Quick Guard and Wide Guard stay.
func _lift_protections() -> void:
	for blow: Dictionary in blows:
		var shield := (blow["target"] as WgBattler).effect(&"protect") as _ProtectEffect
		if shield != null:
			shield.lift(false)


func _targets(user: WgBattler, move: WgMove, side: int, position: int) -> Array[WgBattler]:
	return _BattleTargets.targets(self, user, move, side, position)


func _switch(gone: WgBattler, next: WgBattler) -> void:
	if not next.is_alive() or not next.in_ball():
		return
	var position := gone.position
	if _BattleTrainer.is_player_s(gone):
		_BattleGo.come_back(self, gone)
	else:
		_BattleTrainer.withdrew(self, gone)
	var passing := _BatonPass.taken(gone)
	_recall(gone)
	_send_out(next, position)
	if _BattleTrainer.is_player_s(next):
		_BattleGo.say_go(self, [next])
	else:
		_BattleTrainer.came(self, next)
	_BatonPass.given(self, passing, next)
	_BattleField.enter(self, gone, next)


## `battler` comes on the field at `position`. A foe is seen in the
## Pokédex as it comes: a trainer's each one, an ally's too (step 8).
func _send_out(battler: WgBattler, position: int) -> void:
	battler.position = position
	battler.last_battle_turn = turn
	battler.came_out = turn
	battler.planned_move = null
	_BattleIllusion.take(self, battler)
	if (
		not _BattleTrainer.is_player_s(battler)
		and procedures != null
		and procedures.pokedex != null
	):
		procedures.pokedex.see(battler.shown_like().species, battler.shown_form())
	var event := WgBattleEvent.of(&"send_out", battler)
	event.values = {"position": position, "hp": battler.hp}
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
## starts again; no longer hidden (`show_reach()`), unsaid.
func _recall(battler: WgBattler) -> void:
	battler.position = -1
	battler.reset_stages()
	battler.add_type(&"")
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	battler.hidden = false
	if battler.status_effect != null and battler.status_effect.has_method(&"reset"):
		battler.status_effect.call(&"reset")
	events.append(WgBattleEvent.of(&"recall", battler))
	_BattleTransform.revert(self, battler)
	_BattleForms.left_field(battler)


func _faint(battler: WgBattler) -> void:
	# The others' abilities first, its allies' then its foes', its effects
	# still on it (Receiver, Soul-Heart).
	for other in allies_of(battler) + foes_of(battler):
		var told := _BattleField.ability_of(self, other)
		if told != null:
			told.on_battler_fainted(self, battler)
	for side in 2:
		for other: WgBattler in sides[side]:
			for effect: WgBattleEffect in other.effects.duplicate():
				if not effect.is_dead():
					effect.on_battler_fainted(self, battler)
	battler.status = &""
	battler.status_count = 0
	battler.status_effect = null
	battler.add_type(&"")
	for effect in battler.effects:
		effect.kill()
	battler.effects.clear()
	battler.hidden = false
	events.append(WgBattleEvent.of(&"faint", battler))
	say("wg.battle.fainted", {"pokemon": battler.name()}, battler)
	var own := _BattleField.ability_of(self, battler)
	if own != null:
		own.on_battler_fainted(self, battler)
	_BattleField.tell_weather(self)
	_BattleTransform.revert(self, battler)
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
## the field by speed (a tie drawn); the battle is judged once they all
## acted, as the reference's: the player's last Pokémon and the foe's both
## fainted, it is lost, whichever fainted first. Then the foes they knocked
## out give their experience together, as the reference's; then every
## counter goes down; then the foe's fainted Pokémon are replaced, place by
## place.
func _end_turn() -> void:
	for effect in each_effects(fighting()):
		if effect.holder != null and not effect.holder.is_alive():
			continue
		effect.on_end_turn_event(self)
	_BattleEnd.check_over(self, false)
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
	_BattleRotation.fill_fronts(self)
	# Who is to leave (Emergency Exit), but not if fainted since.
	var standing := func(asked: Dictionary) -> bool: return (asked["who"] as WgBattler).is_alive()
	switch_requests.assign(switch_requests.filter(standing))
	_switch_as_asked()
	_mid_turn = false
	_BattleShift.end_turn(self, _fainted_own() != null or _leaving != null)
	_BattleEnd.check_over(self)


## Makes the switches the action just played asked for; true if the turn
## waits for the player's choice (its Pokémon leaving), the requests left
## kept for after it (two Eject Buttons on one move).
func _switch_as_asked() -> bool:
	while not switch_requests.is_empty() and not is_over():
		var request: Dictionary = switch_requests.pop_front()
		var who: WgBattler = request["who"]
		if request.get("away", false):
			_BattleEnd.finish(self, &"blown_away")
			break
		var bench := _BattleTrainer.bench(self, who)
		if bench.is_empty():
			continue
		if _BattleTrainer.is_player_s(who) and not request.get("dragged", false):
			_leaving = who
			return true
		var next: WgBattler = (
			_BattleAi.replacement(self, who)
			if (not request.get("dragged", false) and _BattleTrainer.trainer_of(self, who) != null)
			else bench[random.randi_range(0, bench.size() - 1)]
		)
		var position := who.position
		var passing := _BatonPass.taken(who)
		_recall(who)
		_send_out(next, position)
		if request.get("dragged", false):
			say("wg.battle.dragged_out", {"pokemon": next.name()}, next)
		_BatonPass.given(self, passing, next)
		_BattleField.enter(self, who, next)
	switch_requests.clear()
	return false


func _first_able(side: int) -> WgBattler:
	for battler: WgBattler in sides[side]:
		if battler.is_alive() and battler.in_ball() and not battler.pokemon.is_egg():
			return battler
	return null


## True while each side has a Pokémon able to fight (`battle_end.gd`).
func goes_on() -> bool:
	return _BattleEnd.able(self, 0) and _BattleEnd.able(self, 1)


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
