extends "res://tests/support/ability_suite.gd"

# Commander: Tatsugiri in Dondozo's mouth, both held there; Order Up.

const ComingAndGoing := preload("res://addons/wildgrass/battle/battle_coming_and_going.gd")
const Commander := preload("res://addons/wildgrass/battle/abilities/commander.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const SAID := "wg.battle.commander"
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]


## The words and banners told, the foe's words as any.
static func _heard(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for told in _told(events):
		found.append(told.trim_suffix(".wild").trim_suffix(".foe"))
	return found


func before_test() -> void:
	super()
	for id: StringName in [&"tatsugiri", &"dondozo"]:
		var made := WgSpecies.new()
		made.id = id
		made.name = String(id).capitalize()
		for index in 3:
			var form := WgSpeciesForm.new()
			form.form = index
			form.types.assign([&"water"])
			for stat in WgPokemon.STATS:
				form.base_stats[stat] = 100
			form.female_rate = -1.0
			made.forms.append(form)
		_world.species.register(made)
	var status := WgMove.Category.STATUS
	_world._move(&"order_up", &"dragon", WgMove.Category.PHYSICAL, 80, {"effect": &"order_up"})
	_world._move(&"whirl", &"normal", status, 0, {"accuracy": 0, "effect": &"roar"})


func _tatsugiri(form := 0, moves: Array = [&"tackle"]) -> WgPokemon:
	var made := _mon(&"commander", moves, &"tatsugiri")
	made.form = form
	return made


## A double, the player's Dondozo and Tatsugiri, one more behind.
func _pair(moves: Array = [&"splash"], form := 0, foe_moves: Array = [&"splash"]) -> WgBattle:
	var battle := _world.battle(
		[_mon(&"", moves, &"dondozo"), _tatsugiri(form), _mon()],
		[_mon(&"", foe_moves), _mon(&"", foe_moves)],
		1,
		&"trainer"
	)
	battle.setup.double = true
	battle.config.critical_rates.assign([0])
	battle.events.assign(battle.start())
	return battle


static func _kinds(battle: WgBattle, battler: WgBattler, kind: StringName) -> int:
	return (
		battle
		. events
		. filter(
			func(one: WgBattleEvent) -> bool: return one.kind == kind and one.battler == battler
		)
		. size()
	)


func test_it_commands_as_it_comes_in_with_its_ally_raised() -> void:
	var battle := _pair()
	var dondozo: WgBattler = battle.sides[0][0]
	var told := _heard(battle.events)
	assert_int(told.count("ability 0 commander")).is_equal(1)
	assert_int(told.count(SAID)).is_equal(1)
	for stat in STATS:
		assert_int(dondozo.stages[stat]).is_equal(2)
	assert_bool(Commander.commands(battle.sides[0][1])).is_true()
	assert_bool(Commander.commands(dondozo)).is_false()
	assert_bool(Commander.bound(dondozo)).is_true()


func test_it_commands_its_ally_coming_later_too() -> void:
	var battle := _world.battle(
		[_mon(), _tatsugiri(), _mon(&"", [&"splash"], &"dondozo")], [_mon(), _mon()], 1, &"trainer"
	)
	battle.setup.double = true
	battle.events.assign(battle.start())
	assert_bool(Commander.commands(battle.sides[0][1])).is_false()
	battle.events.clear()
	battle.choose(WgBattleChoice.switch_to(2))
	battle.choose(WgBattleChoice.use(0))
	# Its Tackle, chosen before, is not used.
	var told := _heard(battle.play_turn())
	assert_array(told).contains([SAID])
	assert_int(told.count("wg.battle.used")).is_equal(2)


func test_no_command_without_the_two_species() -> void:
	for own: Array in [
		[_mon(), _tatsugiri()], [_mon(&"", [&"splash"], &"dondozo"), _mon(&"commander")]
	]:
		var battle := _world.battle(
			own, [_mon(), _mon(&"", [&"splash"], &"dondozo")], 1, &"trainer"
		)
		battle.setup.double = true
		battle.events.assign(battle.start())
		assert_array(_heard(battle.events)).not_contains([SAID])


func test_the_commander_does_nothing_and_is_not_asked() -> void:
	var battle := _pair()
	battle.events.clear()
	battle.choose(WgBattleChoice.use(0))
	# Each has chosen: the player's last on the field is named.
	assert_object(battle._next_to_choose()).is_null()
	assert_int(_heard(battle.play_turn()).count("wg.battle.used")).is_equal(3)
	assert_array((battle.sides[0][1] as WgBattler).history).is_empty()
	assert_array(_world.logged).is_empty()
	for turn in 3:
		battle.choose(WgBattleChoice.use(0))
		battle.play_turn()
	assert_bool(Commander.commands(battle.sides[0][1])).is_true()


func test_no_move_reaches_the_commander() -> void:
	var battle := _pair([&"splash"], 0, [&"tackle"])
	var commander: WgBattler = battle.sides[0][1]
	var hp := commander.hp
	battle.events.clear()
	battle.use_move(battle.active(1), _world.moves.find(&"tackle"), 0, 0, 1)
	assert_array(_heard(battle.events)).contains(["wg.battle.avoided"])
	assert_int(commander.hp).is_equal(hp)


func test_neither_leaves_the_field() -> void:
	var battle := _pair([&"splash"], 0, [&"whirl"])
	var dondozo: WgBattler = battle.sides[0][0]
	battle.events.clear()
	assert_array(_heard(battle.choose(WgBattleChoice.switch_to(2)))).contains(
		["wg.battle.cant_escape"]
	)
	battle.events.clear()
	battle.use_move(battle.active(1), _world.moves.find(&"whirl"), 0, 0, 0)
	assert_array(_heard(battle.events)).contains(["wg.battle.failed"])
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_bool(dondozo.on_field()).is_true()


func test_a_switch_chosen_before_the_command_is_not_made() -> void:
	var battle := _world.battle(
		[_mon(&"", [&"splash"], &"dondozo"), _mon(), _tatsugiri(), _mon()],
		[_mon(), _mon()],
		1,
		&"trainer"
	)
	battle.setup.double = true
	battle.events.assign(battle.start())
	var dondozo: WgBattler = battle.sides[0][0]
	dondozo.set_basis(&"speed", 1)
	(battle.sides[0][1] as WgBattler).set_basis(&"speed", 900)
	battle.choose(WgBattleChoice.switch_to(3))
	battle.choose(WgBattleChoice.switch_to(2))
	battle.play_turn()
	assert_bool(dondozo.on_field()).is_true()
	assert_bool(Commander.commands(battle.sides[0][2])).is_true()


func test_the_commander_comes_back_as_its_ally_faints() -> void:
	var battle := _pair()
	var commander: WgBattler = battle.sides[0][1]
	(battle.sides[0][0] as WgBattler).hp = 0
	ComingAndGoing.faint(battle, battle.sides[0][0])
	assert_bool(Commander.bound(commander)).is_false()
	assert_object(commander.effect(&"out_of_reach")).is_null()


func test_its_ally_stays_held_once_the_commander_faints() -> void:
	var battle := _pair()
	var commander: WgBattler = battle.sides[0][1]
	commander.hp = 0
	ComingAndGoing.faint(battle, commander)
	assert_bool(Commander.bound(battle.sides[0][0])).is_true()


func test_a_second_commander_finds_no_room() -> void:
	var battle := _pair()
	var other: WgBattler = battle.sides[0][2]
	(battle.sides[0][1] as WgBattler).hp = 0
	ComingAndGoing.faint(battle, battle.sides[0][1])
	other.pokemon.species = &"tatsugiri"
	other.ability = &"commander"
	other.position = 1
	battle.events.clear()
	for effect in battle.each_effects([other]):
		effect.on_switch_event(battle, other, other)
	assert_array(_heard(battle.events)).not_contains([SAID])


func test_order_up_raises_the_stat_of_the_commander_s_form() -> void:
	for form in 3:
		var stat: StringName = [&"attack", &"defense", &"speed"][form]
		var battle := _pair([&"order_up"], form)
		battle.choose(WgBattleChoice.use(0, 1, 0))
		battle.play_turn()
		for each in STATS:
			var stages := 3 if each == stat else 2
			assert_int((battle.sides[0][0] as WgBattler).stages[each]).is_equal(stages)


func test_order_up_without_a_commander_only_hits() -> void:
	var battle := _battle([_mon(&"", [&"order_up"], &"dondozo"), _mon()], [_mon(), _mon()], true)
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(battle.active(0).stages[&"attack"]).is_equal(0)
	assert_int(battle.active(1).hp).is_less(battle.active(1).max_hp)


func test_order_up_of_another_ally_raises_nothing() -> void:
	var battle := _world.battle(
		[_mon(&"", [&"splash"], &"dondozo"), _tatsugiri(), _mon(&"", [&"order_up"])],
		[_mon(), _mon(), _mon()],
		1,
		&"trainer"
	)
	battle.setup.triple = true
	battle.start()
	var other: WgBattler = battle.sides[0][2]
	assert_bool(Commander.commands(battle.sides[0][1])).is_true()
	battle.use_move(other, _world.moves.find(&"order_up"), 0, 1, 1)
	assert_int((battle.sides[1][1] as WgBattler).hp).is_less(
		(battle.sides[1][1] as WgBattler).max_hp
	)
	assert_int(other.stages[&"attack"]).is_equal(0)
	# Nor does that ally's own form count for Dondozo.
	(battle.sides[0][1] as WgBattler).form = 2
	battle.use_move(battle.sides[0][0], _world.moves.find(&"order_up"), 0, 1, 0)
	assert_int(battle.active(0).stages[&"attack"]).is_equal(2)
	assert_int(battle.active(0).stages[&"speed"]).is_equal(3)


func test_order_up_raises_whatever_its_chance_even_with_sheer_force() -> void:
	_change(&"order_up", {"effect_chance": 1})
	var battle := _pair([&"order_up"])
	(battle.sides[0][0] as WgBattler).ability = &"sheer_force"
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	assert_int((battle.sides[0][0] as WgBattler).stages[&"attack"]).is_equal(3)


func test_u_turn_deals_its_blow_and_its_user_stays() -> void:
	_world._move(&"u_turn", &"bug", WgMove.Category.PHYSICAL, 40, {"effect": &"u_turn"})
	var battle := _pair([&"u_turn"])
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	assert_int(battle.active(1).hp).is_less(battle.active(1).max_hp)
	assert_object(battle.active(0)).is_same(battle.sides[0][0])
	assert_str(String(battle.needs()["kind"])).is_equal("choice")


func test_the_commander_s_own_charge_is_over() -> void:
	var battle := _world.battle(
		[_mon(), _tatsugiri(0, [&"dig"]), _mon(&"", [&"splash"], &"dondozo")],
		[_mon(), _mon()],
		1,
		&"trainer"
	)
	battle.setup.double = true
	battle.start()
	var commander: WgBattler = battle.sides[0][1]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	assert_object(commander.effect(&"forced_move")).is_not_null()
	battle.choose(WgBattleChoice.switch_to(2))
	battle.play_turn()
	assert_bool(Commander.commands(commander)).is_true()
	assert_object(commander.effect(&"forced_move")).is_null()
	battle.choose(WgBattleChoice.use(0))
	var told := _heard(battle.play_turn())
	assert_int(told.count("wg.battle.used")).is_equal(3)


func test_a_sandstorm_still_hurts_the_commander() -> void:
	var battle := _pair()
	var commander: WgBattler = battle.sides[0][1]
	Weather.start(battle, &"sandstorm", battle.active(1))
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_int(commander.hp).is_less(commander.max_hp)


func test_one_leaving_or_fainted_commands_no_one_coming() -> void:
	for fainted: bool in [false, true]:
		var battle := _world.battle(
			[_mon(), _tatsugiri(), _mon(&"", [&"splash"], &"dondozo")],
			[_mon(), _mon()],
			1,
			&"trainer"
		)
		battle.setup.double = true
		battle.start()
		if fainted:
			(battle.sides[0][1] as WgBattler).hp = 0
			battle.choose(WgBattleChoice.switch_to(2))
		else:
			battle.choose(WgBattleChoice.use(0))
			battle.choose(WgBattleChoice.switch_to(2))
		assert_array(_heard(battle.play_turn())).not_contains([SAID])


func test_one_leaving_beside_a_dondozo_commands_no_one() -> void:
	var battle := _pair()
	var commander: WgBattler = battle.sides[0][1]
	commander.effects.clear()
	(battle.sides[0][0] as WgBattler).effects.clear()
	battle.events.clear()
	for spot: int in [-1, 1]:
		commander.position = spot
		commander.hp = 0 if spot == 1 else commander.max_hp
		for effect in battle.each_effects([battle.sides[0][0], commander]):
			effect.on_switch_event(battle, commander, battle.sides[0][0])
	assert_array(_heard(battle.events)).not_contains([SAID])


func test_a_commander_takes_one_ally_alone() -> void:
	var battle := _world.battle(
		[_mon(&"", [&"splash"], &"dondozo"), _tatsugiri(), _mon(&"", [&"splash"], &"dondozo")],
		[_mon(), _mon(), _mon()],
		1,
		&"trainer"
	)
	battle.setup.triple = true
	battle.events.assign(battle.start())
	assert_int(_heard(battle.events).count(SAID)).is_equal(1)


func test_another_s_switch_is_not_refused() -> void:
	var battle := _pair()
	var held: WgBattleEffect = (battle.sides[0][0] as WgBattler).effect(&"commanded")
	assert_bool(held.escape_refusal(battle, battle.active(1), false)).is_false()
	assert_bool(held.escape_refusal(battle, battle.sides[0][0], false)).is_true()


func test_a_move_locked_in_is_over_at_once() -> void:
	var battle := _world.battle([_mon(), _tatsugiri(0, [&"dig"])], [_mon(), _mon()], 1, &"trainer")
	battle.setup.double = true
	battle.start()
	var commander: WgBattler = battle.sides[0][1]
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0, 1, 0))
	battle.play_turn()
	(battle.sides[0][0] as WgBattler).pokemon.species = &"dondozo"
	for effect in battle.each_effects([commander]):
		effect.on_switch_event(battle, commander, commander)
	assert_bool(Commander.commands(commander)).is_true()
	assert_object(commander.effect(&"forced_move")).is_null()


func test_a_bound_one_still_revives_another() -> void:
	var battle := _pair()
	(battle.sides[0][2] as WgBattler).hp = 0
	battle.switch_requests.append({"who": battle.sides[0][0], "revive": true})
	assert_bool(battle._switch_as_asked()).is_true()
