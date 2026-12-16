extends GdUnitTestSuite

# The moves refused (feature 33, step 6fb): `on_move_disabled_check` and
# `move_refusal()`, the Choice items' lock, Assault Vest, Disable, Cursed
# Body; the menu, the AI, the choice and Struggle.

const World := preload("res://tests/support/battle_world.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Disable := preload("res://addons/wildgrass/battle/effects/disable.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"choice_scarf", &"choice_band", &"assault_vest"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)


func after_test() -> void:
	_world.cleanup()


## A Pokémon with `ability`, knowing `moves`, holding `item`.
func _mon(item := &"", moves: Array = [&"splash"], ability := &"") -> WgPokemon:
	return _world.make(&"plainmon", moves, 50, {"ability": ability, "held_item": item})


## A started battle, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe, 1)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.sides[0][0].stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's choice made: its events.
func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[WgBattleEvent]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(choice))
	events.append_array(battle.play_turn())
	return events


## The messages' keys and the banners ("item 0 choice_scarf").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind in [&"item", &"ability"]:
			found.append("%s %d %s" % [event.kind, event.battler.side, event.what])
	return found


## The next draw of `random` from 0 to `most`, leaving it as it is.
static func _next(random: RandomNumberGenerator, most: int) -> int:
	var probe := RandomNumberGenerator.new()
	probe.seed = random.seed
	probe.state = random.state
	return probe.randi_range(0, most)


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


# --- The Choice items ------------------------------------------------------------


func test_a_choice_item_refuses_any_other_move_once_one_was_used() -> void:
	var battle := _battle([_mon(&"choice_scarf", [&"tackle", &"scratch"])], [_mon()])
	assert_array(battle.usable_moves(_own(battle))).is_equal([0, 1])
	_turn(battle)
	assert_array(battle.usable_moves(_own(battle))).is_equal([0])
	var told := _told(battle.choose(WgBattleChoice.use(1)))
	assert_array(told).is_equal(["item 0 choice_scarf", "wg.battle.cannot_use"])
	var said := battle.events
	assert_bool(battle.has_chosen()).is_false()
	assert_array(said).is_empty()
	assert_array(_told(battle.choose(WgBattleChoice.use(0)))).is_empty()
	assert_bool(battle.has_chosen()).is_true()


func test_the_refusal_names_the_move() -> void:
	var battle := _battle([_mon(&"choice_band", [&"tackle", &"scratch"])], [_mon()])
	_turn(battle)
	var words: WgBattleEvent = battle.choose(WgBattleChoice.use(1))[1]
	assert_str(words.key).is_equal("wg.battle.cannot_use")
	assert_dict(words.values).is_equal({"pokemon": _own(battle).name(), "move": "Scratch"})


func test_the_lock_skips_struggle_and_counts_a_move_tried() -> void:
	var battle := _battle([_mon(&"choice_scarf", [&"tackle", &"scratch"])], [_mon()])
	var own := _own(battle)
	own.remember(_move(&"scratch"), 1, false)
	own.remember(battle.struggle(), 1, true)
	assert_array(battle.usable_moves(own)).is_equal([1])


func test_the_lock_ends_as_the_holder_leaves_and_a_move_of_its_entry_turn_counts_not() -> void:
	var battle := _battle(
		[_mon(&"choice_scarf", [&"tackle", &"scratch"]), _mon(&"", [&"tackle"])], [_mon()]
	)
	var own := _own(battle)
	_turn(battle)
	_turn(battle, WgBattleChoice.switch_to(1))
	_turn(battle, WgBattleChoice.switch_to(0))
	assert_array(battle.usable_moves(own)).is_equal([0, 1])
	own.remember(_move(&"scratch"), battle.turn, true)
	assert_array(battle.usable_moves(own)).is_equal([0, 1])


func test_a_locked_holder_with_no_pp_left_struggles() -> void:
	var battle := _battle([_mon(&"choice_band", [&"tackle", &"scratch"])], [_mon()])
	var own := _own(battle)
	_turn(battle)
	own.moves[0].pp = 0
	assert_array(battle.usable_moves(own)).is_empty()
	var told := _told(_turn(battle, WgBattleChoice.use(1)))
	assert_str(own.history.back()["move"].id).is_equal("struggle")
	assert_bool(own.history.back()["success"]).is_true()
	assert_array(told).not_contains(["wg.battle.failed"])


func test_a_choice_item_refuses_only_its_holder() -> void:
	var battle := _battle([_mon(&"", [&"tackle", &"scratch"])], [_mon(&"choice_band")])
	_turn(battle)
	assert_array(battle.usable_moves(_own(battle))).is_equal([0, 1])
	var band := BattleField.item_of(battle, _foe(battle))
	assert_array(band.on_move_disabled_check(battle, _own(battle), _move(&"scratch"))).is_empty()


func test_the_wild_ai_keeps_to_its_locked_move() -> void:
	var battle := _battle([_mon()], [_mon(&"choice_band", [&"tackle", &"scratch"])])
	var foe := _foe(battle)
	foe.remember(_move(&"scratch"), 1, true)
	battle.turn = 1
	for _turn_left in 3:
		var told := _told(_turn(battle))
		assert_array(told).contains(["wg.battle.used.wild"])
		assert_str(foe.history.back()["move"].id).is_equal("scratch")


func test_a_move_used_anyway_fails_after_its_words() -> void:
	var battle := _battle([_mon(&"choice_scarf", [&"trick"])], [_mon(&"", [&"scratch"])])
	var foe := _foe(battle)
	foe.remember(_move(&"tackle"), 1, true)
	battle.turn = 1
	var told := _told(_turn(battle))
	assert_str(foe.held_item).is_equal("choice_scarf")
	var used := told.rfind("wg.battle.used.wild")
	assert_array(told.slice(used, used + 2)).is_equal(["wg.battle.used.wild", "wg.battle.failed"])
	assert_bool(foe.history.back()["success"]).is_false()
	assert_int(foe.moves[0].pp).is_equal(foe.moves[0].max_pp)


func test_the_refusal_draws_nothing_on_a_speed_tie() -> void:
	var battle := _battle([_mon(&"choice_scarf", [&"tackle", &"scratch"])], [_mon()])
	_turn(battle)
	_own(battle).stages[&"speed"] = 0
	var state := battle.random.state
	battle.usable_moves(_own(battle))
	BattleField.move_refusal(battle, _own(battle), _move(&"scratch"))
	assert_int(battle.random.state).is_equal(state)


# --- Assault Vest ------------------------------------------------------------------


func test_assault_vest_refuses_its_holder_s_status_moves() -> void:
	var battle := _battle([_mon(&"assault_vest", [&"growl", &"tackle"])], [_mon()])
	assert_array(battle.usable_moves(_own(battle))).is_equal([1])
	var told := _told(battle.choose(WgBattleChoice.use(0)))
	assert_array(told).is_equal(["item 0 assault_vest", "wg.battle.cannot_use"])
	_turn(battle, WgBattleChoice.use(1))
	assert_array(battle.usable_moves(_own(battle))).is_equal([1])


func test_with_every_move_refused_the_holder_struggles() -> void:
	var battle := _battle([_mon(&"assault_vest", [&"growl"])], [_mon()])
	assert_array(battle.usable_moves(_own(battle))).is_empty()
	_turn(battle)
	assert_str(_own(battle).history.back()["move"].id).is_equal("struggle")


# --- Disable and Cursed Body ---------------------------------------------------------


func test_disable_refuses_its_move_four_turns_then_says_it_ended() -> void:
	var battle := _battle([_mon(&"", [&"tackle", &"scratch"])], [_mon()])
	var own := _own(battle)
	own.add_effect(Disable.new(_move(&"tackle")))
	assert_array(battle.usable_moves(own)).is_equal([1])
	var told := _told(battle.choose(WgBattleChoice.use(0)))
	assert_array(told).is_equal(["wg.battle.is_disabled"])
	for left in 4:
		assert_array(battle.usable_moves(own)).is_equal([1])
		told = _told(_turn(battle, WgBattleChoice.use(1)))
		assert_bool("wg.battle.disable_ended" in told).is_equal(left == 3)
	assert_array(battle.usable_moves(own)).is_equal([0, 1])


func test_a_disabled_move_used_anyway_says_so_and_fails() -> void:
	var battle := _battle([_mon(&"", [&"outrage"])], [_mon()])
	var own := _own(battle)
	_turn(battle)
	own.add_effect(Disable.new(_move(&"outrage")))
	var told := _told(_turn(battle))
	assert_array(told).contains(["wg.battle.is_disabled"])
	assert_bool(own.history.back()["success"]).is_false()
	assert_object(own.effect(&"forced_move")).is_null()
	assert_bool(battle.has_chosen()).is_false()


func test_disable_refuses_only_its_holder() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"", [&"tackle"])])
	_own(battle).add_effect(Disable.new(_move(&"tackle")))
	assert_array(battle.usable_moves(_foe(battle))).is_equal([0])


func test_disable_ends_as_its_holder_leaves() -> void:
	var battle := _battle([_mon(&"", [&"tackle"]), _mon(&"", [&"tackle"])], [_mon()])
	var own := _own(battle)
	own.add_effect(Disable.new(_move(&"tackle")))
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_object(own.effect(&"disable")).is_null()


func test_cursed_body_disables_the_move_that_hit_three_times_in_ten() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"", [&"splash"], &"cursed_body")])
	var own := _own(battle)
	var foe := _foe(battle)
	var cursed := BattleField.ability_of(battle, foe)
	var tackle := _move(&"tackle")
	var edges := {}
	for draw in 3000:
		if edges.size() == 2:
			break
		own.effects.clear()
		var drawn := _next(battle.random, 99)
		if drawn in [29, 30]:
			edges[drawn] = true
		battle.events.clear()
		cursed.on_post_damage(battle, foe, 1, own, tackle)
		var told := _told(battle.events)
		if drawn < 30:
			assert_array(told).is_equal(["ability 1 cursed_body", "wg.battle.disabled"])
			assert_str(own.effect(&"disable").get(&"move_id")).is_equal("tackle")
		else:
			assert_array(told).is_empty()
	assert_int(edges.size()).is_equal(2)


func test_cursed_body_disables_a_move_that_made_no_contact_as_the_main_games() -> void:
	var battle := _battle([_mon(&"", [&"water_gun"])], [_mon(&"", [&"splash"], &"cursed_body")])
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(BattleField.makes_contact(own, _move(&"water_gun"))).is_false()
	var disabled := false
	for turn in 60:
		foe.hp = foe.max_hp
		if "wg.battle.disabled" in _told(_turn(battle)):
			disabled = true
			break
	assert_bool(disabled).is_true()
	assert_str(own.effect(&"disable").get(&"move_id")).is_equal("water_gun")


func test_cursed_body_draws_nothing_when_it_cannot_disable() -> void:
	var battle := _battle([_mon(&"", [&"tackle"])], [_mon(&"", [&"splash"], &"cursed_body")])
	var own := _own(battle)
	var foe := _foe(battle)
	var cursed := BattleField.ability_of(battle, foe)
	var state := battle.random.state
	cursed.on_post_damage(battle, own, 1, foe, _move(&"tackle"))
	cursed.on_post_damage(battle, own, 1, own, _move(&"tackle"))
	cursed.on_post_damage(battle, foe, 1, foe, _move(&"tackle"))
	cursed.on_post_damage(battle, foe, 1, null, _move(&"tackle"))
	cursed.on_post_damage(battle, foe, 1, own, null)
	cursed.on_post_damage(battle, foe, 1, own, battle.struggle())
	own.add_effect(Disable.new(_move(&"scratch")))
	cursed.on_post_damage(battle, foe, 1, own, _move(&"tackle"))
	own.effects.clear()
	own.hp = 0
	cursed.on_post_damage(battle, foe, 1, own, _move(&"tackle"))
	assert_int(battle.random.state).is_equal(state)
	assert_array(battle.events).is_empty()
