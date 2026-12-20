extends GdUnitTestSuite

# Magic Bounce (design 41, batch 38): a status move sent back as Magic
# Coat's, its banner shown.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var leer := {"effect": &"stat", "flags": [&"reflectable", &"protectable"]}
	leer["stat_changes"] = [{"stat": &"defense", "stages": -1}]
	_world._move(&"leer", &"normal", WgMove.Category.STATUS, 0, leer)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(known: Array, ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", known, 50, {"ability": ability})


func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## The turn's messages and banners ("ability magic_bounce").
func _turn(battle: WgBattle) -> Array[String]:
	var events := battle.choose(WgBattleChoice.use(0))
	events.append_array(battle.play_turn())
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


func test_magic_bounce_sends_a_status_move_back_its_banner_shown() -> void:
	var battle := _battle([_mon([&"splash"], &"magic_bounce")], [_mon([&"leer"])])
	var said := _turn(battle)
	assert_array(said).contains(["ability magic_bounce"])
	assert_int(said.find("ability magic_bounce")).is_greater(said.find("wg.battle.used.wild"))
	var own: WgBattler = battle.sides[0][0]
	assert_int(own.stages.get(&"defense", 0)).is_equal(0)
	assert_int(battle.sides[1][0].stages[&"defense"]).is_equal(-1)


func test_a_mold_breaker_goes_past_magic_bounce() -> void:
	var battle := _battle([_mon([&"splash"], &"magic_bounce")], [_mon([&"leer"], &"mold_breaker")])
	var said := _turn(battle)
	assert_array(said).not_contains(["ability magic_bounce"])
	assert_int(battle.sides[0][0].stages[&"defense"]).is_equal(-1)


func test_magic_bounce_sends_back_only_a_move_reaching_its_holder() -> void:
	var battle := _battle([_mon([&"splash"], &"magic_bounce")], [_mon([&"leer"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var bounce := BattleField.ability_of(battle, own)
	var leer := _world.moves.find(&"leer")
	assert_bool(bounce.on_move_reflection(battle, own, foe, leer)).is_false()
	assert_bool(bounce.on_move_reflection(battle, foe, own, leer)).is_true()


func test_spikes_bounced_land_on_their_user_s_side() -> void:
	var battle := _battle([_mon([&"splash"], &"magic_bounce")], [_mon([&"spikes"])])
	_turn(battle)
	assert_object(BattleStatuses.side_effect(battle, 1, &"spikes")).is_not_null()
	assert_object(BattleStatuses.side_effect(battle, 0, &"spikes")).is_null()


func test_a_move_bounced_is_not_bounced_again() -> void:
	for id: StringName in [&"leer", &"spikes"]:
		var battle := _battle([_mon([&"splash"], &"magic_bounce")], [_mon([id], &"magic_bounce")])
		var said := _turn(battle)
		assert_int(said.count("ability magic_bounce")).is_equal(1)
		if id == &"leer":
			assert_int(battle.sides[1][0].stages[&"defense"]).is_equal(-1)
		else:
			assert_object(BattleStatuses.side_effect(battle, 1, &"spikes")).is_not_null()
			assert_object(BattleStatuses.side_effect(battle, 0, &"spikes")).is_null()
