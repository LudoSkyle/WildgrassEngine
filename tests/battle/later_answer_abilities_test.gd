extends "res://tests/support/ability_suite.gd"

# The later games' abilities answering their launcher: Wind Rider, Wandering
# Spirit, Perish Body, Mirror Armor and Poison Puppeteer.

const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const PerishSong := preload("res://addons/wildgrass/battle/effects/perish_song.gd")
const StickyWeb := preload("res://addons/wildgrass/battle/effects/sticky_web.gd")
const Tailwind := preload("res://addons/wildgrass/battle/effects/tailwind.gd")


## What is told once a blow of `id` of the player's first Pokémon took 1 HP
## from the first foe.
func _blow(battle: WgBattle, id: StringName) -> Array[String]:
	battle.events.clear()
	var move := _world.moves.find(id)
	BattleFormulas.after_blow(battle, battle.active(0), move, battle.active(1), 1)
	return _told(battle.events)


# --- Wind Rider --------------------------------------------------------------------------


func test_wind_rider_takes_the_wind_for_a_stage_of_attack() -> void:
	_change(&"gust", {"flags": [&"wind"]})
	var battle := _battle([_mon(&"", [&"gust", &"tackle"])], [_mon(&"wind_rider")])
	var foe := battle.active(1)
	assert_array(_turn(battle)).contains(
		["ability 1 wind_rider", "wg.battle.stat.attack.rose.wild"]
	)
	assert_int(foe.hp).is_equal(foe.max_hp)
	assert_int(foe.stages[&"attack"]).is_equal(1)
	assert_array(_turn(battle, 1)).not_contains(["ability 1 wind_rider"])
	battle.active(0).ability = &"mold_breaker"
	foe.hp = foe.max_hp
	_turn(battle)
	assert_int(foe.hp).is_less(foe.max_hp)
	assert_int(foe.stages[&"attack"]).is_equal(1)


func test_wind_rider_takes_whirlwind_but_not_a_sandstorm() -> void:
	var battle := _battle([_mon()], [_mon(&"wind_rider")])
	var rider := battle.active(1)
	var status := _change(&"growl", {"flags": [&"wind", &"reflectable"]})
	(
		assert_bool(
			rider.ability_effect.on_move_prevention_target(battle, battle.active(0), rider, status)
		)
		. is_true()
	)
	(
		assert_bool(rider.ability_effect.on_move_prevention_target(battle, rider, rider, status))
		. is_false()
	)
	status.flags.assign([&"wind"])
	(
		assert_bool(
			rider.ability_effect.on_move_prevention_target(battle, battle.active(0), rider, status)
		)
		. is_false()
	)


func test_wind_rider_rises_with_a_tailwind_of_its_side_once() -> void:
	for side in 2:
		var battle := _battle([_mon(&"wind_rider")], [_mon()])
		BattleStatuses.add_side_effect(battle, side, Tailwind.new(side))
		_turn(battle)
		_turn(battle)
		assert_int(battle.active(0).stages[&"attack"]).is_equal(1 - side)


func test_wind_rider_rises_as_it_comes_in_on_a_tailwind_once() -> void:
	for turns: int in [Tailwind.TURNS, 2]:
		var windy := _battle([_mon(), _mon(&"wind_rider")], [_mon()])
		var tailwind := Tailwind.new(0)
		tailwind.counter = turns
		BattleStatuses.add_side_effect(windy, 0, tailwind)
		windy._switch(windy.active(0), windy.sides[0][1])
		assert_int(windy.active(0).stages[&"attack"]).is_equal(1)
		_turn(windy)
		assert_int(windy.active(0).stages[&"attack"]).is_equal(1)
	var battle := _battle([_mon(), _mon(&"wind_rider")], [_mon()])
	battle._switch(battle.active(0), battle.sides[0][1])
	assert_int(battle.active(0).stages[&"attack"]).is_equal(0)


# --- Contact ----------------------------------------------------------------------------


func test_wandering_spirit_swaps_with_who_touches_it() -> void:
	var battle := _battle([_mon(&"guts")], [_mon(&"wandering_spirit")])
	assert_array(_blow(battle, &"tackle")).is_empty()
	assert_array(_blow(battle, &"jab")).contains(["wg.battle.swapped_abilities.wild"])
	assert_str(battle.active(0).ability).is_equal("wandering_spirit")
	assert_str(battle.active(1).ability).is_equal("guts")


func test_wandering_spirit_leaves_what_cannot_change() -> void:
	for ability: StringName in [&"wandering_spirit", &"wonder_guard", &"disguise"]:
		var battle := _battle([_mon(ability)], [_mon(&"wandering_spirit")])
		assert_array(_blow(battle, &"jab")).is_empty()
		assert_str(battle.active(1).ability).is_equal("wandering_spirit")


func test_wandering_spirit_swaps_as_it_faints_its_new_ability_silent() -> void:
	var battle := _battle([_mon(&"intimidate")], [_mon(&"wandering_spirit"), _mon()])
	battle.active(1).hp = 0
	_blow(battle, &"jab")
	assert_str(battle.active(0).ability).is_equal("wandering_spirit")
	assert_int(battle.active(0).stages[&"attack"]).is_equal(0)
	battle = _battle([_mon(&"guts")], [_mon(&"wandering_spirit")])
	battle.active(1).hp = 0
	assert_array(_blow(battle, &"jab")).is_empty()


func test_perish_body_counts_both_down() -> void:
	var battle := _battle([_mon()], [_mon(&"perish_body")])
	assert_array(_blow(battle, &"tackle")).is_empty()
	assert_array(_blow(battle, &"jab")).is_equal(["ability 1 perish_body", "wg.battle.perish_song"])
	for side in 2:
		assert_int(battle.active(side).effect(&"perish_song").counter).is_equal(PerishSong.TURNS)
	assert_array(_blow(battle, &"jab")).is_empty()


func test_perish_body_does_nothing_with_one_counted_down_already() -> void:
	for side in 2:
		var battle := _battle([_mon()], [_mon(&"perish_body")])
		battle.active(side).add_effect(PerishSong.new())
		assert_array(_blow(battle, &"jab")).is_empty()
		assert_object(battle.active(1 - side).effect(&"perish_song")).is_null()


# --- Mirror Armor -----------------------------------------------------------------------


func test_mirror_armor_sends_a_drop_back() -> void:
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(&"mirror_armor")])
	assert_array(_turn(battle)).contains(["ability 1 mirror_armor", "wg.battle.stat.attack.fell"])
	assert_int(battle.active(0).stages[&"attack"]).is_equal(-1)
	assert_int(battle.active(1).stages[&"attack"]).is_equal(0)


func test_mirror_armor_keeps_rises_its_own_drops_and_a_mold_breaker_s() -> void:
	var battle := _battle([_mon()], [_mon(&"mirror_armor")])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_bool(BattleStatuses.change_stage(battle, foe, &"attack", 1, own)).is_true()
	assert_bool(BattleStatuses.change_stage(battle, foe, &"attack", -1, foe)).is_true()
	assert_bool(BattleStatuses.change_stage(battle, foe, &"attack", -1)).is_true()
	own.ability = &"mold_breaker"
	assert_bool(BattleStatuses.change_stage(battle, foe, &"attack", -1, own)).is_true()
	assert_int(own.stages[&"attack"]).is_equal(0)


func test_mirror_armor_s_drop_is_not_sent_again_and_a_question_changes_nothing() -> void:
	var battle := _battle([_mon(&"mirror_armor")], [_mon(&"mirror_armor")])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"attack", -1, own)).is_true()
	assert_int(own.stages[&"attack"]).is_equal(0)
	assert_array(battle.events).is_empty()
	BattleStatuses.change_stage(battle, foe, &"attack", -1, own)
	assert_array(_told(battle.events)).is_equal(
		["ability 1 mirror_armor", "wg.battle.stat.attack.fell"]
	)
	assert_int(own.stages[&"attack"]).is_equal(-1)
	assert_int(foe.stages[&"attack"]).is_equal(0)
	own.stages[&"attack"] = -6
	assert_bool(BattleStatuses.stage_changes(battle, foe, &"attack", -1, own)).is_false()


func test_mirror_armor_sends_sticky_web_s_drop_to_who_laid_it() -> void:
	var battle := _battle([_mon(), _mon(&"mirror_armor")], [_mon(), _mon()])
	(battle.sides[0][1] as WgBattler).reset_stages()
	BattleStatuses.add_side_effect(battle, 0, StickyWeb.new(0, battle.active(1)))
	battle._switch(battle.active(0), battle.sides[0][1])
	assert_int(battle.active(0).stages[&"speed"]).is_equal(0)
	assert_int(battle.active(1).stages[&"speed"]).is_equal(-1)
	var layer := battle.active(1)
	battle._switch(layer, battle.sides[1][1])
	battle._switch(battle.active(0), battle.sides[0][0])
	battle._switch(battle.active(0), battle.sides[0][1])
	assert_int(battle.active(0).stages[&"speed"]).is_equal(0)
	assert_int(battle.active(1).stages[&"speed"]).is_equal(0)
	assert_int(layer.stages[&"speed"]).is_equal(0)


func test_sticky_web_the_move_knows_who_laid_it() -> void:
	_change(&"growl", {"effect": &"sticky_web", "accuracy": 0, "stat_changes": []})
	var battle := _battle([_mon(&"", [&"growl"])], [_mon(), _mon(&"mirror_armor")])
	battle.active(0).stages[&"speed"] = 0
	_turn(battle)
	battle._switch(battle.active(1), battle.sides[1][1])
	assert_int(battle.active(0).stages[&"speed"]).is_equal(-1)


# --- Poison Puppeteer ---------------------------------------------------------------------


func test_poison_puppeteer_confuses_who_its_moves_poison() -> void:
	for status: StringName in [&"poison", &"toxic", &"burn"]:
		var battle := _battle([_mon(&"poison_puppeteer")], [_mon()])
		var foe := battle.active(1)
		var move := _world.moves.find(&"toxic")
		(
			assert_bool(BattleStatuses.give_status(battle, foe, status, battle.active(0), move))
			. is_true()
		)
		var told := _told(battle.events)
		assert_bool(foe.effect(&"confusion") != null).is_equal(status != &"burn")
		assert_bool(told.has("ability 0 poison_puppeteer")).is_equal(status != &"burn")


func test_poison_puppeteer_does_nothing_without_a_move_or_to_one_confused() -> void:
	var battle := _battle([_mon(&"poison_puppeteer")], [_mon()])
	var foe := battle.active(1)
	BattleStatuses.give_status(battle, foe, &"poison", battle.active(0))
	assert_object(foe.effect(&"confusion")).is_null()
	battle.cure(foe)
	BattleStatuses.give_status(battle, foe, &"confusion")
	battle.events.clear()
	var move := _world.moves.find(&"toxic")
	BattleStatuses.give_status(battle, foe, &"toxic", battle.active(0), move)
	assert_array(_told(battle.events)).is_equal(["wg.battle.status.toxic.wild"])
