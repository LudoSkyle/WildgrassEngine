extends GdUnitTestSuite

# Catching (feature 33, step 4): the rate, the balls' rules, the critical
# capture, the shakes, a ball blocked, a Pokémon caught.

const World := preload("res://tests/support/battle_world.gd")
const Catch := preload("res://addons/wildgrass/battle/battle_catch.gd")
const BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")
const BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for species: WgSpecies in _world.species.all():
		species.forms[0].catch_rate = 45


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _ball(id: StringName, data := {}) -> WgItem:
	var item := WgItem.new()
	item.id = id
	item.kind = &"ball"
	item.name = String(id).capitalize()
	item.battle_usable = true
	item.data = {"catch_rate": 1.0}
	item.data.merge(data, true)
	_world.items.register(item)
	_world.bag.add(id, 5)
	return item


func _battle(
	foe_species := &"flamon", foe_level := 50, kind := &"wild", own_level := 50
) -> WgBattle:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"tackle"], own_level)],
		[_world.make(foe_species, [&"splash"], foe_level)],
		1,
		kind
	)
	battle.config.critical_rates.assign([0])
	battle.start()
	return battle


func _rate(battle: WgBattle, ball: WgItem) -> int:
	return Catch.final_rate(battle, battle.active(1), ball, _world.battles.catch_rules())


func test_the_rate_by_hp_and_status_as_the_reference_s() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	var poke := _ball(&"poke_ball")
	# floor((3M - 2H) × 45 × 1 / 3M): full HP a third of 45.
	assert_int(_rate(battle, poke)).is_equal(15)
	foe.hp = 1
	assert_int(_rate(battle, poke)).is_equal(
		floori((3.0 * foe.max_hp - 2.0) * 45.0 / (3.0 * foe.max_hp))
	)
	foe.hp = foe.max_hp
	foe.status = &"sleep"
	assert_int(_rate(battle, poke)).is_equal(37)
	foe.status = &"freeze"
	assert_int(_rate(battle, poke)).is_equal(37)
	for status: StringName in [&"burn", &"poison", &"toxic", &"paralysis"]:
		foe.status = status
		assert_int(_rate(battle, poke)).override_failure_message(status).is_equal(22)
	foe.status = &""
	assert_int(_rate(battle, _ball(&"great_ball", {"catch_rate": 1.5}))).is_equal(22)


func test_the_ultra_beasts_at_a_tenth_by_any_ball_but_the_beast_ball() -> void:
	_world.battles.config().ultra_beasts.assign(["flamon"])
	var battle := _battle()
	assert_int(_rate(battle, _ball(&"poke_ball"))).is_equal(1)
	var beast := _ball(&"beast_ball", {"catch_rule": &"beast"})
	assert_int(_rate(battle, beast)).is_equal(75)
	_world.battles.config().ultra_beasts.clear()
	assert_int(_rate(battle, beast)).is_equal(1)


func test_each_ball_s_rule_alone() -> void:
	var battle := _battle(&"aquamon", 10)
	var rule := func(name: StringName) -> int:
		return _rate(battle, _ball(StringName(String(name) + "_ball"), {"catch_rule": name}))
	assert_int(rule.call(&"quick")).is_equal(75)
	assert_int(rule.call(&"dive")).is_equal(15)
	battle.setup.surfing = true
	assert_int(rule.call(&"dive")).is_equal(52)
	battle.setup.surfing = false
	battle.setup.fishing = true
	assert_int(rule.call(&"dive")).is_equal(52)
	assert_int(rule.call(&"lure")).is_equal(45)
	assert_int(rule.call(&"dusk")).is_equal(15)
	battle.setup.night = true
	assert_int(rule.call(&"dusk")).is_equal(52)
	# Level 50 against 10: at least four times.
	assert_int(rule.call(&"level")).is_equal(120)
	assert_int(rule.call(&"fast")).is_equal(60)
	assert_int(rule.call(&"net")).is_equal(45)
	# (41 - 10) / 10, in 4096ths.
	assert_int(rule.call(&"nest")).is_equal(floori(15.0 * (int(31 * 4096 / 10.0) / 4096.0)))
	assert_int(rule.call(&"repeat")).is_equal(15)
	battle.setup.caught = func(species: StringName) -> bool: return species == &"aquamon"
	assert_int(rule.call(&"repeat")).is_equal(45)
	assert_int(rule.call(&"dream")).is_equal(15)
	battle.active(1).status = &"sleep"
	assert_int(rule.call(&"dream")).is_equal(150)
	battle.active(1).status = &""
	battle.turn = 10
	assert_int(rule.call(&"timer")).is_equal(floori(15.0 * minf(1.0 + 10 * 1229.0 / 4096.0, 4.0)))
	battle.turn = 30
	assert_int(rule.call(&"timer")).is_equal(60)
	# The Quick Ball after the first turn, the Net Ball on a Bug type and on
	# neither, the Fast Ball on a species under 100 Speed.
	battle.turn = 1
	assert_int(rule.call(&"quick")).is_equal(15)
	var form := battle.active(1).pokemon.form_data()
	form.types.assign([&"bug"])
	battle.active(1).types.assign([&"bug"])
	assert_int(rule.call(&"net")).is_equal(45)
	form.types.assign([&"fire"])
	battle.active(1).types.assign([&"fire"])
	assert_int(rule.call(&"net")).is_equal(15)
	form.base_stats[&"speed"] = 99
	assert_int(rule.call(&"fast")).is_equal(15)


func test_the_level_ball_by_how_far_above_the_heavy_ball_added_and_bounded() -> void:
	var level := _ball(&"level_ball", {"catch_rule": &"level"})
	assert_int(_rate(_battle(&"flamon", 25), level)).is_equal(60)
	assert_int(_rate(_battle(&"flamon", 49), level)).is_equal(30)
	assert_int(_rate(_battle(&"flamon", 50), level)).is_equal(15)
	var heavy := _ball(&"heavy_ball", {"catch_rule": &"heavy"})
	var battle := _battle()
	var form := battle.active(1).pokemon.form_data()
	form.weight = 10.0
	assert_int(_rate(battle, heavy)).is_equal(8)
	form.weight = 204.8
	assert_int(_rate(battle, heavy)).is_equal(21)
	form.weight = 500.0
	assert_int(_rate(battle, heavy)).is_equal(28)
	form.catch_rate = 3
	form.weight = 10.0
	# Never under 1.
	assert_int(_rate(battle, heavy)).is_equal(0)
	form.catch_rate = 250
	form.weight = 500.0
	assert_int(_rate(battle, heavy)).is_equal(85)


func test_the_love_ball_against_the_same_species_of_the_other_gender() -> void:
	var love := _ball(&"love_ball", {"catch_rule": &"love"})
	_world.species.find(&"flamon").forms[0].female_rate = 0.5
	var battle := _world.battle(
		[_world.make(&"flamon", [&"tackle"], 50, {"gender": WgPokemon.Gender.MALE})],
		[_world.make(&"flamon", [&"splash"], 50, {"gender": WgPokemon.Gender.FEMALE})]
	)
	battle.start()
	assert_int(_rate(battle, love)).is_equal(120)
	battle.active(1).pokemon.gender = WgPokemon.Gender.MALE
	assert_int(_rate(battle, love)).is_equal(15)


func test_the_moon_ball_against_a_pokemon_whose_form_evolves_by_a_moon_stone() -> void:
	var moon := _ball(&"moon_ball", {"catch_rule": &"moon"})
	var battle := _battle()
	assert_int(_rate(battle, moon)).is_equal(15)
	var form := battle.active(1).pokemon.form_data()
	form.evolutions = [
		{"species": &"aquamon", "conditions": [{"type": "stone", "value": "fire_stone"}]}
	]
	assert_int(_rate(battle, moon)).is_equal(15)
	form.evolutions = _by_moon_stone()
	assert_int(_rate(battle, moon)).is_equal(60)


func test_the_moon_ball_reads_the_pokemon_s_own_form_not_the_first() -> void:
	var moon := _ball(&"moon_ball", {"catch_rule": &"moon"})
	var battle := _battle()
	var species := battle.active(1).pokemon.species_data()
	var second := species.forms[0].duplicate() as WgSpeciesForm
	second.form = 1
	second.evolutions = _by_moon_stone()
	species.forms.append(second)
	battle.active(1).pokemon.form = 1
	assert_int(_rate(battle, moon)).is_equal(60)
	# The first form evolving by it, not the Pokémon's: no bonus.
	second.evolutions = []
	species.forms[0].evolutions = _by_moon_stone()
	assert_int(_rate(battle, moon)).is_equal(15)


func _by_moon_stone() -> Array[Dictionary]:
	return [{"species": &"aquamon", "conditions": [{"type": "stone", "value": "moon_stone"}]}]


func test_a_master_ball_always_catches_even_an_ultra_beast() -> void:
	_world.battles.config().ultra_beasts.assign(["flamon"])
	var battle := _battle()
	battle.active(1).pokemon.form_data().catch_rate = 3
	var events := battle.choose(WgBattleChoice.use_item(&"master_ball"))
	assert_array(World.keys(events)).is_equal(["wg.bag.not_now"])
	_ball(&"master_ball", {"catch_rate": 255.0, "always": true})
	events = battle.choose(WgBattleChoice.use_item(&"master_ball"))
	assert_dict(events[0].values).is_equal(
		{"shakes": 3, "caught": true, "critical": false, "blocked": false}
	)
	assert_str(battle.result).is_equal("caught")


func test_the_shakes_as_the_reference_draws_them() -> void:
	for seed in 20:
		var battle := _battle()
		battle.seed_all(seed)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed + 3
		var a := _rate(battle, _ball(&"poke_ball"))
		# No species caught: no critical capture, its draw still made.
		rng.randi_range(0, 255)
		var shakes := 0
		for test in 4:
			if rng.randi_range(0, 65535) >= floori(65536.0 / pow(255.0 / a, 0.1875)):
				break
			shakes += 1
		var thrown := Catch.throw(
			battle, battle.active(1), _ball(&"poke_ball"), _world.battles.catch_rules()
		)
		assert_dict(thrown).is_equal(
			{"shakes": mini(shakes, 3), "caught": shakes == 4, "critical": false}
		)


func test_a_critical_capture_by_species_caught_one_shake_test() -> void:
	var battle := _battle()
	battle.active(1).hp = 1
	battle.active(1).status = &"sleep"
	battle.setup.caught_count = 700
	var criticals := 0
	for seed in 40:
		battle.seed_all(seed)
		var thrown := Catch.throw(
			battle, battle.active(1), _ball(&"poke_ball"), _world.battles.catch_rules()
		)
		if thrown["critical"]:
			criticals += 1
			assert_int(thrown["shakes"]).is_equal(1 if thrown["caught"] else 0)
	assert_int(criticals).is_greater(0)
	# From 31 species caught, the first factor.
	battle.setup.caught_count = 31
	criticals = 0
	for seed in 400:
		battle.seed_all(seed)
		var ball := _ball(&"poke_ball")
		if Catch.throw(battle, battle.active(1), ball, _world.battles.catch_rules())["critical"]:
			criticals += 1
	assert_int(criticals).is_greater(0)
	battle.setup.caught_count = 30
	for seed in 40:
		battle.seed_all(seed)
		(
			assert_bool(
				(
					Catch
					. throw(
						battle, battle.active(1), _ball(&"poke_ball"), _world.battles.catch_rules()
					)["critical"]
				)
			)
			. is_false()
		)


func test_caught_gotcha_the_experience_the_battle_over() -> void:
	_world.species.find(&"flamon").forms[0].base_experience = 100
	var battle := _battle()
	_ball(&"master_ball", {"catch_rate": 255.0, "always": true})
	var events := battle.choose(WgBattleChoice.use_item(&"master_ball"))
	assert_array(World.said(events).slice(0, 3)).is_equal(
		["throw flamon", "caught flamon", "wg.battle.caught"]
	)
	assert_array(World.keys(events)).contains(["wg.battle.gained"])
	assert_str(events[0].what).is_equal("master_ball")
	assert_object(battle.caught).is_same(battle.active(1))
	assert_str(battle.result).is_equal("caught")
	assert_int(_world.bag.count(&"master_ball")).is_equal(4)


func test_broken_free_the_foe_s_turn_after() -> void:
	var battle := _battle()
	battle.active(1).pokemon.form_data().catch_rate = 1
	_ball(&"poke_ball")
	var events := battle.choose(WgBattleChoice.use_item(&"poke_ball"))
	assert_str(events[0].kind).is_equal("throw")
	assert_bool(events[0].values["caught"]).is_false()
	assert_str(events[1].key).is_equal("wg.battle.ball.shake_%d" % events[0].values["shakes"])
	assert_bool(battle.has_chosen()).is_true()
	assert_array(World.keys(battle.play_turn())).contains(["wg.battle.used.wild"])
	assert_str(battle.result).is_equal("")


func test_blocked_by_a_trainer_a_species_never_caught_or_the_flag_the_ball_back() -> void:
	_ball(&"poke_ball")
	var trainer := _battle(&"flamon", 50, &"trainer")
	var events := trainer.choose(WgBattleChoice.use_item(&"poke_ball"))
	assert_dict(events[0].values).is_equal(
		{"shakes": 0, "caught": false, "critical": false, "blocked": true}
	)
	assert_str(events[1].key).is_equal("wg.battle.ball.blocked")
	assert_int(_world.bag.count(&"poke_ball")).is_equal(5)
	assert_bool(trainer.has_chosen()).is_true()
	var flagged := _battle()
	flagged.setup.no_catch = true
	flagged.config.blocked_ball_lost = true
	(
		assert_bool(flagged.choose(WgBattleChoice.use_item(&"poke_ball"))[0].values["blocked"])
		. is_true()
	)
	assert_int(_world.bag.count(&"poke_ball")).is_equal(4)
	var never := _battle()
	never.active(1).pokemon.form_data().catch_rate = 0
	assert_bool(never.choose(WgBattleChoice.use_item(&"poke_ball"))[0].values["blocked"]).is_true()
	# A thief's ball (Studio's Rocket Ball) takes a trainer's Pokémon.
	_ball(&"rocket_ball", {"thief": true, "always": true})
	var stolen := _battle(&"aquamon", 50, &"trainer")
	var foe := stolen.active(1)
	var thrown := stolen.choose(WgBattleChoice.use_item(&"rocket_ball"))
	assert_bool(thrown[0].values["blocked"]).is_false()
	assert_str(stolen.result).is_equal("caught")
	assert_object(stolen.caught).is_same(foe)


func test_a_pokemon_s_own_catch_rate_wins_over_its_form_s_0_blocking_the_ball() -> void:
	_ball(&"poke_ball")
	var battle := _battle()
	var foe := battle.active(1)
	foe.pokemon.own_catch_rate = 90
	# A third of 90, at full HP, its form's 45 left aside.
	assert_int(_rate(battle, _ball(&"poke_ball"))).is_equal(30)
	foe.pokemon.own_catch_rate = 0
	assert_bool(battle.choose(WgBattleChoice.use_item(&"poke_ball"))[0].values["blocked"]).is_true()
	var unblocked := _battle()
	unblocked.active(1).pokemon.form_data().catch_rate = 0
	unblocked.active(1).pokemon.own_catch_rate = 45
	(
		assert_bool(unblocked.choose(WgBattleChoice.use_item(&"poke_ball"))[0].values["blocked"])
		. is_false()
	)


func test_a_ball_refused_with_no_room_anywhere() -> void:
	_ball(&"poke_ball")
	var battle := _battle()
	assert_str(BattleBag.item_refusal(battle, &"poke_ball")).is_equal("")
	for index in 6:
		_world.party.add(_world.make(&"plainmon"))
	_world.boxes.config().grows = false
	_world.boxes.config().count = 1
	_world.boxes.config().size = 1
	assert_str(BattleBag.item_refusal(battle, &"poke_ball")).is_equal("")
	_world.boxes.store(_world.make(&"plainmon"))
	assert_str(BattleBag.item_refusal(battle, &"poke_ball")).is_equal("wg.bag.no_room")


func test_a_ball_refused_at_a_pokemon_out_of_reach() -> void:
	_ball(&"poke_ball")
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"])], [_world.make(&"flamon", [&"fly"])]
	)
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_str(BattleBag.item_refusal(battle, &"poke_ball")).is_equal("wg.bag.out_of_sight")
	# Back after its blow.
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_str(BattleBag.item_refusal(battle, &"poke_ball")).is_equal("")


func test_the_one_caught_kept_with_its_ball_its_level_what_its_ball_does_then_received() -> void:
	var quests := FakeQuests.new(_world.logger, _world.hooks, _world.paths)
	_world.battles.quests = quests
	_world.battles.maker.now = func() -> int: return 1234
	var battle := _battle(&"flamon", 7)
	var friend := _ball(
		&"friend_ball", {"always": true, "caught_friendship": 200, "caught_heal": true}
	)
	var foe := battle.active(1)
	foe.hp = 1
	BattleStatuses.give_status(battle, foe, &"sleep")
	battle.choose(WgBattleChoice.use_item(&"friend_ball"))
	assert_object(battle.caught_ball).is_same(friend)
	# The battle written back on it.
	assert_array([foe.pokemon.hp, foe.pokemon.status]).is_equal([1, &"sleep"])
	assert_dict(_world.battles.keep_caught(battle)).is_equal({"where": &"party", "box": -1})
	var kept := foe.pokemon
	(
		assert_array(
			[kept.ball, kept.friendship, kept.hp, kept.status, kept.caught_at, kept.caught_level]
		)
		. is_equal([&"friend_ball", 200, kept.max_hp(), &"", 1234, 7])
	)
	assert_bool(_world.party.all().has(kept)).is_true()
	assert_array(quests.recorded).is_equal(["catch_pokemon flamon L7"])


func test_a_ball_without_effects_keeps_its_hp_and_friendship() -> void:
	var battle := _battle(&"flamon", 7)
	_ball(&"master_ball", {"always": true})
	var foe := battle.active(1)
	foe.hp = 1
	var friendship := foe.pokemon.friendship
	battle.choose(WgBattleChoice.use_item(&"master_ball"))
	_world.battles.keep_caught(battle)
	assert_array([foe.pokemon.hp, foe.pokemon.friendship]).is_equal([1, friendship])


func test_nothing_kept_without_a_pokemon_caught() -> void:
	var battle := _battle()
	assert_dict(_world.battles.keep_caught(battle)).is_equal({"where": &"none", "box": -1})
	assert_bool(_world.party.all().has(battle.active(1).pokemon)).is_false()


## The quests, what is recorded kept instead of counted: a Pokémon by its
## species and level.
class FakeQuests:
	extends WgQuestsService
	var recorded: Array[String] = []

	func record(kind: StringName, target: Variant, _amount := 1) -> void:
		var pokemon := target as WgPokemon if target is WgPokemon else null
		recorded.append(
			(
				"%s %s L%d" % [kind, pokemon.species, pokemon.level]
				if pokemon != null
				else "%s %s" % [kind, target]
			)
		)
