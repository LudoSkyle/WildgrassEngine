## What tests and sets the story's values in a Studio event (feature 10
## quater): a page's condition, a conditional branch (111) and the operand
## of a variables command (122), Studio's items, moves and abilities read
## by number. The commands of the events reader own it; it holds the reader
## weakly.
extends RefCounted

const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")

## Control Variables' actor values (122, operand 4), by number, as the
## reference reads `$actors[n]`; -1: 0 out of battle (SP, max SP, accuracy,
## evasion).
const ACTOR_VALUES: Array[int] = [
	WgEventSetVariables.Stat.LEVEL,
	WgEventSetVariables.Stat.EXPERIENCE,
	WgEventSetVariables.Stat.HP,
	-1,
	WgEventSetVariables.Stat.MAX_HP,
	-1,
	WgEventSetVariables.Stat.FRIENDSHIP,
	-1,
	WgEventSetVariables.Stat.SPEED,
	WgEventSetVariables.Stat.SPECIAL_ATTACK,
	WgEventSetVariables.Stat.ATTACK,
	WgEventSetVariables.Stat.DEFENSE,
	WgEventSetVariables.Stat.SPECIAL_DEFENSE,
	-1,
]
## Control Variables' enemy values (operand 5), by number: the same of the
## party, as the reference.
const ENEMY_VALUES: Array[int] = [
	WgEventSetVariables.Stat.HP,
	-1,
	WgEventSetVariables.Stat.MAX_HP,
	-1,
	WgEventSetVariables.Stat.FRIENDSHIP,
	-1,
	WgEventSetVariables.Stat.SPEED,
	WgEventSetVariables.Stat.SPECIAL_ATTACK,
	WgEventSetVariables.Stat.ATTACK,
	WgEventSetVariables.Stat.DEFENSE,
	WgEventSetVariables.Stat.SPECIAL_DEFENSE,
	-1,
]
## The reference's states by number (its states config); confusion,
## flinch and KO a battle's, never held by the party out of one.
const STATUSES: Dictionary[int, StringName] = {
	0: &"",
	1: &"poison",
	2: &"paralysis",
	3: &"burn",
	4: &"sleep",
	5: &"freeze",
	6: &"confusion",
	7: &"flinch",
	8: &"toxic",
	9: &"fainted",
}
## Conditional Branch's tests the engine has not, by number.
const UNREAD_CONDITIONS: Dictionary[int, String] = {9: "weapon condition", 10: "armor condition"}

var _events: WeakRef
## Studio's numbers of a kind (`items`, `moves`, `abilities`) -> dbSymbol.
var _symbols: Dictionary[String, Dictionary] = {}


## A page's condition as a story condition.
static func condition_of(condition: Dictionary) -> String:
	var terms: Array[String] = []
	for key: String in ["switch1", "switch2"]:
		if condition.get(key + "_valid", false):
			terms.append("switch_%d" % int(condition.get(key + "_id", 0)))
	if condition.get("variable_valid", false):
		terms.append(
			(
				"variable_%d >= %d"
				% [int(condition.get("variable_id", 0)), int(condition.get("variable_value", 0))]
			)
		)
	if condition.get("self_switch_valid", false):
		terms.append("local:%s" % str(condition.get("self_switch_ch", "A")))
	return ", ".join(terms)


func _init(events: _StudioEvents) -> void:
	_events = weakref(events)


## Conditional Branch (111) as `WgEventIf`; one the engine does not test
## yet is unsupported, counted by what it tests.
func conditional_branch(p: Array) -> WgEventIf:
	var events := _reader()
	var made := WgEventIf.new()
	match int(p[0]):
		0:
			made.kind = WgEventIf.Kind.SWITCH
			made.number = int(p[1])
			made.on = int(p[2]) == 0
		1:
			made.kind = WgEventIf.Kind.VARIABLE
			made.number = int(p[1])
			made.against_variable = int(p[2]) != 0
			made.value = int(p[3])
			made.comparison = clampi(int(p[4]), 0, 5) as WgEventIf.Comparison
		2:
			made.kind = WgEventIf.Kind.LOCAL_SWITCH
			made.letter = str(p[1])
			made.on = int(p[2]) == 0
		3:
			made.kind = WgEventIf.Kind.TIMER
			made.value = int(p[1])
			made.on = int(p[2]) == 0
		6:
			made.kind = WgEventIf.Kind.FACING
			made.number = int(p[1])
			made.direction = _StudioEvents.DIRECTIONS.get(int(p[2]), Vector2i.DOWN)
		7:
			made.kind = WgEventIf.Kind.MONEY
			made.value = int(p[1])
			made.on = int(p[2]) == 0
		8:
			made.kind = WgEventIf.Kind.ITEM
			made.item = item_of(int(p[1]))
		11:
			made.kind = WgEventIf.Kind.KEY
			made.action = _StudioEvents.BUTTONS.get(int(p[1]), &"ui_accept")
		4, 5:
			_pokemon_condition(made, p)
		12:
			var source := events.translated(str(p[1]), true)
			if source.is_empty():
				made.kind = WgEventIf.Kind.UNSUPPORTED
				made.about = "a script to write: %s" % events.to_write(str(p[1]))
				var what := "condition: script %s" % events.script_method(str(p[1]))
				events.raw_counts[what] = events.raw_counts.get(what, 0) + 1
			else:
				made.kind = WgEventIf.Kind.SCRIPT
				made.source = source
		_:
			_unread(made, UNREAD_CONDITIONS.get(int(p[0]), "condition of type %d" % int(p[0])))
	return made


## Control Variables (122) as `WgEventSetVariables`; an operand the engine
## does not read yet is unsupported, counted.
func control_variables(p: Array) -> WgEventSetVariables:
	var events := _reader()
	var made := WgEventSetVariables.new()
	made.first = int(p[0])
	made.last = int(p[1])
	made.operation = clampi(int(p[2]), 0, 5) as WgEventSetVariables.Operation
	var operands := WgEventSetVariables.Operand
	match int(p[3]):
		0:
			made.operand = operands.CONSTANT
			made.value = int(p[4])
		1:
			made.operand = operands.VARIABLE
			made.value = int(p[4])
		2:
			made.operand = operands.RANDOM
			made.value = int(p[4])
			made.value_max = int(p[5])
		3:
			made.operand = operands.ITEM
			made.item = item_of(int(p[4]))
		6:
			made.operand = operands.CHARACTER
			made.value = int(p[4])
			made.character_value = clampi(int(p[5]), 0, 5) as WgEventSetVariables.Of
		4, 5:
			var values := ACTOR_VALUES if int(p[3]) == 4 else ENEMY_VALUES
			var which := int(p[5])
			var read := values[which] if which >= 0 and which < values.size() else -1
			if read < 0:
				made.operand = operands.CONSTANT
				made.value = 0
			else:
				made.operand = operands.POKEMON
				made.value = int(p[4])
				made.pokemon_value = read as WgEventSetVariables.Stat
		7:
			made.operand = operands.GAME
			made.game_value = clampi(int(p[4]), 0, 6) as WgEventSetVariables.Game
		_:
			made.operand = operands.UNSUPPORTED
			made.about = "of type %d" % int(p[3])
			events.raw_counts["operand: " + made.about] = (
				events.raw_counts.get("operand: " + made.about, 0) + 1
			)
	return made


## The item numbered `id` in Studio, by its dbSymbol.
func item_of(id: int) -> StringName:
	return _symbol_of("items", id, "item_%d")


## The dbSymbol of Studio's `kind` (its folder) numbered `id`; `fallback`
## with the number if none. Each folder read once.
func _symbol_of(kind: String, id: int, fallback: String) -> StringName:
	if not _symbols.has(kind):
		var found := {}
		var folder := _reader().data_folder.path_join("Studio").path_join(kind)
		for file in (
			DirAccess.get_files_at(folder)
			if DirAccess.dir_exists_absolute(folder)
			else PackedStringArray()
		):
			var parsed: Variant = (
				JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
				if file.ends_with(".json")
				else null
			)
			var data: Dictionary = parsed if parsed is Dictionary else {}
			if data.has("id"):
				found[int(data["id"])] = StringName(str(data.get("dbSymbol", "")))
		_symbols[kind] = found
	return _symbols[kind].get(id, StringName(fallback % id))


## Conditional Branch's actor (4) and enemy (5) tests, of the party's
## Pokémon at `p[1]`: the reference's actor reads `$game_actors`, its enemy a
## battle; both fail there, so both read the party, as Control Variables'
## actor and enemy do.
func _pokemon_condition(made: WgEventIf, p: Array) -> void:
	var actor := int(p[0]) == 4
	var test := int(p[2])
	made.kind = WgEventIf.Kind.POKEMON
	made.number = int(p[1])
	var checks := WgEventIf.Check
	match [actor, test]:
		[_, 0]:
			made.check = checks.ALIVE
		[true, 1]:
			made.check = checks.NAMED
			made.what = StringName(str(p[3]))
		[true, 2]:
			made.check = checks.KNOWS
			made.what = _symbol_of("moves", int(p[3]), "move_%d")
		[true, 3]:
			made.check = checks.HOLDS
			made.what = item_of(int(p[3]))
		[true, 4]:
			made.check = checks.ABILITY
			made.what = _symbol_of("abilities", int(p[3]), "ability_%d")
		[true, 5], [false, 1]:
			made.check = checks.STATUS
			made.what = STATUSES.get(int(p[3]), StringName("status_%d" % int(p[3])))
		_:
			_unread(made, "%s condition %d" % ["actor" if actor else "enemy", test])


## `made` a condition the engine does not read, counted by `what`.
func _unread(made: WgEventIf, what: String) -> void:
	var events := _reader()
	made.kind = WgEventIf.Kind.UNSUPPORTED
	made.about = what
	events.raw_counts["condition: " + what] = events.raw_counts.get("condition: " + what, 0) + 1


func _reader() -> _StudioEvents:
	return _events.get_ref() as _StudioEvents
