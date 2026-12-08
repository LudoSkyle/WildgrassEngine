extends GdUnitTestSuite

# The held items of the turn (feature 33, step 6fc): Quick Claw
# (`on_speed_bypass_check`), Big Root (`on_pre_drain`), White Herb, Persim
# Berry, a Mega Stone kept by its own species.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Items := preload("res://addons/wildgrass/battle/battle_items.gd")
const BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"quick_claw", &"big_root", &"white_herb", &"plainite", &"leftovers"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)
	var berry := WgItem.new()
	berry.id = &"persim_berry"
	berry.name = "Persim Berry"
	berry.kind = &"heal"
	berry.data = {"berry": true, "statuses": [&"confusion"]}
	_world.items.register(berry)


func after_test() -> void:
	_world.cleanup()


## A Pokémon with `ability`, knowing `moves`, holding `item`.
func _mon(item := &"", moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A battle, no critical hit, the damage's random factor at 100; started.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.events.clear()
	return battle


## A turn, the player's choice made: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("item 0 white_herb").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
	return found


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- Quick Claw --------------------------------------------------------------------


func test_quick_claw_lets_its_holder_go_first_two_times_in_ten() -> void:
	var battle := _battle([_mon(&"quick_claw")], [_mon()])
	var own := _own(battle)
	var claw := BattleField.item_of(battle, own)
	var edges := {}
	for draw in 3000:
		if edges.size() == 2:
			break
		var probe := RandomNumberGenerator.new()
		probe.seed = battle.random.seed
		probe.state = battle.random.state
		var drawn := probe.randi_range(0, 99)
		if drawn in [19, 20]:
			edges[drawn] = true
		var said := claw.on_speed_bypass_check(battle, own, _move(&"splash"))
		assert_int(said.size()).is_equal(1 if drawn < 20 else 0)
	assert_int(edges.size()).is_equal(2)
	var state := battle.random.state
	assert_array(claw.on_speed_bypass_check(battle, _foe(battle), _move(&"splash"))).is_empty()
	assert_int(battle.random.state).is_equal(state)


func test_quick_claw_s_holder_acts_first_in_its_priority_its_words_just_before() -> void:
	var battle := _battle([_mon(&"quick_claw", [&"splash"])], [_mon(&"", [&"splash"])])
	_foe(battle).stages[&"speed"] = 2
	var seen := {}
	for left in 60:
		if seen.size() == 2:
			break
		var told := _told(_turn(battle))
		var first := told.find("wg.battle.quick_claw")
		var own_used := told.find("wg.battle.used")
		var foe_used := told.find("wg.battle.used.wild")
		seen[first >= 0] = true
		if first >= 0:
			assert_int(first).is_equal(own_used - 1)
			assert_int(own_used).is_less(foe_used)
		else:
			assert_int(foe_used).is_less(own_used)
	assert_int(seen.size()).is_equal(2)


func test_quick_claw_goes_not_above_a_higher_priority() -> void:
	var battle := _battle([_mon(&"quick_claw", [&"splash"])], [_mon(&"", [&"quick_attack"])])
	for left in 8:
		var told := _told(_turn(battle))
		if _own(battle).hp <= _own(battle).max_hp / 3:
			_own(battle).hp = _own(battle).max_hp
		assert_int(told.find("wg.battle.used.wild")).is_less(told.find("wg.battle.used"))


# --- Big Root ------------------------------------------------------------------------


func test_big_root_gives_back_more_of_its_holder_s_drain() -> void:
	var gains: Array[int] = []
	var dealt: Array[int] = []
	for item: StringName in [&"", &"big_root"]:
		var battle := _battle([_mon(item, [&"giga_drain"])], [_mon()])
		_own(battle).stages[&"speed"] = 1
		_own(battle).hp = 1
		var foe_hp := _foe(battle).hp
		_turn(battle)
		gains.append(_own(battle).hp - 1)
		dealt.append(foe_hp - _foe(battle).hp)
	assert_int(dealt[1]).is_equal(dealt[0])
	assert_int(gains[0]).is_equal(dealt[0] / 2)
	assert_int(gains[1]).is_equal(floori(dealt[0] * 1.3 / 2))


func test_a_drain_draws_nothing_on_a_speed_tie() -> void:
	var battle := _battle([_mon(&"big_root")], [_mon()])
	_own(battle).hp = 1
	var state := battle.random.state
	BattleHealth.drain(battle, _own(battle), _foe(battle), 20, 2.0, _move(&"giga_drain"))
	assert_int(battle.random.state).is_equal(state)
	assert_int(_own(battle).hp).is_equal(1 + 13)


func test_big_root_strengthens_only_its_holder_s_move() -> void:
	var battle := _battle([_mon(&"big_root")], [_mon()])
	var root := BattleField.item_of(battle, _own(battle))
	var drain := _move(&"giga_drain")
	assert_float(root.on_pre_drain(battle, _own(battle), _foe(battle), drain)).is_equal(1.3)
	assert_float(root.on_pre_drain(battle, _foe(battle), _own(battle), drain)).is_equal(1.0)
	assert_float(root.on_pre_drain(battle, _own(battle), _foe(battle), null)).is_equal(1.0)


# --- White Herb ----------------------------------------------------------------------


func test_white_herb_restores_the_lowered_stages_after_the_action() -> void:
	var battle := _battle([_mon(&"white_herb")], [_mon(&"", [&"growl"])])
	var own := _own(battle)
	own.stages[&"speed"] = 1
	own.stages[&"defense"] = 2
	var told := _told(_turn(battle))
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_int(own.stages[&"defense"]).is_equal(2)
	assert_str(own.held_item).is_equal("")
	var herb := told.find("item 0 white_herb")
	assert_int(herb).is_greater(told.find("wg.battle.used.wild"))
	assert_str(told[herb + 1]).is_equal("wg.battle.white_herb")


func test_white_herb_restores_an_intimidate_s_drop_as_it_enters() -> void:
	for herb_first: bool in [true, false]:
		var battle := _world.battle([_mon(&"white_herb")], [_mon(&"", [&"splash"], &"intimidate")])
		battle.sides[0 if herb_first else 1][0].stages[&"speed"] = 1
		var told := _told(battle.start())
		var own := _own(battle)
		assert_int(own.stages[&"attack"]).is_equal(0)
		assert_str(own.held_item).is_equal("")
		assert_int(told.find("item 0 white_herb")).is_greater(told.find("ability 1 intimidate"))


func test_white_herb_waits_for_a_lowered_stage_and_its_holder_standing() -> void:
	var battle := _battle([_mon(&"white_herb")], [_mon()])
	var own := _own(battle)
	var herb := BattleField.item_of(battle, own)
	own.stages[&"attack"] = 2
	herb.on_post_action_event(battle)
	own.stages[&"attack"] = -1
	own.hp = 0
	herb.on_post_action_event(battle)
	own.hp = own.max_hp
	own.position = -1
	herb.on_post_action_event(battle)
	assert_array(battle.events).is_empty()
	assert_str(own.held_item).is_equal("white_herb")


# --- Persim Berry ----------------------------------------------------------------------


func test_persim_berry_cures_its_holder_s_confusion_as_it_comes() -> void:
	var battle := _battle([_mon(&"persim_berry")], [_mon(&"", [&"confuse_ray"])])
	var told := _told(_turn(battle))
	var own := _own(battle)
	assert_object(own.effect(&"confusion")).is_null()
	assert_str(own.held_item).is_equal("")
	assert_str(own.kept_item).is_equal("")
	var confused := told.find("wg.battle.confused")
	assert_array(told.slice(confused, confused + 2)).is_equal(
		["wg.battle.confused", "wg.battle.snapped_out"]
	)


func test_persim_berry_keeps_for_another_status_or_another_battler() -> void:
	var battle := _battle([_mon(&"persim_berry")], [_mon()])
	var own := _own(battle)
	var berry := BattleField.item_of(battle, own)
	berry.on_post_status_change(battle, &"poison", own, null, null)
	berry.on_post_status_change(battle, &"confusion", _foe(battle), null, null)
	own.hp = 0
	berry.on_post_status_change(battle, &"confusion", own, null, null)
	assert_str(own.held_item).is_equal("persim_berry")
	assert_array(battle.events).is_empty()


# --- A Mega Stone ----------------------------------------------------------------------


func test_a_mega_stone_never_leaves_its_own_species() -> void:
	var battle := _battle([_mon(&"", [&"thief"])], [_mon(&"plainite")])
	var foe := _foe(battle)
	foe.form_data().evolutions.append(
		{"species": &"plainmon", "conditions": [{"type": "mega", "value": "plainite"}]}
	)
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_false()
	foe.held_item = &"leftovers"
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_true()
	foe.held_item = &"plainite"
	foe.form_data().evolutions.clear()
	foe.form_data().evolutions.append(
		{"species": &"plainmon", "conditions": [{"type": "held_item", "value": "plainite"}]}
	)
	assert_bool(Items.can_lose(battle, foe, _own(battle))).is_true()
