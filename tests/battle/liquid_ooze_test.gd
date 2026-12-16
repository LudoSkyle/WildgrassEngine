extends GdUnitTestSuite

# Liquid Ooze (design 39, batch 4).

const World := preload("res://tests/support/battle_world.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var item := WgItem.new()
	item.id = &"big_root"
	item.name = "Big Root"
	_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A wild battle: the player's Plainmon knowing `moves` (with `more`)
## against a Toximon with Liquid Ooze using Splash; started, the player's
## faster.
func _battle(moves: Array, more := {}) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", moves, 50, more)],
		[_world.make(&"toximon", [&"splash"], 50, {"ability": &"liquid_ooze"})],
		1,
		&"wild"
	)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's first move used: what is said and shown.
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return World.said(events)


func test_a_drain_hurts_its_user_instead_full_or_not() -> void:
	var battle := _battle([&"giga_drain"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	var banner := said.find("ability toximon")
	assert_int(banner).is_greater(0)
	assert_array(said.slice(banner - 1, banner + 3)).is_equal(
		["hp toximon", "ability toximon", "hp plainmon", "wg.battle.liquid_ooze"]
	)
	assert_array(said).not_contains(["wg.battle.drained.wild", "wg.battle.drained"])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - maxi((foe.max_hp - foe.hp) / 2, 1))


func test_under_heal_block_it_still_hurts_unsaid() -> void:
	var battle := _battle([&"leech_seed"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	own.hp = 100
	own.add_effect(HealBlock.new())
	var said := _turn(battle)
	assert_array(said).contains(["ability toximon", "wg.battle.liquid_ooze"])
	assert_array(said).not_contains(["wg.battle.heal_prevented"])
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(100 - maxi(foe.max_hp / 8, 1))


func test_big_root_makes_it_hurt_more() -> void:
	var battle := _battle([&"giga_drain"], {"held_item": &"big_root"})
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	_turn(battle)
	var dealt := foe.max_hp - foe.hp
	assert_int(own.hp).is_equal(own.max_hp - maxi(floori(dealt * 1.3 / 2), 1))


func test_leech_seed_s_drain_hurts_its_drainer_too() -> void:
	var battle := _battle([&"leech_seed"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var said := _turn(battle)
	var sapped := said.find("wg.battle.leech_seed.sapped.wild")
	assert_int(sapped).is_greater(-1)
	assert_array(said.slice(sapped, sapped + 5)).is_equal(
		[
			"wg.battle.leech_seed.sapped.wild",
			"hp toximon",
			"ability toximon",
			"hp plainmon",
			"wg.battle.liquid_ooze"
		]
	)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(own.max_hp - maxi(foe.max_hp / 8, 1))


func test_it_may_knock_the_drainer_out_its_words_first() -> void:
	var battle := _battle([&"giga_drain"])
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var said := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_int(said.find("faint plainmon")).is_greater(said.find("wg.battle.liquid_ooze"))
	assert_int(said.find("wg.battle.liquid_ooze")).is_greater(-1)


func test_a_holder_knocked_out_by_the_blow_still_hurts_the_drainer() -> void:
	var battle := _battle([&"giga_drain"])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	foe.hp = 2
	var said := _turn(battle)
	assert_bool(foe.is_alive()).is_false()
	assert_array(said).contains(["ability toximon", "wg.battle.liquid_ooze"])
	assert_int(own.hp).is_equal(own.max_hp - 1)


func test_a_drainer_with_magic_guard_neither_loses_nor_gets_hp() -> void:
	var battle := _battle([&"giga_drain"], {"ability": &"magic_guard"})
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).not_contains(
		["ability toximon", "hp plainmon", "wg.battle.liquid_ooze", "wg.battle.drained.wild"]
	)
	assert_int(own.hp).is_equal(1)


func test_its_holder_draining_another_gets_its_hp_back() -> void:
	var battle := _world.battle(
		[_world.make(&"toximon", [&"giga_drain"], 50, {"ability": &"liquid_ooze"})],
		[_world.make(&"plainmon", [&"splash"], 50)],
		1,
		&"wild"
	)
	battle.start()
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var said := _turn(battle)
	assert_array(said).contains(["wg.battle.drained.wild"])
	assert_array(said).not_contains(["ability toximon", "wg.battle.liquid_ooze"])
	assert_int(own.hp).is_greater(1)
