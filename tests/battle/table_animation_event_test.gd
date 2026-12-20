extends GdUnitTestSuite

# The animations of the tables (feature 47, PR 3): a status given or felt,
# a stat changed, a weather, a terrain and the effects' own, each an
# `animation` event naming its table, written where the reference plays it.

const World := preload("res://tests/support/battle_world.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const Terrain := preload("res://addons/wildgrass/battle/effects/terrain.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## A started battle, the player's Pokémon faster; the moves always hit,
## never a critical hit.
func _battle(own: Array, foe: Array) -> WgBattle:
	_world.moves.find(&"thunder_wave").accuracy = 0
	var battle := _world.battle([_world.make(&"plainmon", own)], [_world.make(&"plainmon", foe)])
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	return battle


## Two Pokémon that do nothing.
func _quiet() -> WgBattle:
	return _battle([&"splash"], [&"splash"])


func _turn(battle: WgBattle, slot := 0) -> Array[WgBattleEvent]:
	battle.events.clear()
	var events := battle.choose(WgBattleChoice.use(slot))
	events.append_array(battle.play_turn())
	return events


## Each animation event of a table: `[table, what, battler]`.
static func _rows(events: Array[WgBattleEvent]) -> Array:
	var found := []
	for event in events:
		if event.kind == &"animation" and event.values.has("table"):
			found.append([event.values["table"], event.what, event.battler])
	return found


## Where the first event of a table is, -1 if none.
static func _row_at(events: Array[WgBattleEvent]) -> int:
	for at in events.size():
		if events[at].kind == &"animation" and events[at].values.has("table"):
			return at
	return -1


## Where the first message of `key` is, -1 if none.
static func _said_at(events: Array[WgBattleEvent], key: String) -> int:
	for at in events.size():
		if events[at].kind == &"message" and events[at].key == key:
			return at
	return -1


static func _kind_at(events: Array[WgBattleEvent], kind: StringName, battler: WgBattler) -> int:
	for at in events.size():
		if events[at].kind == kind and events[at].battler == battler:
			return at
	return -1


# --- Statuses ------------------------------------------------------------------------


func test_a_status_given_plays_its_row_after_its_event_and_before_its_words() -> void:
	var battle := _battle([&"thunder_wave"], [&"splash"])
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	var rows := _rows(events)
	assert_array(rows.slice(0, 1)).is_equal([[&"statuses", &"paralysis", foe]])
	var shown := _row_at(events)
	assert_int(shown).is_greater(_kind_at(events, &"status", foe))
	assert_int(shown).is_less(_said_at(events, "wg.battle.status.paralysis.wild"))


func test_a_status_refused_plays_nothing() -> void:
	var battle := _battle([&"thunder_wave"], [&"splash"])
	battle.sides[1][0].status = &"burn"
	assert_array(_rows(_turn(battle))).is_empty()


func test_confusion_plays_as_given_and_each_turn_but_its_last() -> void:
	var battle := _quiet()
	battle.config.confusion_chance = 0
	battle.config.confusion_min = 2
	battle.config.confusion_max = 2
	var own: WgBattler = battle.sides[0][0]
	battle.events.clear()
	BattleStatuses.give_status(battle, own, &"confusion")
	assert_array(_rows(battle.events)).is_equal([[&"statuses", &"confusion", own]])
	assert_int(_row_at(battle.events)).is_less(_said_at(battle.events, "wg.battle.confused"))
	var events := _turn(battle)
	assert_array(_rows(events)).contains([[&"statuses", &"confusion", own]])
	assert_int(_row_at(events)).is_less(_said_at(events, "wg.battle.is_confused"))
	# Its last: snapped out, nothing played.
	events = _turn(battle)
	assert_int(_said_at(events, "wg.battle.snapped_out")).is_greater(-1)
	assert_array(_rows(events)).not_contains([[&"statuses", &"confusion", own]])


func test_poison_and_burn_play_between_their_words_and_their_damage() -> void:
	for status: StringName in [&"poison", &"toxic", &"burn"]:
		var battle := _quiet()
		var foe: WgBattler = battle.sides[1][0]
		BattleStatuses.give_status(battle, foe, status)
		var events := _turn(battle)
		var key := "wg.battle.hurt_by_%s.wild" % ("burn" if status == &"burn" else "poison")
		var said := _said_at(events, key)
		assert_int(said).is_greater(-1)
		assert_str(String(events[said + 1].kind)).is_equal("animation")
		assert_str(String(events[said + 1].what)).is_equal(String(status))
		assert_object(events[said + 1].battler).is_same(foe)
		assert_int(_kind_at(events.slice(said), &"hp", foe)).is_equal(2)


func test_paralysis_plays_only_once_it_stops_its_holder() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	battle.config.paralysis_chance = 0
	BattleStatuses.give_status(battle, own, &"paralysis")
	assert_array(_rows(_turn(battle))).not_contains([[&"statuses", &"paralysis", own]])
	battle.cure(own)
	battle.config.paralysis_chance = 100
	BattleStatuses.give_status(battle, own, &"paralysis")
	var events := _turn(battle)
	assert_array(_rows(events)).contains([[&"statuses", &"paralysis", own]])
	assert_int(_row_at(events)).is_equal(_said_at(events, "wg.battle.fully_paralyzed") - 1)


func test_sleep_plays_while_it_lasts_and_not_once_it_wakes() -> void:
	var battle := _quiet()
	battle.config.sleep_min = 2
	battle.config.sleep_max = 2
	var own: WgBattler = battle.sides[0][0]
	BattleStatuses.give_status(battle, own, &"sleep")
	var events := _turn(battle)
	assert_array(_rows(events)).contains([[&"statuses", &"sleep", own]])
	assert_int(_row_at(events)).is_equal(_said_at(events, "wg.battle.fast_asleep") - 1)
	events = _turn(battle)
	assert_int(_said_at(events, "wg.battle.woke_up")).is_greater(-1)
	assert_array(_rows(events)).not_contains([[&"statuses", &"sleep", own]])


func test_freeze_plays_while_it_lasts_and_not_once_it_thaws() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	battle.config.thaw_chance = 0
	BattleStatuses.give_status(battle, own, &"freeze")
	var events := _turn(battle)
	assert_array(_rows(events)).contains([[&"statuses", &"freeze", own]])
	assert_int(_row_at(events)).is_equal(_said_at(events, "wg.battle.frozen") - 1)
	battle.cure(own)
	battle.config.thaw_chance = 100
	BattleStatuses.give_status(battle, own, &"freeze")
	assert_array(_rows(_turn(battle))).not_contains([[&"statuses", &"freeze", own]])


func test_attract_plays_as_it_falls_in_love() -> void:
	var lover := _world.make(&"plainmon", [&"attract"])
	lover.gender = WgPokemon.Gender.MALE
	var loved := _world.make(&"plainmon", [&"splash"])
	loved.gender = WgPokemon.Gender.FEMALE
	var battle := _world.battle([lover], [loved])
	battle.start()
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(_rows(events)).is_equal([[&"statuses", &"attract", foe]])
	assert_int(_row_at(events)).is_equal(_said_at(events, "wg.battle.attract.fell.wild") - 1)


func test_a_doll_hides_a_status_s_row_but_not_a_stat_s() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	own.add_effect(Substitute.new(battle, own))
	battle.events.clear()
	BattleStatuses.give_status(battle, own, &"poison")
	BattleStatuses.change_stage(battle, own, &"attack", 1)
	assert_array(_rows(battle.events)).is_equal([[&"stats", &"rise", own]])


func test_a_pokemon_out_of_reach_plays_none() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	own.hidden = true
	battle.events.clear()
	BattleStatuses.give_status(battle, own, &"poison")
	BattleStatuses.change_stage(battle, own, &"attack", 1)
	assert_array(_rows(battle.events)).is_empty()


# --- Stats ---------------------------------------------------------------------------


func test_a_stat_changed_plays_once_whatever_its_stages_after_its_event() -> void:
	var battle := _battle([&"swords_dance"], [&"growl"])
	var own: WgBattler = battle.sides[0][0]
	var events := _turn(battle)
	assert_array(_rows(events)).is_equal([[&"stats", &"rise", own], [&"stats", &"fall", own]])
	var shown := _row_at(events)
	assert_int(shown).is_equal(_kind_at(events, &"stat", own) + 1)


func test_a_stat_out_of_reach_plays_nothing() -> void:
	var battle := _quiet()
	var own: WgBattler = battle.sides[0][0]
	own.stages[&"attack"] = WgBattler.MOST_STAGE
	battle.events.clear()
	BattleStatuses.change_stage(battle, own, &"attack", 2)
	assert_array(_rows(battle.events)).is_empty()


# --- Effects, weathers and terrains --------------------------------------------------


func test_a_flinch_plays_before_its_words() -> void:
	var battle := _battle([&"fake_out"], [&"tackle"])
	var foe: WgBattler = battle.sides[1][0]
	var events := _turn(battle)
	assert_array(_rows(events)).contains([[&"effects", &"flinch", foe]])
	var at := _said_at(events, "wg.battle.flinched.wild")
	assert_object(events[at - 1].battler).is_same(foe)
	assert_str(String(events[at - 1].what)).is_equal("flinch")


func test_a_weather_plays_as_it_starts_and_at_each_end_of_turn() -> void:
	var battle := _quiet()
	battle.events.clear()
	Weather.start(battle, &"rain", null)
	assert_array(_rows(battle.events)).is_equal([[&"weathers", &"rain", null]])
	assert_int(_row_at(battle.events)).is_less(_said_at(battle.events, "wg.battle.rain"))
	assert_array(_rows(_turn(battle))).is_equal([[&"weathers", &"rain", null]])


func test_a_raging_weather_plays_before_its_words_even_when_not_felt() -> void:
	var battle := _quiet()
	Weather.start(battle, &"sandstorm", null)
	var events := _turn(battle)
	assert_int(_row_at(events)).is_less(_said_at(events, "wg.battle.sandstorm.raging"))
	assert_int(_row_at(events)).is_greater(-1)
	# Under Cloud Nine it still plays, as the reference's, its words gone.
	(battle.weather as Weather).felt = false
	battle.events.clear()
	battle.weather.on_end_turn_event(battle)
	assert_array(_rows(battle.events)).is_equal([[&"weathers", &"sandstorm", null]])
	assert_int(_said_at(battle.events, "wg.battle.sandstorm.raging")).is_equal(-1)


func test_a_weather_s_last_turn_plays_nothing() -> void:
	var battle := _quiet()
	Weather.start(battle, &"rain", null)
	(battle.weather as Weather).turns = 1
	var events := _turn(battle)
	assert_int(_said_at(events, "wg.battle.rain.ended")).is_greater(-1)
	assert_array(_rows(events)).is_empty()


func test_strong_winds_play_their_effect_on_the_first_pokemon_fighting() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"], 50, {"ability": &"delta_stream"})],
		[_world.make(&"plainmon", [&"splash"])]
	)
	battle.start()
	var first: WgBattler = battle.fighting()[0]
	assert_array(_rows(_turn(battle))).is_equal([[&"effects", &"strong_winds", first]])


func test_a_terrain_plays_as_it_starts() -> void:
	var battle := _quiet()
	battle.events.clear()
	Terrain.start(battle, &"grassy_terrain", null)
	assert_array(_rows(battle.events)).is_equal([[&"terrains", &"grassy_terrain", null]])
	assert_int(_row_at(battle.events)).is_less(_said_at(battle.events, "wg.battle.grassy_terrain"))


func test_a_terrain_ending_plays_none_but_in_place_of_another() -> void:
	var battle := _quiet()
	Terrain.start(battle, &"grassy_terrain", null)
	battle.events.clear()
	Terrain.start(battle, &"misty_terrain", null)
	assert_array(_rows(battle.events)).is_equal([[&"terrains", &"misty_terrain", null]])
	(battle.terrain as Terrain).turns = 1
	var events := _turn(battle)
	assert_array(_rows(events)).is_equal([[&"terrains", &"none", null]])
	assert_int(_row_at(events)).is_greater(_said_at(events, "wg.battle.misty_terrain.ended"))
