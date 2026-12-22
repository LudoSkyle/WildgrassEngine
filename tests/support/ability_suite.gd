extends GdUnitTestSuite

# What the suites of the later games' abilities share: a battle world made
# anew for each test, a battle started, a turn, the words told.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## A wild battle (a double if `double`) started, the player's side faster, no
## critical hit; its events cleared.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	for battler: WgBattler in battle.sides[0]:
		battler.stages[&"speed"] = 6
	battle.events.clear()
	return battle


## `id` registered again with `changes`, for this test's world.
func _change(id: StringName, changes: Dictionary) -> WgMove:
	var move := _world.moves.find(id)
	for key: String in changes:
		if key == "flags":
			move.flags.assign(changes[key])
		else:
			move.set(key, changes[key])
	return move


## The factor the effects asked give `move`'s power from `user` on `target`.
static func _power(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> float:
	var factor := 1.0
	for effect in battle.each_effects([user, target]):
		factor *= effect.base_power_multiplier(user, target, move, move.power)
	return factor


## A turn, the player's first Pokémon using its move in `slot`: the keys
## said and the banners ("ability 1 mummy").
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return _told(events)


static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %d %s" % [event.battler.side, event.what])
	return found
