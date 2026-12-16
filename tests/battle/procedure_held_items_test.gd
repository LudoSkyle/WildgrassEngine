extends GdUnitTestSuite

# Moves on held items (feature 33, step 5f): Thief and Covet, Trick and
# Switcheroo, Pluck and Bug Bite.

const World := preload("res://tests/support/battle_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for made: Array in [
		[&"leftovers", &"", {}],
		[&"letter", &"", {}],
		[&"rocky_helmet", &"", {}],
		[&"oran_berry", &"heal", {"berry": {}, "hp": 10}],
		[&"leppa_berry", &"pp", {"berry": {}, "pp": 10}],
		[&"liechi_berry", &"stat_boost", {"berry": {}, "stat": "attack", "count": 1}],
		[&"master_ball", &"ball", {"catch_rate": 255.0, "always": true}],
	]:
		var item := WgItem.new()
		item.id = made[0]
		item.kind = made[1]
		item.name = String(made[0]).capitalize()
		item.battle_usable = true
		item.data = made[2]
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A plainmon knowing `moves`, holding `item`.
func _mon(moves: Array, item := &"", level := 50) -> WgPokemon:
	var pokemon := _world.make(&"plainmon", moves, level)
	pokemon.held_item = item
	return pokemon


## A started battle, no critical hit, the damage's random factor at 100,
## the player's Pokémon faster.
func _battle(own: WgPokemon, foe: WgPokemon, kind := &"wild") -> WgBattle:
	var battle := _world.battle([own], [foe], 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 6
	return battle


## A turn, the player's first move chosen: its events.
func _turn(battle: WgBattle) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	return events


## The first event said with a key beginning with `key`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key.begins_with(key):
			return event
	return null


# --- Thief ------------------------------------------------------------------


func test_thief_on_a_wild_pokemon_keeps_its_item_for_good() -> void:
	var own := _mon([&"thief"])
	var foe := _mon([&"growl"], &"leftovers")
	var battle := _battle(own, foe)
	var said := _said(_turn(battle), "wg.battle.stole")
	assert_str(said.key).is_equal("wg.battle.stole")
	assert_dict(said.values).is_equal(
		{"pokemon": "Plainmon", "target": "Plainmon", "item": "Leftovers"}
	)
	assert_str(String(battle.sides[0][0].held_item)).is_equal("leftovers")
	assert_str(String(battle.sides[1][0].held_item)).is_empty()
	# Caught, the wild one holds nothing.
	(battle.sides[1][0] as WgBattler).pokemon.form_data().catch_rate = 45
	_world.bag.add(&"master_ball", 1)
	battle.choose(WgBattleChoice.use_item(&"master_ball"))
	assert_str(String(battle.result)).is_equal("caught")
	assert_str(String((battle.sides[1][0] as WgBattler).pokemon.held_item)).is_empty()
	assert_str(String(own.held_item)).is_equal("leftovers")


func test_thief_on_a_trainer_s_pokemon_gives_it_back_after() -> void:
	var own := _mon([&"thief"])
	var battle := _battle(own, _mon([&"growl"], &"leftovers"), &"trainer")
	assert_str(_said(_turn(battle), "wg.battle.stole").key).is_equal("wg.battle.stole.from_foe")
	assert_str(String(battle.sides[0][0].held_item)).is_equal("leftovers")
	battle.write_back_party()
	assert_str(String(own.held_item)).is_empty()


func test_a_foe_s_thief_gives_the_player_s_item_back_after() -> void:
	for kind: StringName in [&"wild", &"trainer"]:
		var own := _mon([&"growl"], &"leftovers")
		var battle := _battle(own, _mon([&"thief"]), kind)
		var said := _said(_turn(battle), "wg.battle.stole")
		assert_str(said.key).is_equal("wg.battle.stole." + ("wild" if kind == &"wild" else "foe"))
		assert_str(String(battle.sides[1][0].held_item)).is_equal("leftovers")
		assert_str(String(battle.sides[0][0].held_item)).is_empty()
		battle.write_back_party()
		assert_str(String(own.held_item)).is_equal("leftovers")


func test_thief_takes_nothing_held_already_or_from_nothing() -> void:
	var battle := _battle(_mon([&"thief"], &"letter"), _mon([&"growl"], &"leftovers"))
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_null()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("leftovers")
	battle = _battle(_mon([&"thief"]), _mon([&"growl"]))
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_null()


func test_thief_takes_nothing_from_one_knocked_out() -> void:
	var battle := _battle(_mon([&"thief"]), _mon([&"growl"], &"leftovers", 5))
	battle.sides[1][0].hp = 1
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_null()
	assert_str(String(battle.sides[0][0].held_item)).is_empty()


func test_thief_s_user_knocked_out_by_a_rocky_helmet_takes_nothing() -> void:
	var battle := _battle(_mon([&"thief"]), _mon([&"growl"], &"rocky_helmet"))
	var user: WgBattler = battle.sides[0][0]
	user.hp = 1
	var events := _turn(battle)
	assert_bool(user.is_alive()).is_false()
	assert_object(_said(events, "wg.battle.stole")).is_null()
	assert_str(String(user.held_item)).is_empty()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("rocky_helmet")
	# Standing after the helmet's blow, it takes the helmet.
	battle = _battle(_mon([&"thief"]), _mon([&"growl"], &"rocky_helmet"))
	events = _turn(battle)
	assert_object(_said(events, "wg.battle.stole")).is_not_null()
	assert_str(String(battle.sides[0][0].held_item)).is_equal("rocky_helmet")


func test_thief_takes_nothing_held_for_good() -> void:
	var battle := _battle(_mon([&"thief"]), _mon([&"growl"], &"letter"))
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_null()
	# Its species' own.
	battle = _battle(_mon([&"thief"]), _mon([&"growl"], &"leftovers"))
	battle.config.held_by_species = {"plainmon": ["leftovers"]}
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_null()
	battle.config.held_by_species = {"mudmon": ["leftovers"]}
	assert_object(_said(_turn(battle), "wg.battle.stole")).is_not_null()


# --- Trick ------------------------------------------------------------------


func test_trick_swaps_the_items_both_back_after() -> void:
	var own := _mon([&"trick"], &"oran_berry")
	var foe := _mon([&"growl"], &"leftovers")
	var battle := _battle(own, foe)
	var events := _turn(battle)
	var keys := World.keys(events)
	var switched := keys.find("wg.battle.switched_items")
	assert_int(switched).is_greater(-1)
	assert_int(keys.find("wg.battle.obtained")).is_equal(switched + 1)
	assert_dict(_said(events, "wg.battle.obtained").values).is_equal(
		{"pokemon": "Plainmon", "item": "Leftovers"}
	)
	assert_str(String(battle.sides[0][0].held_item)).is_equal("leftovers")
	assert_str(String(battle.sides[1][0].held_item)).is_equal("oran_berry")
	battle.write_back_party()
	assert_str(String(own.held_item)).is_equal("oran_berry")


func test_trick_with_one_item_gives_or_takes_it() -> void:
	var battle := _battle(_mon([&"trick"], &"leftovers"), _mon([&"growl"]))
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.switched_items"])
	assert_array(keys).not_contains(["wg.battle.obtained"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("leftovers")
	# The foe's: said its way.
	battle = _battle(_mon([&"growl"], &"leftovers"), _mon([&"trick"]))
	keys = World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.switched_items.wild", "wg.battle.obtained.wild"])
	assert_str(String(battle.sides[1][0].held_item)).is_equal("leftovers")


func test_trick_fails_with_no_item_or_one_held_for_good() -> void:
	for items: Array in [[&"", &""], [&"letter", &"leftovers"], [&"leftovers", &"letter"]]:
		var battle := _battle(_mon([&"trick"], items[0]), _mon([&"growl"], items[1]))
		var keys := World.keys(_turn(battle))
		assert_array(keys).contains(["wg.battle.failed"])
		assert_array(keys).not_contains(["wg.battle.switched_items"])
		assert_str(String(battle.sides[0][0].held_item)).is_equal(String(items[0]))
		assert_bool((battle.sides[0][0] as WgBattler).last_used()["success"]).is_false()


# --- Pluck ------------------------------------------------------------------


func test_pluck_eats_the_target_s_berry_for_good() -> void:
	var battle := _battle(_mon([&"pluck"]), _mon([&"growl"], &"oran_berry"), &"trainer")
	var user: WgBattler = battle.sides[0][0]
	user.hp = 20
	var events := _turn(battle)
	assert_dict(_said(events, "wg.battle.ate_berry").values).is_equal(
		{"pokemon": "Plainmon", "item": "Oran Berry"}
	)
	assert_int(user.hp).is_equal(30)
	assert_str(String(battle.sides[1][0].held_item)).is_empty()
	assert_str(String(battle.sides[1][0].kept_item)).is_empty()


func test_a_foe_s_pluck_takes_the_player_s_berry_for_good() -> void:
	var own := _mon([&"splash"], &"liechi_berry")
	var battle := _battle(own, _mon([&"pluck"]))
	var keys := World.keys(_turn(battle))
	assert_array(keys).contains(["wg.battle.ate_berry.wild"])
	assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(1)
	battle.write_back_party()
	assert_str(String(own.held_item)).is_empty()


func test_pluck_eats_no_other_item_nor_one_held_for_good() -> void:
	var battle := _battle(_mon([&"pluck"]), _mon([&"growl"], &"leftovers"))
	assert_object(_said(_turn(battle), "wg.battle.ate_berry")).is_null()
	assert_str(String(battle.sides[1][0].held_item)).is_equal("leftovers")
	battle = _battle(_mon([&"pluck"]), _mon([&"growl"], &"oran_berry"))
	battle.config.held_for_good.append("oran_berry")
	assert_object(_said(_turn(battle), "wg.battle.ate_berry")).is_null()


func test_a_berry_asking_for_a_move_restores_the_plucker_s_move() -> void:
	var battle := _battle(_mon([&"pluck"]), _mon([&"growl"], &"leppa_berry"))
	var user: WgBattler = battle.sides[0][0]
	user.moves[0].max_pp = 30
	user.moves[0].pp = 1
	var keys := World.keys(_turn(battle))
	assert_int(keys.find("wg.battle.berry_pp")).is_greater(keys.find("wg.battle.ate_berry"))
	assert_int(keys.find("wg.battle.ate_berry")).is_greater(-1)
	assert_int(user.moves[0].pp).is_equal(10)
	assert_str(String(battle.sides[1][0].held_item)).is_empty()
