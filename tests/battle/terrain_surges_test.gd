extends GdUnitTestSuite

# The surges, Slush Rush, Surge Surfer and Quick Feet (design 41, batch 34):
# a terrain on coming in, and the Speed they give.

const World := preload("res://tests/support/battle_world.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"], item := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A wild battle, no critical hit; the start's events kept in
## `battle.events`.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.events.append_array(battle.start())
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("ability electric_surge").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


func _terrain_name(battle: WgBattle) -> String:
	return String(battle.terrain.name) if battle.terrain != null else ""


func _speed(battle: WgBattle, battler: WgBattler) -> int:
	return BattleFormulas.stat_of(battle, battler, &"speed")


# --- The surges ------------------------------------------------------------------------


func test_each_surge_brings_its_terrain_for_5_turns_with_its_banner_and_words() -> void:
	for case: Array in [
		[&"electric_surge", "electric_terrain"],
		[&"grassy_surge", "grassy_terrain"],
		[&"misty_surge", "misty_terrain"],
		[&"psychic_surge", "psychic_terrain"],
	]:
		var battle := _battle([_mon(case[0])], [_mon()])
		var said := _told(battle.events)
		var banner := said.find("ability %s" % case[0])
		assert_int(banner).is_greater(-1)
		assert_array(said.slice(banner)).contains_exactly(
			["ability %s" % case[0], "wg.battle.%s" % case[1]]
		)
		assert_str(_terrain_name(battle)).is_equal(case[1])
		assert_int(battle.terrain.get(&"turns")).is_equal(5)


func test_a_terrain_extender_makes_a_surge_s_terrain_last_8_turns() -> void:
	var battle := _battle([_mon(&"psychic_surge", [&"splash"], &"terrain_extender")], [_mon()])
	assert_int(battle.terrain.get(&"turns")).is_equal(8)
	var other := _world.battle([_mon(&"psychic_surge")], [_mon()], 1, &"wild")
	other.config.terrain_turns = 3
	other.start()
	assert_int(other.terrain.get(&"turns")).is_equal(3)


## The player's second Pokémon, `ability`, switched in on a field with
## `terrain` on for 2 turns; the switch's events.
func _switched_in(ability: StringName, terrain: StringName) -> Array:
	var battle := _battle([_mon(), _mon(ability)], [_mon()])
	battle.terrain = Terrain.new(terrain, 2, battle)
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
	events.append_array(battle.play_turn())
	return [battle, _told(events)]


func test_a_surge_replaces_the_terrain_on_its_words_ending_first() -> void:
	var switched := _switched_in(&"electric_surge", &"grassy_terrain")
	var battle: WgBattle = switched[0]
	var said: Array[String] = switched[1]
	var banner := said.find("ability electric_surge")
	assert_int(banner).is_greater(-1)
	(
		assert_array(said.slice(banner, banner + 3))
		. contains_exactly(
			[
				"ability electric_surge",
				"wg.battle.grassy_terrain.ended",
				"wg.battle.electric_terrain",
			]
		)
	)
	assert_str(_terrain_name(battle)).is_equal("electric_terrain")
	assert_int(battle.terrain.get(&"turns")).is_equal(4)


func test_its_terrain_on_already_a_surge_says_nothing() -> void:
	var switched := _switched_in(&"misty_surge", &"misty_terrain")
	var battle: WgBattle = switched[0]
	var said: Array[String] = switched[1]
	assert_array(said).not_contains(["ability misty_surge", "wg.battle.misty_terrain"])
	assert_int(battle.terrain.get(&"turns")).is_equal(1)


func test_a_surge_says_nothing_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"electric_surge"), _mon()], [_mon()])
	battle.terrain = null
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
	events.append_array(battle.play_turn())
	var said := _told(events)
	assert_array(said).contains(["wg.battle.go"])
	assert_array(said).not_contains(["ability electric_surge"])
	assert_str(_terrain_name(battle)).is_equal("")


func test_a_surge_s_terrain_ends_as_its_turns_run_out_not_brought_back() -> void:
	var battle := _battle([_mon(&"grassy_surge")], [_mon()])
	(battle.terrain as Terrain).turns = 1
	battle.events.clear()
	var said := _told(_turn(battle))
	assert_array(said).contains(["wg.battle.grassy_terrain.ended"])
	assert_array(said).not_contains(["ability grassy_surge"])
	assert_str(_terrain_name(battle)).is_equal("")


# --- The Speed -------------------------------------------------------------------------


func test_slush_rush_doubles_its_speed_in_hail_felt() -> void:
	var battle := _battle([_mon(&"slush_rush")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var plain := _speed(battle, own)
	battle.weather = Weather.new(&"hail", 5)
	assert_int(_speed(battle, own)).is_equal(plain * 2)
	battle.weather = Weather.new(&"rain", 5)
	assert_int(_speed(battle, own)).is_equal(plain)
	battle.weather = Weather.new(&"hail", 5)
	battle.sides[1][0].ability = &"cloud_nine"
	assert_int(_speed(battle, own)).is_equal(plain)


func test_slush_rush_does_not_spare_its_holder_from_hail() -> void:
	var battle := _battle([_mon(&"slush_rush")], [_mon()])
	battle.weather = Weather.new(&"hail", 5)
	var own: WgBattler = battle.sides[0][0]
	_turn(battle)
	assert_int(own.hp).is_less(own.max_hp)


func test_surge_surfer_doubles_its_speed_on_electric_terrain_even_flying() -> void:
	var battle := _battle([_mon(&"surge_surfer")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var plain := _speed(battle, own)
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	assert_int(_speed(battle, own)).is_equal(plain * 2)
	own.types.assign([&"flying"])
	assert_int(_speed(battle, own)).is_equal(plain * 2)
	battle.terrain = Terrain.new(&"grassy_terrain", 5, battle)
	assert_int(_speed(battle, own)).is_equal(plain)
	battle.terrain = null
	assert_int(_speed(battle, own)).is_equal(plain)
	var attack := BattleFormulas.stat_of(battle, own, &"attack")
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	assert_int(BattleFormulas.stat_of(battle, own, &"attack")).is_equal(attack)


func test_quick_feet_raises_its_speed_by_half_with_any_major_status() -> void:
	var battle := _battle([_mon(&"quick_feet")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var plain := _speed(battle, own)
	for status: StringName in [&"burn", &"poison", &"toxic", &"sleep", &"freeze", &"paralysis"]:
		own.status = status
		assert_int(_speed(battle, own)).is_equal(plain * 3 / 2)
	assert_int(BattleFormulas.stat_of(battle, own, &"defense")).is_equal(
		BattleFormulas.stat_of(battle, battle.sides[1][0], &"defense")
	)
	own.status = &""
	assert_int(_speed(battle, own)).is_equal(plain)
	var other := _battle([_mon()], [_mon()])
	var mine: WgBattler = other.sides[0][0]
	mine.status = &"burn"
	assert_int(_speed(other, mine)).is_equal(plain)
