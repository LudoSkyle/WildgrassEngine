extends GdUnitTestSuite

# Download, Forewarn and Pressure (design 41, batch 41): what the holder
# does as it comes in, and Pressure's PP.

const World := preload("res://tests/support/battle_world.gd")
const Presence := preload("res://addons/wildgrass/battle/abilities/presence.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(ability := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability})


## A wild battle, `double` two on each side, its draws seeded from `seed`,
## started; its start's events kept in `battle.events`.
func _battle(own: Array, foe: Array, double := false, seed := 1) -> WgBattle:
	var battle := _world.battle(own, foe, seed, &"wild")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.events.append_array(battle.start())
	return battle


## The messages' keys and the banners ("ability pressure").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
	return found


## The player's second Pokémon switched in: the switch's events.
func _switch_in(battle: WgBattle) -> Array[String]:
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
	events.append_array(battle.play_turn())
	return _told(events)


## The player's Pokémon on the field.
static func _own_on_field(battle: WgBattle) -> WgBattler:
	for battler: WgBattler in battle.sides[0]:
		if battler.on_field():
			return battler
	return null


## The message event of `key` in `events`.
static func _said(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.kind == &"message" and event.key == key:
			return event
	return null


# --- Pressure --------------------------------------------------------------------------


func test_pressure_shows_its_banner_and_words_as_its_holder_comes_in() -> void:
	var battle := _battle([_mon(&"pressure")], [_mon()])
	var said := _told(battle.events)
	var banner := said.find("ability pressure")
	assert_int(banner).is_greater(-1)
	assert_array(said.slice(banner, banner + 2)).contains_exactly(
		["ability pressure", "wg.battle.pressure"]
	)
	var wild := _battle([_mon()], [_mon(&"pressure")])
	assert_array(_told(wild.events)).contains(["wg.battle.pressure.wild"])


func test_pressure_says_nothing_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"pressure"), _mon()], [_mon()])
	var said := _switch_in(battle)
	assert_array(said).not_contains(["ability pressure", "wg.battle.pressure"])


func test_pressure_makes_a_foe_s_move_cost_2_pp() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"pressure", [&"tackle"])])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	var own_pp := own.moves[0].pp
	var foe_pp := foe.moves[0].pp
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(own_pp - own.moves[0].pp).is_equal(2)
	assert_int(foe_pp - foe.moves[0].pp).is_equal(1)


func test_pressure_counts_only_a_foe_standing_on_the_field() -> void:
	var battle := _battle([_mon()], [_mon(&"pressure")])
	var own: WgBattler = battle.sides[0][0]
	var foe: WgBattler = battle.sides[1][0]
	assert_int(Presence.pp_cost(battle, own)).is_equal(2)
	assert_int(Presence.pp_cost(battle, foe)).is_equal(1)
	foe.hp = 0
	assert_int(Presence.pp_cost(battle, own)).is_equal(1)


func test_a_last_pp_spent_under_pressure_leaves_none() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"pressure")])
	var own: WgBattler = battle.sides[0][0]
	own.moves[0].pp = 1
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(own.moves[0].pp).is_equal(0)


# --- Download --------------------------------------------------------------------------


func test_download_raises_attack_against_the_lower_defense() -> void:
	var battle := _battle([_mon(), _mon(&"download")], [_mon()])
	var foe: WgBattler = battle.sides[1][0]
	foe.stages[&"defense"] = -1
	var said := _switch_in(battle)
	var holder := _own_on_field(battle)
	assert_bool(holder.ability == &"download").is_true()
	assert_array(said).contains(["ability download", "wg.battle.stat.attack.rose"])
	assert_int(holder.stages.get(&"attack", 0)).is_equal(1)
	assert_int(holder.stages.get(&"special_attack", 0)).is_equal(0)


func test_download_raises_special_attack_otherwise() -> void:
	for defense: int in [0, 1]:
		var battle := _battle([_mon(), _mon(&"download")], [_mon()])
		battle.sides[1][0].stages[&"defense"] = defense
		_switch_in(battle)
		var holder := _own_on_field(battle)
		assert_int(holder.stages.get(&"special_attack", 0)).is_equal(1)
		assert_int(holder.stages.get(&"attack", 0)).is_equal(0)


# --- Forewarn --------------------------------------------------------------------------


func test_forewarn_names_the_foe_s_strongest_move() -> void:
	var battle := _battle(
		[_mon(&"forewarn")], [_mon(&"", [&"tackle", &"double_edge", &"water_gun"])]
	)
	var said := _told(battle.events)
	var banner := said.find("ability forewarn")
	assert_int(banner).is_greater(-1)
	assert_array(said.slice(banner, banner + 2)).contains_exactly(
		["ability forewarn", "wg.battle.forewarn.wild"]
	)
	var words := _said(battle.events, "wg.battle.forewarn.wild")
	assert_str(str(words.values["move"])).is_equal(_world.moves.find(&"double_edge").name)
	assert_str(str(words.values["pokemon"])).is_equal((battle.sides[1][0] as WgBattler).name())


func test_forewarn_says_nothing_against_moves_of_no_power() -> void:
	var battle := _battle([_mon(&"forewarn")], [_mon(&"", [&"splash", &"thunder_wave"])])
	var said := _told(battle.events)
	assert_array(said).not_contains(["ability forewarn"])
	assert_array(said).not_contains(["wg.battle.forewarn.wild"])


func test_a_foe_s_forewarn_names_the_player_s_move() -> void:
	var battle := _battle([_mon(&"", [&"water_gun"])], [_mon(&"forewarn")])
	var said := _told(battle.events)
	assert_array(said).contains(["ability forewarn", "wg.battle.forewarn"])


func test_forewarn_names_the_strongest_move_whatever_the_draw() -> void:
	for seed in 12:
		var holder := _world.make(&"flamon", [&"splash"], 50, {"ability": &"forewarn"})
		var battle := _battle(
			[holder], [_mon(&"", [&"tackle", &"double_edge", &"water_gun"])], false, seed
		)
		var words := _said(battle.events, "wg.battle.forewarn.wild")
		assert_str(str(words.values["move"])).is_equal(_world.moves.find(&"double_edge").name)
		assert_str(str(words.values["pokemon"])).is_equal((battle.sides[1][0] as WgBattler).name())


func test_forewarn_names_the_foe_of_the_strongest_move_in_a_double() -> void:
	for seed in 12:
		var weak := _world.make(&"aquamon", [&"tackle"], 50)
		var strong := _world.make(&"leafmon", [&"double_edge"], 50)
		var battle := _battle([_mon(&"forewarn"), _mon()], [weak, strong], true, seed)
		var words := _said(battle.events, "wg.battle.forewarn.wild")
		assert_str(str(words.values["move"])).is_equal(_world.moves.find(&"double_edge").name)
		assert_str(str(words.values["pokemon"])).is_equal((battle.sides[1][1] as WgBattler).name())
