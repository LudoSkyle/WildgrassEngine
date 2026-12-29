extends GdUnitTestSuite

# A status of the game's own, by `register_effect()`: given by a move's
# data, back at the next battle, kept off, cured, named.

const World := preload("res://tests/support/battle_world.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const Safeguard := preload("res://addons/wildgrass/battle/effects/safeguard.gd")
const Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const StatusWords := preload("res://addons/wildgrass/party/status_words.gd")

var _world: World


## 7 HP lost at each end of turn.
class Fear:
	extends WgBattleEffect

	func on_end_turn_event(battle: WgBattle) -> void:
		battle.hurt(holder, 7)


func before_test() -> void:
	_world = World.new(self)
	_world.battles.register_effect(&"status", &"fear", Fear)
	var fear := [{"status": &"fear", "chance": 100}]
	_world._move(
		&"scare",
		&"normal",
		WgMove.Category.STATUS,
		0,
		{"effect": &"status", "accuracy": 0, "statuses": fear}
	)
	_world._move(
		&"grim_blow",
		&"normal",
		WgMove.Category.PHYSICAL,
		40,
		{"accuracy": 0, "effect_chance": 100, "statuses": fear}
	)
	_world._move(
		&"psycho_shift",
		&"psychic",
		WgMove.Category.STATUS,
		0,
		{"effect": &"psycho_shift", "accuracy": 0}
	)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(moves: Array = [&"splash"], more := {}, species := &"plainmon") -> WgPokemon:
	return _world.make(species, moves, 50, more)


## A started battle, no critical hit, the player's Pokémon faster.
func _battle(own: Array, foe: Array) -> WgBattle:
	var battle := _world.battle(own, foe)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 6
	return battle


func _turn(battle: WgBattle, choice := WgBattleChoice.use(0)) -> Array[String]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return World.said(events)


## The potion-like item `id` curing it, in the bag.
func _tonic() -> WgItem:
	var item := WgItem.new()
	item.id = &"tonic"
	item.name = "Tonic"
	item.kind = &"heal"
	item.battle_usable = true
	item.data = {"statuses": [&"fear"]}
	_world.items.register(item)
	_world.bag.add(&"tonic", 2)
	return item


func test_a_move_s_data_gives_it_with_its_words_and_its_effect_acts() -> void:
	var battle := _battle([_mon([&"scare"])], [_mon()])
	var foe := battle.active(1)
	var said := _turn(battle)
	assert_array(said).contains(["status plainmon", "wg.battle.status.fear.wild"])
	assert_that(foe.status).is_equal(&"fear")
	assert_int(foe.max_hp - foe.hp).is_equal(7)
	assert_object(foe.status_effect.holder).is_same(foe)
	assert_object(foe.status_effect.current_battle).is_same(battle)
	assert_that(foe.status_effect.name).is_equal(&"fear")
	assert_array(_world.logged).is_empty()


func test_its_pokemon_saved_has_its_effect_back_at_the_next_battle() -> void:
	var victim := _mon()
	var battle := _battle([_mon([&"scare"])], [victim])
	_turn(battle)
	battle.active(1).write_back()
	var back := WgPokemon.from_data(JSON.parse_string(JSON.stringify(victim.to_data())))
	_world.pokemon.bind(back)
	var next := _battle([back], [_mon()])
	var own := next.active(0)
	var hp := own.hp
	assert_that(own.status).is_equal(&"fear")
	_turn(next)
	assert_int(hp - own.hp).is_equal(7)
	assert_object(own.status_effect.holder).is_same(own)


func test_one_saved_the_game_no_longer_registers_does_nothing() -> void:
	var own := _mon()
	own.status = &"gone"
	var battle := _battle([own], [_mon()])
	_turn(battle)
	assert_that(battle.active(0).status).is_equal(&"gone")
	assert_object(battle.active(0).status_effect).is_null()
	assert_bool(Statuses.give_status(battle, battle.active(1), &"gone")).is_false()
	assert_bool(Statuses.can_have(battle, battle.active(1), &"gone")).is_false()


func test_safeguard_keeps_it_off() -> void:
	var battle := _battle([_mon([&"scare"])], [_mon()])
	Statuses.add_side_effect(battle, 1, Safeguard.new(1))
	assert_array(_turn(battle)).contains(["wg.battle.safeguard.protected.wild"])
	assert_str(battle.active(1).status).is_empty()


func test_one_status_at_a_time_its_own_words_saying_no() -> void:
	var battle := _battle([_mon([&"scare"])], [_mon()])
	var foe := battle.active(1)
	Statuses.give_status(battle, foe, &"burn")
	battle.events.clear()
	assert_bool(Statuses.can_have(battle, foe, &"fear")).is_false()
	assert_array(_turn(battle)).contains(["wg.battle.cannot.fear.wild"])
	assert_that(foe.status).is_equal(&"burn")
	battle.cure(foe)
	assert_bool(Statuses.can_have(battle, foe, &"fear")).is_true()
	Statuses.give_status(battle, foe, &"fear")
	assert_bool(Statuses.give_status(battle, foe, &"burn")).is_false()
	assert_that(foe.status).is_equal(&"fear")


func test_an_item_cures_it_in_battle_with_its_own_words() -> void:
	_tonic()
	var battle := _battle([_mon()], [_mon()])
	var own := battle.active(0)
	Statuses.give_status(battle, own, &"fear")
	battle.events.clear()
	assert_array(_turn(battle, WgBattleChoice.use_item(&"tonic", 0))).contains(
		["wg.battle.cured.fear"]
	)
	assert_str(own.status).is_empty()
	assert_object(own.status_effect).is_null()
	assert_int(own.hp).is_equal(own.max_hp)


func test_psycho_shift_moves_it_its_holder_the_target() -> void:
	var battle := _battle([_mon([&"psycho_shift"])], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	Statuses.give_status(battle, own, &"fear")
	_turn(battle)
	assert_str(own.status).is_empty()
	assert_that(foe.status).is_equal(&"fear")
	assert_object(foe.status_effect.holder).is_same(foe)
	assert_array([own.max_hp - own.hp, foe.max_hp - foe.hp]).is_equal([0, 7])


func test_baton_pass_leaves_it_on_the_one_going() -> void:
	var battle := _battle([_mon([&"baton_pass"]), _mon()], [_mon()])
	var own := battle.active(0)
	var next: WgBattler = battle.sides[0][1]
	Statuses.give_status(battle, own, &"fear")
	_turn(battle)
	battle.replace(1)
	assert_bool(next.on_field()).is_true()
	assert_str(next.status).is_empty()
	assert_int(next.hp).is_equal(next.max_hp)
	assert_that(own.status).is_equal(&"fear")
	assert_object(own.status_effect.holder).is_same(own)
	# Back at the bench it feels nothing; out again, it does.
	var hp := own.hp
	_turn(battle, WgBattleChoice.switch_to(0))
	assert_int(hp - own.hp).is_equal(7)


func test_a_change_of_form_keeps_it_and_its_holder() -> void:
	var battle := _battle([_mon([&"splash"], {}, &"schoolmon")], [_mon()])
	var own := battle.active(0)
	Statuses.give_status(battle, own, &"fear")
	own.change_form(1)
	var hp := own.hp
	_turn(battle)
	assert_int(own.form).is_equal(1)
	assert_object(own.status_effect.holder).is_same(own)
	assert_int(hp - own.hp).is_equal(7)


func test_sheer_force_takes_it_off_a_damaging_move() -> void:
	var lost: Array[int] = []
	for ability: StringName in [&"", &"sheer_force"]:
		var battle := _battle([_mon([&"grim_blow"], {"ability": ability})], [_mon()])
		var foe := battle.active(1)
		_turn(battle)
		var given := foe.status == &"fear"
		assert_bool(given).is_equal(ability.is_empty())
		lost.append(foe.max_hp - foe.hp - (7 if given else 0))
	assert_int(lost[1]).is_greater(lost[0])


func test_a_game_s_burn_takes_the_place_of_the_engine_s_its_words_kept() -> void:
	_world.battles.register_effect(&"status", &"burn", Fear)
	var battle := _battle([_mon([&"tackle"])], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	Statuses.give_status(battle, own, &"burn")
	assert_array(World.keys(battle.events)).is_equal(["wg.battle.status.burn"])
	battle.events.clear()
	var said := _turn(battle)
	assert_array(said).not_contains(["wg.battle.hurt_by_burn"])
	assert_int(own.max_hp - own.hp).is_equal(7)
	# Its attack is not halved.
	var halved := foe.max_hp - foe.hp
	var usual := _battle([_mon([&"tackle"])], [_mon()])
	_turn(usual)
	assert_int(halved).is_equal(usual.active(1).max_hp - usual.active(1).hp)


func test_rest_gives_a_game_s_sleep() -> void:
	_world.battles.register_effect(&"status", &"sleep", Fear)
	_world._move(&"rest", &"psychic", WgMove.Category.STATUS, 0, {"effect": &"rest"})
	var battle := _battle([_mon([&"rest"])], [_mon()])
	var own := battle.active(0)
	battle.hurt(own, 50)
	_turn(battle)
	assert_that(own.status).is_equal(&"sleep")
	assert_int(own.max_hp - own.hp).is_equal(7)


func test_the_config_gives_it_a_catch_rate() -> void:
	var ball := WgItem.new()
	ball.id = &"poke_ball"
	ball.kind = &"ball"
	ball.data = {"catch_rate": 1.0}
	_world.species.find(&"plainmon").forms[0].catch_rate = 45
	var battle := _battle([_mon()], [_mon()])
	var foe := battle.active(1)
	var rates: Array[int] = []
	rates.append(Catch.final_rate(battle, foe, ball, _world.battles.catch_rules()))
	Statuses.give_status(battle, foe, &"fear")
	rates.append(Catch.final_rate(battle, foe, ball, _world.battles.catch_rules()))
	battle.config.catch_status_rates["fear"] = 2.0
	rates.append(Catch.final_rate(battle, foe, ball, _world.battles.catch_rules()))
	battle.config.catch_status_rates.erase("fear")
	assert_array(rates).is_equal([15, 15, 30])


func test_its_short_name_is_its_key_s_else_the_one_given_else_as_written() -> void:
	assert_str(StatusWords.short(_world.texts, &"fear", {})).is_equal("fear")
	assert_str(StatusWords.short(_world.texts, &"fear", {&"fear": "Afraid"})).is_equal("Afraid")
	assert_int(_world.logged.filter(_names_fear).size()).is_equal(1)
	StatusWords.short(_world.texts, &"fear", {})
	assert_int(_world.logged.filter(_names_fear).size()).is_equal(1)
	var words := Translation.new()
	words.locale = "en"
	words.add_message("wg.status.fear", "FEA")
	TranslationServer.add_translation(words)
	TranslationServer.set_locale("en")
	assert_str(StatusWords.short(_world.texts, &"fear", {})).is_equal("FEA")
	TranslationServer.remove_translation(words)
	assert_str(StatusWords.short(null, &"fear", {})).is_equal("fear")


static func _names_fear(line: String) -> bool:
	return line.contains("wg.status.fear")
