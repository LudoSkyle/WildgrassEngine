extends GdUnitTestSuite

# Aqua Ring (design 39): its user wrapped in a veil of water, 1/16 of its
# max HP back at each end of turn.

const World := preload("res://tests/support/battle_world.gd")
const AquaRing := preload("res://addons/wildgrass/battle/effects/aqua_ring.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A wild battle, started, nothing said yet, the player's Pokémon knowing
## `moves`, holding `item`, faster.
func _battle(moves: Array = [&"aqua_ring", &"splash"], item := &"") -> WgBattle:
	var own := _world.make(&"plainmon", moves, 50, {"held_item": item})
	var battle := _world.battle([own], [_world.make(&"plainmon", [&"splash"])], 1)
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move `slot` chosen: what is said.
func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_it_wraps_its_user_then_gives_back_a_16th_at_each_end_of_turn() -> void:
	var battle := _battle()
	var own := battle.active(0)
	own.hp = 1
	var said := _turn(battle)
	var wrapped := said.find("wg.battle.aqua_ring")
	assert_int(wrapped).is_greater(-1)
	assert_int(said.find("wg.battle.aqua_ring.restored")).is_greater(wrapped)
	assert_int(own.hp).is_equal(1 + own.max_hp / 16)
	_turn(battle, 1)
	assert_int(own.hp).is_equal(1 + 2 * (own.max_hp / 16))


func test_used_again_it_fails() -> void:
	var battle := _battle()
	_turn(battle)
	var ring := battle.active(0).effect(&"aqua_ring")
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.failed"])
	assert_array(said).not_contains(["wg.battle.aqua_ring"])
	assert_object(battle.active(0).effect(&"aqua_ring")).is_same(ring)


func test_nothing_at_full_hp_heal_block_s_words_under_it() -> void:
	var battle := _battle([&"splash"])
	var own := battle.active(0)
	own.add_effect(AquaRing.new())
	own.add_effect(HealBlock.new())
	assert_array(_turn(battle)).not_contains(
		["wg.battle.aqua_ring.restored", "wg.battle.hp_full", "wg.battle.heal_prevented"]
	)
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.heal_prevented"])
	assert_array(said).not_contains(["wg.battle.aqua_ring.restored"])
	assert_int(own.hp).is_equal(1)


func test_a_big_root_gives_back_30_percent_more() -> void:
	var battle := _battle([&"splash"], &"big_root")
	var own := battle.active(0)
	own.add_effect(AquaRing.new())
	own.hp = 1
	_turn(battle)
	var part := own.max_hp / 16
	assert_int(own.hp).is_equal(1 + part + part * 30 / 100)


func test_at_least_1_back() -> void:
	var battle := _battle([&"splash"])
	var own := battle.active(0)
	own.max_hp = 10
	own.hp = 1
	own.add_effect(AquaRing.new())
	_turn(battle)
	assert_int(own.hp).is_equal(2)


func test_a_fainted_holder_gets_nothing_back() -> void:
	var battle := _battle([&"splash"])
	var own := battle.active(0)
	var ring := AquaRing.new()
	own.add_effect(ring)
	own.hp = 0
	ring.on_end_turn_event(battle)
	assert_int(own.hp).is_equal(0)
