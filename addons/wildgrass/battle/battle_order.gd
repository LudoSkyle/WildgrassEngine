## The order of a turn's actions (feature 33), as the reference's: each
## action's move, priority, speed and tie, then who goes first. Each takes
## the battle.
extends RefCounted

const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _BattleAi := preload("res://addons/wildgrass/battle/battle_ai.gd")
const _BattleShift := preload("res://addons/wildgrass/battle/battle_shift.gd")


## `battler` doing `choice` this turn: its move (none but a move's), its
## priority (a wild foe's running, `_BattleAi.FLEEING_PRIORITY`; a Shift,
## before any move), its speed, its tie's draw, the effects letting it go
## first (Quick Claw).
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
	}


## Switches first, then items, Mega Evolutions (`WgBattle.BRACKETS`), then
## moves (a wild foe's running too) by priority, then the ones an effect
## lets go first (Quick Claw), then speed; a tie drawn.
static func before(a: Dictionary, b: Dictionary) -> bool:
	var bracket_a: int = WgBattle.BRACKETS.get(a["choice"].kind, 3)
	var bracket_b: int = WgBattle.BRACKETS.get(b["choice"].kind, 3)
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
