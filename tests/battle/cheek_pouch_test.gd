extends GdUnitTestSuite

# Cheek Pouch (design 39, batch 4).

const World := preload("res://tests/support/battle_world.gd")
const HealBlock := preload("res://addons/wildgrass/battle/effects/heal_block.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for made: Array in [
		[&"leppa_berry", &"pp", {"berry": {}, "pp": 10}],
		[&"oran_berry", &"heal", {"berry": {}, "hp": 10}],
		[&"persim_berry", &"heal", {"berry": {}, "statuses": [&"confusion"]}],
		[&"razz_berry", &"", {"berry": {}}],
	]:
		var item := WgItem.new()
		item.id = made[0]
		item.kind = made[1]
		item.name = String(made[0]).capitalize()
		item.battle_usable = true
		item.data = made[2]
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A Pokémon with Cheek Pouch (or `ability`), knowing `moves`, holding `item`.
func _mon(item := &"", moves: Array = [&"splash"], ability := &"cheek_pouch") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A wild battle, started, nothing said yet, the player's Pokémon faster.
func _battle(own: WgPokemon, foe: WgPokemon) -> WgBattle:
	var battle := _world.battle([own], [foe], 1, &"wild")
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's choice made: the messages' keys and the banners
## ("ability 0 cheek_pouch").
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
	return found


## The player's Pokémon holding Leppa Berry with `ability`, Growl at 0 PP.
func _leppa(ability := &"cheek_pouch") -> WgBattle:
	var battle := _battle(_mon(&"leppa_berry", [&"splash", &"growl"], ability), _mon())
	battle.sides[0][0].moves[1].pp = 0
	return battle


func test_after_a_held_berry_s_effect_its_banner_then_a_third_of_its_hp() -> void:
	var battle := _leppa()
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var told := _turn(battle)
	var banner := told.find("ability 0 cheek_pouch")
	assert_int(banner).is_greater(told.find("wg.battle.berry_pp"))
	assert_int(told.find("wg.battle.berry_pp")).is_greater(-1)
	assert_str(told[banner + 1]).is_equal("wg.battle.hp_restored")
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 3)


func test_after_persim_berry_s_cure_not_before() -> void:
	var battle := _battle(_mon(&"persim_berry"), _mon(&"", [&"confuse_ray"], &""))
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var told := _turn(battle)
	var banner := told.find("ability 0 cheek_pouch")
	assert_int(banner).is_greater(told.find("wg.battle.snapped_out"))
	assert_int(told.find("wg.battle.snapped_out")).is_greater(-1)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + own.max_hp / 3)


func test_through_pluck_it_heals_once_after_the_berry() -> void:
	var battle := _battle(_mon(&"", [&"pluck"]), _mon(&"oran_berry", [&"splash"], &""))
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	var told := _turn(battle)
	assert_int(told.count("ability 0 cheek_pouch")).is_equal(1)
	var banner := told.find("ability 0 cheek_pouch")
	assert_array(told.slice(banner - 1, banner + 2)).is_equal(
		["wg.battle.restored_with_item", "ability 0 cheek_pouch", "wg.battle.hp_restored"]
	)
	@warning_ignore("integer_division")
	assert_int(own.hp).is_equal(1 + 10 + own.max_hp / 3)


func test_a_berry_with_no_use_is_not_eaten_for_it() -> void:
	var battle := _battle(_mon(&"", [&"pluck"]), _mon(&"razz_berry", [&"splash"], &""))
	battle.sides[0][0].hp = 1
	var told := _turn(battle)
	assert_array(told).contains(["wg.battle.ate_berry"])
	assert_array(told).not_contains(["ability 0 cheek_pouch"])
	assert_int(battle.sides[0][0].hp).is_equal(1)


func test_under_heal_block_nothing_not_even_its_banner() -> void:
	var battle := _leppa()
	var own: WgBattler = battle.sides[0][0]
	own.hp = 1
	own.add_effect(HealBlock.new())
	var told := _turn(battle)
	assert_array(told).contains(["wg.battle.berry_pp"])
	assert_array(told).not_contains(["ability 0 cheek_pouch", "wg.battle.heal_prevented"])
	assert_int(own.hp).is_equal(1)


func test_at_full_hp_its_banner_then_its_hp_is_full() -> void:
	var told := _turn(_leppa())
	var banner := told.find("ability 0 cheek_pouch")
	assert_int(banner).is_greater(-1)
	assert_str(told[banner + 1]).is_equal("wg.battle.hp_full")


func test_another_ability_or_the_bag_s_berry_heals_nothing_more() -> void:
	var battle := _leppa(&"")
	battle.sides[0][0].hp = 1
	assert_array(_turn(battle)).not_contains(["ability 0 cheek_pouch"])
	assert_int(battle.sides[0][0].hp).is_equal(1)
	_world.bag.add(&"oran_berry", 1)
	battle = _battle(_mon(), _mon())
	battle.sides[0][0].hp = 1
	var told := _turn(battle, WgBattleChoice.use_item(&"oran_berry", 0))
	assert_array(told).contains(["wg.battle.hp_restored"])
	assert_array(told).not_contains(["ability 0 cheek_pouch"])
	assert_int(battle.sides[0][0].hp).is_equal(11)
