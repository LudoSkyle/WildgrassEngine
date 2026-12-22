extends RefCounted

# A battle for the moves of Generations 8 and 9: a move of a procedure made
# in one line, a battle with nothing left to chance but what a test asks,
# and what its events say.

const World := preload("res://tests/support/battle_world.gd")
const Weighing := preload("res://addons/wildgrass/battle/ai_weighing.gd")

var world: World


func _init(suite: Node) -> void:
	world = World.new(suite)


func free_all() -> void:
	world.root.free()
	world.cleanup()


## The damaging move `id` of the procedure of its name, registered.
func move(id: StringName, type: StringName, power: int, more := {}) -> WgMove:
	var options := {"effect": id, "target": &"adjacent_pokemon", "flags": [&"protectable"]}
	options.merge(more, true)
	world._move(id, type, WgMove.Category.PHYSICAL, power, options)
	return world.moves.find(id)


## A battle started of `own` against `foe`, two at a time when `double`: no
## critical hit, the damage's factor at 100, the player's first; nothing
## said yet.
func battle(own: Array, foe: Array, double := false) -> WgBattle:
	var made := world.battle(own, foe, 1, &"trainer" if double else &"wild")
	made.setup.double = double
	made.config.critical_rates.assign([0])
	made.config.random_max = 100
	made.start()
	for battler in made.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	made.events.clear()
	return made


## The player's `species` of level 50 knowing `known` against a `foe` of
## level 100 splashing about.
func duel(
	known: Array, foe := &"plainmon", species := &"plainmon", more := {}, foe_more := {}
) -> WgBattle:
	return battle(
		[world.make(species, known, 50, more)], [world.make(foe, [&"splash"], 100, foe_more)]
	)


static func procedure(made: WgBattle, used: WgMove) -> WgMoveProcedure:
	return made.procedures.procedure_for(used)


## The power of `used` from the player's first on the foe's.
static func power(made: WgBattle, used: WgMove) -> int:
	return procedure(made, used).power_of(made, made.sides[0][0], made.sides[1][0], used)


## Its chance to hit, from the player's first on the foe's.
static func odds(made: WgBattle, used: WgMove) -> float:
	return procedure(made, used).chance_of_hit(made, made.sides[0][0], made.sides[1][0], used)


## Its damage, from the player's first on the foe's.
static func damage(made: WgBattle, used: WgMove, critical := false) -> int:
	return procedure(made, used).damage_of(made, made.sides[0][0], made.sides[1][0], used, critical)


## A turn, the player's move in slot `slot` chosen: its events.
static func turn(made: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events := made.choose(WgBattleChoice.use(slot))
	events.append_array(made.play_turn())
	return events


## `used` played by `user` on `targets` at once, no turn around it: its
## events.
static func play(
	made: WgBattle, used: WgMove, targets: Array, user: WgBattler = null
) -> Array[WgBattleEvent]:
	var aimed: Array[WgBattler] = []
	aimed.assign(targets)
	var from := made.events.size()
	made.blows.clear()
	procedure(made, used).proceed(made, made.sides[0][0] if user == null else user, used, aimed)
	return made.events.slice(from)


## The HP `battler` lost in `events`, each loss.
static func lost(events: Array[WgBattleEvent], battler: WgBattler) -> Array[int]:
	var found: Array[int] = []
	for event in events:
		if event.kind == &"hp" and event.battler == battler and event.to < event.from:
			found.append(event.from - event.to)
	return found


## The values of the message `key` in `events`; {} if it is not said.
static func values(events: Array[WgBattleEvent], key: String) -> Dictionary:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event.values
	return {}


## The weight the AI of level `level` gives `used`, of its procedure's own.
static func weight(made: WgBattle, used: WgMove, level: int) -> float:
	var weigh: Callable = made.procedures.ai_weighing_of(used.effect, level)["weigh"]
	return float(weigh.call(made, used, made.sides[0][0], made.sides[1][0]))


## The weight of `used` landing `hits` blows of `blow_power`.
static func blows_weight(made: WgBattle, used: WgMove, hits: float, blow_power: int) -> float:
	var own: WgBattler = made.sides[0][0]
	var foe: WgBattler = made.sides[1][0]
	return (
		Weighing.kind_weight(made, used, own, foe)
		* Weighing.power_weight(
			made, blow_power * hits * Weighing.effectiveness(made, used, own, foe)
		)
	)
