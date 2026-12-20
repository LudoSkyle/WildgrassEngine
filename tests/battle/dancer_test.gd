extends GdUnitTestSuite

# Dancer (design 41, batch 38): a dance another Pokémon used, danced again
# by the holder.

const World := preload("res://tests/support/battle_world.gd")
const BattleDancer := preload("res://addons/wildgrass/battle/battle_dancer.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Snatch := preload("res://addons/wildgrass/battle/effects/snatch.gd")
const ForcedMove := preload("res://addons/wildgrass/battle/effects/forced_move.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")


## Says "script.after_attack" after each action's move.
class AfterAttack:
	extends WgBattleScript

	func after_attack(battle: WgBattle, _user: WgBattler, _move: WgMove) -> void:
		battle.say("script.after_attack")


var _world: World


func before_test() -> void:
	_world = World.new(self)
	var status := WgMove.Category.STATUS
	var quiver := {"effect": &"stat", "accuracy": 0, "target": &"user", "flags": [&"dance"]}
	quiver["stat_changes"] = [{"stat": &"special_attack", "stages": 1}]
	_world._move(&"quiver_dance", &"bug", status, 0, quiver)
	var feather := {"effect": &"stat", "accuracy": 0, "flags": [&"dance"]}
	feather["stat_changes"] = [{"stat": &"attack", "stages": -2}]
	_world._move(&"feather_dance", &"flying", status, 0, feather)
	var fiery := {"effect": &"basic", "accuracy": 0, "flags": [&"dance"]}
	_world._move(&"fiery_dance", &"fire", WgMove.Category.SPECIAL, 80, fiery)
	var petal := {"effect": &"outrage", "accuracy": 0, "flags": [&"dance"]}
	_world._move(&"petal_dance", &"grass", WgMove.Category.SPECIAL, 120, petal)
	var plain := feather.merged({"flags": []}, true)
	_world._move(&"plain_feather", &"flying", status, 0, plain)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, more := {}) -> WgPokemon:
	return _world.make(&"plainmon", known, 50, more)


func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	return events


## The banners shown, by species and ability, in order.
static func _banners(events: Array[WgBattleEvent]) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for event in events:
		if event.kind == &"ability" and event.what == &"dancer":
			found.append(event.battler)
	return found


func _stage(battler: WgBattler, stat: StringName) -> int:
	return battler.stages.get(stat, 0)


func test_a_dancer_dances_a_foe_s_dance_on_itself_its_history_kept() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"quiver_dance"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(_banners(events)).is_equal([own])
	assert_int(_stage(own, &"special_attack")).is_equal(1)
	assert_int(_stage(foe, &"special_attack")).is_equal(1)
	(
		assert_array(own.history.map(func(used: Dictionary) -> StringName: return used["move"].id))
		. is_equal([&"splash"])
	)
	var dancer := BattleField.ability_of(battle, own)
	assert_bool(dancer.get(&"dancing")).is_false()


func test_a_dance_aimed_at_the_dancer_by_a_foe_is_danced_back_at_it() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"feather_dance"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(_stage(own, &"attack")).is_equal(-2)
	assert_int(_stage(foe, &"attack")).is_equal(-2)


func test_an_ally_s_dance_is_danced_at_its_target_slowest_dancer_first() -> void:
	var slow := _mon([&"splash"], {"ability": &"dancer"})
	var battle := _battle(
		[slow, _mon([&"feather_dance"])],
		[_mon([&"splash"], {"ability": &"dancer"}), _mon([&"splash"])],
		true
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	var foe: WgBattler = battle.sides[1][0]
	var other: WgBattler = battle.sides[1][1]
	own.stages[&"speed"] = -1
	BattleDancer.follow(
		battle, ally, battle.moves.find(&"feather_dance"), WgBattleChoice.use(0, 1, 1)
	)
	assert_array(_banners(battle.events)).is_equal([own, foe])
	assert_int(_stage(other, &"attack")).is_equal(-2)
	assert_int(_stage(ally, &"attack")).is_equal(-2)


func test_a_dancer_does_not_dance_its_own_dance() -> void:
	var battle := _battle([_mon([&"quiver_dance"], {"ability": &"dancer"})], [_mon([&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(_banners(events)).is_empty()
	assert_int(_stage(own, &"special_attack")).is_equal(1)


func test_a_dancer_fainted_by_an_earlier_dancer_does_not_dance() -> void:
	var battle := _battle(
		[_mon([&"fiery_dance"]), _mon([&"splash"], {"ability": &"dancer"})],
		[_mon([&"splash"]), _mon([&"splash"], {"ability": &"dancer"})],
		true
	)
	var launcher: WgBattler = battle.sides[0][0]
	var own: WgBattler = battle.sides[0][1]
	var other: WgBattler = battle.sides[1][1]
	own.stages[&"speed"] = -6
	other.hp = 1
	var aimed := WgBattleChoice.use(0, 1, 1)
	BattleDancer.follow(battle, launcher, battle.moves.find(&"fiery_dance"), aimed)
	assert_bool(other.is_alive()).is_false()
	assert_array(_banners(battle.events)).is_equal([own])


func test_a_dancer_out_of_reach_or_flinching_does_not_dance() -> void:
	for mark: StringName in [&"out_of_reach", &"flinch"]:
		var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"splash"])])
		var own: WgBattler = battle.sides[0][0]
		var foe: WgBattler = battle.sides[1][0]
		var held := WgBattleEffect.new()
		held.name = mark
		own.add_effect(held)
		BattleDancer.follow(
			battle, foe, battle.moves.find(&"quiver_dance"), WgBattleChoice.use(0, 1, 0)
		)
		assert_array(_banners(battle.events)).is_empty()


func test_no_dance_after_a_move_not_flagged_so_or_stolen() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"splash"])])
	var foe: WgBattler = battle.sides[1][0]
	var aimed := WgBattleChoice.use(0, 0, 0)
	BattleDancer.follow(battle, foe, battle.moves.find(&"plain_feather"), aimed)
	assert_array(_banners(battle.events)).is_empty()
	foe.add_effect(Snatch.new(&"snatched"))
	BattleDancer.follow(battle, foe, battle.moves.find(&"feather_dance"), aimed)
	assert_array(_banners(battle.events)).is_empty()
	assert_int(_stage(battle.sides[0][0], &"attack")).is_equal(0)


func test_an_ally_s_dance_on_itself_is_danced_on_the_dancer() -> void:
	var battle := _battle(
		[_mon([&"splash"], {"ability": &"dancer"}), _mon([&"quiver_dance"])],
		[_mon([&"splash"]), _mon([&"splash"])],
		true
	)
	var own: WgBattler = battle.sides[0][0]
	var ally: WgBattler = battle.sides[0][1]
	BattleDancer.follow(battle, ally, battle.moves.find(&"quiver_dance"), WgBattleChoice.use(0))
	assert_int(_stage(own, &"special_attack")).is_equal(1)
	assert_int(_stage(ally, &"special_attack")).is_equal(0)


func test_a_dancer_in_an_assault_vest_dances_a_status_dance() -> void:
	var holder := _mon([&"splash"], {"ability": &"dancer", "held_item": &"assault_vest"})
	var battle := _battle([holder], [_mon([&"quiver_dance"])])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(_stage(own, &"special_attack")).is_equal(1)
	var vest := BattleField.item_of(battle, own)
	var none: Array[WgBattler] = []
	(
		assert_str(
			vest.on_move_prevention_user(battle, own, none, battle.moves.find(&"quiver_dance"))
		)
		. is_equal(WgBattleEffect.PREVENT)
	)


func test_a_damaging_dance_is_danced_back_in_a_turn_by_the_acting_dancer() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"fiery_dance"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(own.hp).is_less(own.max_hp)
	assert_object(battle._acting).is_null()


func test_the_dancer_acts_and_holds_the_blows_while_it_dances() -> void:
	var battle := _battle(
		[_mon([&"fiery_dance"])],
		[_world.make(&"plainmon", [&"splash"], 90, {"ability": &"dancer"})]
	)
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.pokemon.level = 5
	own.hp = 1
	own.pokemon.friendship = 100
	battle.blows.append({"target": foe})
	BattleDancer.follow(battle, own, battle.moves.find(&"fiery_dance"), WgBattleChoice.use(0))
	assert_bool(own.is_alive()).is_false()
	assert_int(own.pokemon.friendship).is_equal(95)
	assert_object(battle.blows[0]["target"]).is_same(own)
	assert_object(battle._acting).is_null()


func test_a_dance_is_danced_even_when_its_user_could_not_move() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"quiver_dance"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	BattleStatuses.give_status(battle, foe, &"sleep")
	foe.status_count = 5
	_turn(battle)
	assert_int(_stage(foe, &"special_attack")).is_equal(0)
	assert_int(_stage(own, &"special_attack")).is_equal(1)


func test_petal_dance_danced_does_not_rampage() -> void:
	var battle := _battle([_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"petal_dance"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.config.rampage_turns.assign([3])
	_turn(battle)
	assert_object(foe.effect(&"forced_move")).is_not_null()
	assert_object(own.effect(&"forced_move")).is_null()
	assert_object(own.effect(&"confusion")).is_null()
	var petal := battle.moves.find(&"petal_dance")
	own.add_effect(ForcedMove.new(petal, foe, 3))
	var dancer := BattleField.ability_of(battle, own)
	dancer.set(&"dancing", true)
	var none: Array[WgBattler] = []
	battle.procedures.procedure_for(petal).on_failure(battle, own, petal, none, &"accuracy")
	assert_object(own.effect(&"forced_move")).is_not_null()


func test_the_dance_comes_after_the_battle_script_s_after_attack() -> void:
	var battle := _world.battle(
		[_mon([&"splash"], {"ability": &"dancer"})], [_mon([&"quiver_dance"])]
	)
	battle.setup.battle_script = AfterAttack.new()
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"speed"] = 6
	var events := _turn(battle)
	var keys := World.keys(events)
	var banner := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.kind == &"ability"
	)
	var after := -1
	for index in events.size():
		if events[index].key == "script.after_attack":
			after = index
	assert_int(keys.count("script.after_attack")).is_equal(2)
	assert_int(banner).is_greater(after)


func test_a_dancer_s_own_petal_dance_still_rampages() -> void:
	var battle := _battle([_mon([&"petal_dance"], {"ability": &"dancer"})], [_mon([&"splash"])])
	battle.config.rampage_turns.assign([3])
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_object(own.effect(&"forced_move")).is_not_null()
