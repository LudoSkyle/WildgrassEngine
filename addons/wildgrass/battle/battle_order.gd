## The order of a turn's actions (feature 33), as the reference's: each
## action's move, priority, speed and tie, then who goes first; the turn's
## actions left changed by a move (design 41, batch 15): played next, last,
## one added, or one's move replaced (batch 19: Encore); at the start of
## the turn, the moves made ready (batch 16: Focus Punch). Each takes the
## battle.
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")

## The move that goes first against a Pokémon switching out.
const PURSUIT := &"pursuit"
## The ability moving after the others in its priority, as the reference's.
const STALL := &"stall"
## The items moving their holder after the others in its priority.
const LAGGING: Array[StringName] = [&"lagging_tail", &"full_incense"]


## `battler` doing `choice` this turn: its move (none but a move's), its
## priority (a wild foe's running, `_BattleAi.FLEEING_PRIORITY`; a Shift,
## before any move), its speed, its tie's draw, the effects letting it go
## first (Quick Claw); with Trick Room on (design 41, batch 25), a move's
## is `reversed`; a Stall holder's is `last`, a Lagging Tail or Full
## Incense holder's `lagging` (`lags_behind()`).
static func action(battle: WgBattle, battler: WgBattler, choice: WgBattleChoice) -> Dictionary:
	var move := move_of(battle, battler, choice)
	var priority := 0
	if choice.kind == &"run":
		priority = _BattleAi.FLEEING_PRIORITY
	elif choice.kind == &"shift":
		priority = _BattleShift.PRIORITY
	return {
		"battler": battler,
		"choice": choice,
		"move": move,
		"priority": _BattleField.priority_of(battle, battler, move) if move != null else priority,
		"speed": _BattleFormulas.stat_of(battle, battler, &"speed"),
		"tie": battle.random.randf(),
		"first": _BattleField.first_in_priority(battle, battler, move) if move != null else [],
		"reversed": move != null and _BattleField.on_field(battle, &"trick_room") != null,
		"last": move != null and battler.ability == STALL,
		"lagging": move != null and battler.active_item(battle) in LAGGING,
		"lagging_held": move != null and battler.held_item in LAGGING,
	}


## Which of two actions of a priority goes last (`before()`, after Quick
## Claw), as the reference's: 1 if `a`, -1 if `b`, 0 if neither. A Stall
## holder's after one holding no Lagging Tail or Full Incense (nor Stall);
## else a holder of one, working, after one holding none.
static func lags_behind(a: Dictionary, b: Dictionary) -> int:
	if a.get("last", false) and not b.get("last", false) and not b.get("lagging_held", false):
		return 1
	if b.get("last", false) and not a.get("last", false) and not a.get("lagging_held", false):
		return -1
	if a.get("lagging", false) and not b.get("lagging_held", false):
		return 1
	if b.get("lagging", false) and not a.get("lagging_held", false):
		return -1
	return 0


## Pursuit aimed at a Pokémon about to switch out goes first, before the
## switches (`pursuing`), as the reference's; never at one only rotating
## out. One rotating in to use it (feature 46): its rotation first.
static func mark_pursuits(battle: WgBattle, actions: Array[Dictionary]) -> void:
	for action in actions:
		var move: WgMove = action["move"]
		if move == null or move.id != PURSUIT:
			continue
		var choice: WgBattleChoice = action["choice"]
		var aimed := battle.active(choice.target_side, choice.target_position)
		action["pursuing"] = actions.any(
			func(other: Dictionary) -> bool:
				return other["choice"].kind == &"switch" and other["battler"] == aimed
		)
		if action["pursuing"] and not choice.rotate.is_empty():
			for other in actions:
				var own: bool = other["battler"].side == action["battler"].side
				if own and other["choice"].kind == &"rotate":
					other["pursuing"] = true


## A Pursuit going first, then switches and rotations, items, Mega
## Evolutions (`WgBattle.BRACKETS`), then moves (a wild foe's running too)
## by priority, then the ones an effect lets go first (Quick Claw), then a
## Stall holder's move after the others (design 41, batch 38), then speed
## (two moves under Trick Room: the slower first); a tie drawn.
static func before(a: Dictionary, b: Dictionary) -> bool:
	var pursuing_a: bool = a.get("pursuing", false)
	if pursuing_a != b.get("pursuing", false):
		return pursuing_a
	var bracket_a: int = WgBattle.BRACKETS.get(_bracket_kind(a), 3)
	var bracket_b: int = WgBattle.BRACKETS.get(_bracket_kind(b), 3)
	if bracket_a != bracket_b:
		return bracket_a < bracket_b
	if a["priority"] != b["priority"]:
		return a["priority"] > b["priority"]
	var first_a: Array = a["first"]
	var first_b: Array = b["first"]
	if first_a.is_empty() != first_b.is_empty():
		return not first_a.is_empty()
	var behind := lags_behind(a, b)
	if behind != 0:
		return behind < 0
	if a["speed"] != b["speed"]:
		# Trick Room: between two moves, the slower first.
		if a.get("reversed", false) and b.get("reversed", false):
			return a["speed"] < b["speed"]
		return a["speed"] > b["speed"]
	return a["tie"] < b["tie"]


## The kind `action` is ordered as: a rotation (feature 46) as a switch.
static func _bracket_kind(action: Dictionary) -> StringName:
	var kind: StringName = action["choice"].kind
	return &"switch" if kind == &"rotate" else kind


## The move `choice` uses: one an effect forces, Struggle for a slot out of
## its moves; none for another choice, or a move the battle does not know.
static func move_of(battle: WgBattle, battler: WgBattler, choice: WgBattleChoice) -> WgMove:
	if choice.kind != &"move":
		return null
	if choice.forced != null:
		return choice.forced
	if choice.move < 0 or choice.move >= battler.moves.size():
		return battle.struggle()
	var moves := battle.moves
	return moves.find(battler.moves[choice.move].move) if moves != null else null


## The index of `battler`'s move in the turn's actions left; -1 if none.
static func queued(battle: WgBattle, battler: WgBattler) -> int:
	var left: Array[Dictionary] = battle._rest
	for index in left.size():
		if left[index]["battler"] == battler and left[index]["choice"].kind == &"move":
			return index
	return -1


## True if `battler` is to switch out later this turn.
static func switching(battle: WgBattle, battler: WgBattler) -> bool:
	var left: Array[Dictionary] = battle._rest
	return left.any(
		func(action: Dictionary) -> bool:
			return action["battler"] == battler and action["choice"].kind == &"switch"
	)


## `battler`'s move played next (After You); false if it has none left.
static func play_next(battle: WgBattle, battler: WgBattler) -> bool:
	var index := queued(battle, battler)
	if index < 0:
		return false
	var left: Array[Dictionary] = battle._rest
	left.push_front(left.pop_at(index))
	return true


## The move `battler` is to use later this turn; null if none.
static func queued_move(battle: WgBattle, battler: WgBattler) -> WgMove:
	var index := queued(battle, battler)
	return battle._rest[index]["move"] if index >= 0 else null


## The moves of `battlers` played next, in their order (Round).
static func play_next_each(battle: WgBattle, battlers: Array[WgBattler]) -> void:
	for index in range(battlers.size() - 1, -1, -1):
		play_next(battle, battlers[index])


## At the start of the turn, before any action, each Pokémon using a move
## gets it ready (`prepare()` of its procedure: Focus Punch, Beak Blast,
## Shell Trap), in the turn's order, as the main games.
static func prepare(battle: WgBattle, actions: Array[Dictionary]) -> void:
	for action in actions:
		var move: WgMove = action["move"]
		if action["choice"].kind == &"move" and move != null:
			battle.procedures.procedure_for(move).prepare(battle, action["battler"], move)


## `battler`'s move played last (Quash); false if it has none left.
static func play_last(battle: WgBattle, battler: WgBattler) -> bool:
	var index := queued(battle, battler)
	if index < 0:
		return false
	var left: Array[Dictionary] = battle._rest
	left.push_back(left.pop_at(index))
	return true


## `battler` uses its move in slot `slot` on the place aimed at, played
## next (Instruct): as chosen, its PP spent, nothing drawn for its order.
static func add_next(
	battle: WgBattle, battler: WgBattler, slot: int, side: int, position: int
) -> void:
	var choice := WgBattleChoice.use(slot, side, position)
	var left: Array[Dictionary] = battle._rest
	(
		left
		. push_front(
			{
				"battler": battler,
				"choice": choice,
				"move": move_of(battle, battler, choice),
				"priority": 0,
				"speed": 0,
				"tie": 0.0,
				"first": [],
			}
		)
	)


## `battler`'s move left this turn becomes its move in slot `slot` on the
## place aimed at (Encore), in its place in the order; false if it has
## none left.
static func replace_move(
	battle: WgBattle, battler: WgBattler, slot: int, side: int, position: int
) -> bool:
	var index := queued(battle, battler)
	if index < 0:
		return false
	var action: Dictionary = battle._rest[index]
	action["choice"] = WgBattleChoice.use(slot, side, position)
	action["move"] = move_of(battle, battler, action["choice"])
	return true
