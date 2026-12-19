extends GdUnitTestSuite

# Yawn (design 39, batch 3), and an ally's Sweet Veil keeping sleep off.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


func _mon(moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle, started, nothing said yet, the player's Pokémon faster;
## `double` two on each side.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.setup.double = double
	battle.start()
	battle.active(0, 0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _foe(battle: WgBattle) -> WgBattler:
	return battle.active(1, 0)


## A turn, each of the player's Pokémon choosing its move `slot` (or its
## first) on the first foe; what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	for one in 2 if battle.setup.double else 1:
		var move := slot if one == 0 else 0
		events.append_array(battle.choose(WgBattleChoice.use(move, 1, 0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_its_target_grows_drowsy_then_falls_asleep_at_the_end_of_the_next_turn() -> void:
	var battle := _battle([_mon([&"yawn", &"splash"])], [_mon()])
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.yawn.drowsy.wild"])
	assert_str(String(_foe(battle).status)).is_empty()
	said = _turn(battle, 1)
	assert_str(said[said.size() - 1]).is_equal("wg.battle.status.sleep.wild")
	assert_str(String(_foe(battle).status)).is_equal("sleep")
	assert_object(_foe(battle).effect(&"drowsiness")).is_null()


func test_it_fails_to_affect_a_target_with_a_status_drowsy_or_behind_a_doll() -> void:
	for kept: String in ["status", "drowsy", "doll"]:
		var battle := _battle([_mon([&"yawn"])], [_mon()])
		var foe := _foe(battle)
		match kept:
			"status":
				Statuses.give_status(battle, foe, &"paralysis")
			"drowsy":
				_turn(battle)
			"doll":
				foe.add_effect(Substitute.new(battle, foe))
		battle.events.clear()
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.yawn.failed_to_affect.wild"])
		assert_array(said).not_contains(["wg.battle.yawn.drowsy.wild"])


func test_insomnia_vital_spirit_or_leaf_guard_in_the_sun_it_fails_to_affect() -> void:
	for ability: StringName in [&"insomnia", &"vital_spirit", &"leaf_guard", &"comatose"]:
		var battle := _battle([_mon([&"yawn"])], [_mon([&"splash"], ability)])
		battle.weather = Weather.new(&"sunny", 5)
		var said := _turn(battle)
		assert_array(said).contains(["wg.battle.yawn.failed_to_affect.wild"])
		assert_object(_foe(battle).effect(&"drowsiness")).is_null()


func test_leaf_guard_out_of_the_sun_grows_drowsy() -> void:
	var battle := _battle([_mon([&"yawn"])], [_mon([&"splash"], &"leaf_guard")])
	assert_array(_turn(battle)).contains(["wg.battle.yawn.drowsy.wild"])


func test_a_sweet_veil_its_own_or_an_ally_s_its_banner_then_it_fails() -> void:
	for ally: bool in [false, true]:
		var battle := _battle(
			[_mon([&"yawn"]), _mon([&"splash"])],
			[
				_mon([&"splash"], &"" if ally else &"sweet_veil"),
				_mon([&"splash"], &"sweet_veil" if ally else &"")
			],
			true
		)
		var said := _turn(battle)
		var banner := said.find("ability plainmon")
		assert_int(banner).is_not_equal(-1)
		assert_str(said[banner + 1]).is_equal("wg.battle.failed")
		assert_object(_foe(battle).effect(&"drowsiness")).is_null()


func test_a_status_or_electric_terrain_by_then_ends_it_unsaid() -> void:
	for ending: String in ["status", "terrain"]:
		var battle := _battle([_mon([&"yawn", &"splash"])], [_mon()])
		_turn(battle)
		var foe := _foe(battle)
		if ending == "status":
			Statuses.give_status(battle, foe, &"paralysis")
		else:
			battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
		var said := _turn(battle, 1)
		assert_array(said).not_contains(
			[
				"wg.battle.status.sleep.wild",
				"wg.battle.stays_awake.wild",
				"wg.battle.electric_terrain.protected.wild"
			]
		)
		assert_str(String(foe.status)).is_equal("paralysis" if ending == "status" else "")
		assert_object(foe.effect(&"drowsiness")).is_null()


func test_insomnia_gained_by_then_keeps_it_awake_with_its_words() -> void:
	var battle := _battle([_mon([&"yawn", &"splash"])], [_mon()])
	_turn(battle)
	_foe(battle).ability = &"insomnia"
	var said := _turn(battle, 1)
	assert_array(said).contains(["ability plainmon", "wg.battle.stays_awake.wild"])
	assert_str(String(_foe(battle).status)).is_empty()


func test_an_ally_s_sweet_veil_by_then_keeps_it_awake_with_its_words() -> void:
	var battle := _battle([_mon([&"yawn", &"splash"]), _mon()], [_mon(), _mon()], true)
	_turn(battle)
	battle.active(1, 1).ability = &"sweet_veil"
	var said := _turn(battle, 1)
	assert_array(said).contains(["ability plainmon", "wg.battle.sweet_veil.wild"])
	assert_str(String(_foe(battle).status)).is_empty()


func test_an_ally_s_sweet_veil_keeps_sleep_off_its_side() -> void:
	var battle := _battle([_mon(), _mon()], [_mon(), _mon([&"splash"], &"sweet_veil")], true)
	var own := battle.active(0, 0)
	var foe := _foe(battle)
	battle.events.clear()
	assert_bool(Statuses.give_status(battle, foe, &"sleep", own)).is_false()
	assert_array(World.said(battle.events)).is_equal(
		["ability plainmon", "wg.battle.sweet_veil.wild"]
	)
	assert_bool(Statuses.give_status(battle, own, &"sleep", foe)).is_true()
