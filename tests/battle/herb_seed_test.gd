extends GdUnitTestSuite

# Power Herb and the terrain seeds (held items, batch 5, first part).

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

## Seed → `[terrain, stat]`, written out apart from the code's.
const SEEDS := {
	&"electric_seed": [&"electric_terrain", &"defense"],
	&"grassy_seed": [&"grassy_terrain", &"defense"],
	&"misty_seed": [&"misty_terrain", &"special_defense"],
	&"psychic_seed": [&"psychic_terrain", &"special_defense"],
}

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var ids: Array[StringName] = [&"power_herb", &"terrain_extender"]
	ids.append_array(SEEDS.keys())
	for id in ids:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"held_item": item, "ability": ability})


## A started wild battle, the player's Pokémon faster; nothing said yet.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages' keys, the banners ("item 0 power_herb") and the HP
## changes ("hp 1").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"item":
			found.append("item %d %s" % [event.battler.side, event.what])
		elif event.kind == &"hp":
			found.append("hp %d" % event.battler.side)
	return found


func test_power_herb_makes_a_charged_move_hit_at_once_and_is_used_up() -> void:
	var battle := _battle([_mon(&"power_herb", [&"skull_bash"])], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var told := _told(_turn(battle))
	var charged := told.find("wg.battle.charge.skull_bash")
	assert_int(charged).is_greater_equal(0)
	assert_int(told.find("wg.battle.power_herb")).is_greater(charged)
	assert_bool(told.slice(charged).has("hp 1")).is_true()
	assert_str(String(own.held_item)).is_empty()
	assert_object(own.effect(&"forced_move")).is_null()


func test_without_the_herb_the_move_charges_and_a_foe_s_herb_does_nothing() -> void:
	var battle := _battle([_mon(&"", [&"skull_bash"])], [_mon(&"power_herb")])
	var told := _told(_turn(battle))
	assert_bool(told.has("wg.battle.power_herb.wild")).is_false()
	assert_bool(told.has("hp 1")).is_false()
	var own: WgBattler = battle.sides[0][0]
	assert_object(own.effect(&"forced_move")).is_not_null()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("power_herb")


func test_solar_beam_in_the_sun_keeps_the_herb() -> void:
	var battle := _battle([_mon(&"power_herb", [&"solar_beam"])], [_mon()])
	battle.weather = Weather.new(&"sunny", -1)
	var told := _told(_turn(battle))
	assert_bool(told.has("wg.battle.power_herb")).is_false()
	assert_bool(told.has("hp 1")).is_true()
	assert_str(String(battle.sides[0][0].held_item)).is_equal("power_herb")


func test_power_herb_shortens_solar_beam_out_of_the_sun() -> void:
	var battle := _battle([_mon(&"power_herb", [&"solar_beam"])], [_mon()])
	var told := _told(_turn(battle))
	assert_bool(told.has("wg.battle.power_herb")).is_true()
	assert_bool(told.has("hp 1")).is_true()


func test_each_seed_raises_its_stat_as_its_terrain_starts_and_is_used_up() -> void:
	for id: StringName in SEEDS:
		var expected: Array = SEEDS[id]
		var battle := _battle([_mon(&"", [expected[0]])], [_mon(id)])
		var foe: WgBattler = battle.sides[1][0]
		var told := _told(_turn(battle))
		var started := told.find("wg.battle." + String(expected[0]))
		assert_int(started).override_failure_message(id).is_greater_equal(0)
		assert_str(told[started + 1]).is_equal("item 1 " + String(id))
		for stat: StringName in [&"defense", &"special_defense"]:
			var stage := 1 if stat == expected[1] else 0
			assert_int(foe.stages.get(stat, 0)).override_failure_message(id).is_equal(stage)
		assert_str(String(foe.held_item)).is_empty()


func test_a_seed_waits_for_its_own_terrain() -> void:
	var battle := _battle(
		[_mon(&"", [&"grassy_terrain", &"electric_terrain"])], [_mon(&"misty_seed")]
	)
	var foe: WgBattler = battle.sides[1][0]
	assert_bool(_told(_turn(battle)).has("item 1 misty_seed")).is_false()
	assert_str(String(foe.held_item)).is_equal("misty_seed")
	assert_int(foe.stages.get(&"special_defense", 0)).is_equal(0)


func test_a_seed_holder_coming_in_on_its_terrain_uses_it() -> void:
	var battle := _battle([_mon(&"", [&"electric_terrain"]), _mon(&"electric_seed")], [_mon()])
	_turn(battle)
	assert_str(String(battle.terrain.name)).is_equal("electric_terrain")
	var told := _told(_turn(battle, WgBattleChoice.switch_to(1)))
	var holder := battle.active(0)
	assert_bool(told.has("item 0 electric_seed")).is_true()
	assert_int(holder.stages.get(&"defense", 0)).is_equal(1)
	assert_str(String(holder.held_item)).is_empty()


func test_a_seed_is_used_by_its_holder_coming_in_not_by_another() -> void:
	var battle := _battle([_mon(&"electric_seed")], [_mon()])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	battle.terrain = Terrain.new(&"electric_terrain", 5, battle)
	var seed := BattleField.item_of(battle, own)
	seed.on_switch_event(battle, own, foe)
	assert_str(String(own.held_item)).is_equal("electric_seed")
	seed.on_switch_event(battle, foe, own)
	assert_str(String(own.held_item)).is_empty()
	assert_int(own.stages.get(&"defense", 0)).is_equal(1)


func test_a_seed_holder_coming_in_on_another_terrain_keeps_it() -> void:
	var battle := _battle([_mon(&"", [&"psychic_terrain"]), _mon(&"electric_seed")], [_mon()])
	_turn(battle)
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_str(String(battle.active(0).held_item)).is_equal("electric_seed")


func test_a_seed_holder_coming_in_with_no_terrain_keeps_it() -> void:
	var battle := _battle([_mon(), _mon(&"electric_seed")], [_mon()])
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_str(String(battle.active(0).held_item)).is_equal("electric_seed")


func test_the_terrain_s_end_and_its_replacement_are_told_to_the_field() -> void:
	var battle := _battle(
		[_mon(&"", [&"electric_terrain", &"grassy_terrain", &"splash"])], [_mon()]
	)
	var heard: Array[Array] = []
	var listener := _Listener.new(heard)
	var foe: WgBattler = battle.sides[1][0]
	foe.add_effect(listener)
	battle.config.terrain_turns = 2
	_turn(battle)
	assert_array(heard).is_equal([[&"electric_terrain", &""]])
	_turn(battle, WgBattleChoice.use(1))
	assert_array(heard.back()).is_equal([&"grassy_terrain", &"electric_terrain"])
	for _turns in 5:
		if battle.terrain == null:
			break
		_turn(battle, WgBattleChoice.use(2))
	assert_array(heard.back()).is_equal([&"", &"grassy_terrain"])
	assert_int(heard.size()).is_equal(3)
	assert_object(battle.terrain).is_null()


## Writes down each terrain change it is told.
class _Listener:
	extends WgBattleEffect

	var _heard: Array[Array]

	func _init(heard: Array[Array]) -> void:
		name = &"listener"
		_heard = heard

	func on_terrain_change(_battle: WgBattle, terrain: StringName, last: StringName) -> void:
		_heard.append([terrain, last])
