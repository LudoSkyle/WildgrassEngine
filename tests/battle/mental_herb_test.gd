extends GdUnitTestSuite

# Mental Herb (design 39, batch 2).

const World := preload("res://tests/support/battle_world.gd")
const Attract := preload("res://addons/wildgrass/battle/effects/attract.gd")
const Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")
const Taunt := preload("res://addons/wildgrass/battle/effects/taunt.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	var item := WgItem.new()
	item.id = &"mental_herb"
	item.name = "Mental Herb"
	_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A wild battle against a Pokémon holding Mental Herb (with `ability`),
## started, nothing said yet; the player's faster.
func _battle(ability := &"") -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"], 50)],
		[
			_world.make(
				&"plainmon", [&"splash"], 50, {"ability": ability, "held_item": &"mental_herb"}
			)
		],
		1,
		&"wild"
	)
	battle.start()
	_own(battle).stages[&"speed"] = 1
	battle.events.clear()
	return battle


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


## The messages' keys and the banners ("item mental_herb").
func _turn(battle: WgBattle) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %s" % [event.kind, event.what])
	return found


func _names(battler: WgBattler) -> Array:
	return battler.effects.map(func(effect: WgBattleEffect) -> StringName: return effect.name)


func test_it_ends_every_mental_effect_after_the_action_its_banner_then_each_one_s_words() -> void:
	var battle := _battle()
	var foe := _foe(battle)
	foe.add_effect(Taunt.new(3))
	foe.add_effect(Disable.new(_world.moves.find(&"splash")))
	foe.add_effect(HealBlock.new())
	foe.add_effect(Attract.new(_own(battle)))
	var told := _turn(battle)
	var banner := told.find("item mental_herb")
	assert_int(banner).is_not_equal(-1)
	(
		assert_array(told.slice(banner + 1, banner + 5))
		. is_equal(
			[
				"wg.battle.taunt.ended.wild",
				"wg.battle.disable_ended.wild",
				"wg.battle.heal_block_ended.wild",
				"wg.battle.attract.over.wild",
			]
		)
	)
	assert_int(told.count("item mental_herb")).is_equal(1)
	assert_int(told.count("wg.battle.taunt.ended.wild")).is_equal(1)
	assert_array(_names(foe)).is_empty()
	assert_str(String(foe.held_item)).is_empty()


func test_nothing_mental_the_herb_kept() -> void:
	var battle := _battle()
	var told := _turn(battle)
	assert_array(told).not_contains(["item mental_herb"])
	assert_str(String(_foe(battle).held_item)).is_equal("mental_herb")


func test_oblivious_cures_first_the_herb_then_what_is_left_as_the_reference() -> void:
	var battle := _battle(&"oblivious")
	var foe := _foe(battle)
	foe.add_effect(Taunt.new(3))
	foe.add_effect(Disable.new(_world.moves.find(&"splash")))
	var told := _turn(battle)
	var ability := told.find("ability oblivious")
	var item := told.find("item mental_herb")
	assert_int(ability).is_not_equal(-1)
	assert_array(told.slice(ability + 1, ability + 4)).is_equal(
		["wg.battle.taunt.ended.wild", "item mental_herb", "wg.battle.disable_ended.wild"]
	)
	assert_int(item).is_greater(ability)
	assert_array(_names(foe)).is_empty()


func test_a_love_oblivious_cured_leaves_the_herb_held() -> void:
	var battle := _battle(&"oblivious")
	var foe := _foe(battle)
	foe.add_effect(Attract.new(_own(battle)))
	var told := _turn(battle)
	assert_array(told).contains(["ability oblivious", "wg.battle.attract.over.wild"])
	assert_array(told).not_contains(["item mental_herb"])
	assert_str(String(foe.held_item)).is_equal("mental_herb")
