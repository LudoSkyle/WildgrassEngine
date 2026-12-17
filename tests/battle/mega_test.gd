extends GdUnitTestSuite

# Mega Evolution (feature 33, step 11): its stone and its trainer's item,
# once a battle for each trainer, after the switches and the items and
# before the moves, its new form, types, stats and ability, its words; a
# move of `mega_moves` with no stone; the AI from level 4.

const World := preload("res://tests/support/battle_world.gd")
const BattleMega := preload("res://addons/wildgrass/battle/battle_mega.gd")
const AbilitySuppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)
	# Megamon: a Normal type, Mega Evolving with its Megastone into form 30, a
	# Fire type, its attack and speed 200, with Intimidate.
	var species := WgSpecies.new()
	species.id = &"megamon"
	species.name = "Megamon"
	for form_id: int in [0, 30]:
		var form := WgSpeciesForm.new()
		form.form = form_id
		form.types.assign([&"normal"] if form_id == 0 else [&"fire"])
		for stat in WgPokemon.STATS:
			form.base_stats[stat] = 100
		if form_id == 30:
			form.base_stats[&"attack"] = 200
			form.base_stats[&"speed"] = 200
			form.abilities.assign([&"intimidate", &"intimidate", &"intimidate"])
		else:
			form.evolutions.append(
				{"species": &"", "form": 30, "conditions": [{"type": "mega", "value": "megastone"}]}
			)
		form.female_rate = -1.0
		species.forms.append(form)
	_world.species.register(species)
	for id: StringName in [&"mega_bracelet", &"mega_glasses", &"megastone", &"potion"]:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		if id in [&"mega_bracelet", &"mega_glasses"]:
			item.data = {"allows_mega": true}
		_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mega(level := 50, item := &"megastone") -> WgPokemon:
	return _world.make(&"megamon", [&"tackle", &"slash"], level, {"held_item": item})


func _trainer(level: int) -> WgTrainer:
	var trainer := WgTrainer.new()
	trainer.id = &"marie"
	trainer.title = "Scientist"
	trainer.name = "Marie"
	trainer.ai = level
	return trainer


## A battle of `own` against `foe`, started: a trainer's of AI `level`
## holding `bag`, or a wild one (`level` -1).
func _battle(own: Array, foe: Array, level := -1, bag := {}) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"trainer" if level >= 0 else &"wild")
	battle.config.critical_rates.assign([0])
	battle.setup.player = "Red"
	if level >= 0:
		battle.setup.trainers.assign([_trainer(level)])
		battle.setup.trainer_bags.assign([bag])
	battle.start()
	return battle


func _turn(battle: WgBattle, choice: WgBattleChoice) -> Array[WgBattleEvent]:
	var events := battle.choose(choice)
	events.append_array(battle.play_turn())
	return events


func _mega_choice(index := 0) -> WgBattleChoice:
	var choice := WgBattleChoice.use(index)
	choice.mega = true
	return choice


func _messages(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"form":
			found.append("form %s %s" % [event.battler.pokemon.species, event.what])
	return found


# --- Who may ----------------------------------------------------------------------


func test_a_pokemon_holding_its_stone_may_mega_evolve_once_its_trainer_holds_an_item_allowing_it(
) -> void:
	var battle := _battle([_mega()], [_world.make(&"plainmon")])
	var own: WgBattler = battle.sides[0][0]
	assert_bool(battle.can_mega_evolve(own)).is_false()
	_world.bag.add(&"potion")
	assert_bool(battle.can_mega_evolve(own)).is_false()
	_world.bag.add(&"mega_bracelet")
	assert_bool(battle.can_mega_evolve(own)).is_true()
	assert_str(String(BattleMega.tool_of(battle, own))).is_equal("mega_bracelet")
	own.held_item = &"potion"
	assert_bool(battle.can_mega_evolve(own)).is_false()
	own.held_item = &"megastone"
	own.hp = 0
	assert_bool(battle.can_mega_evolve(own)).is_false()


func test_a_wild_pokemon_never_mega_evolves() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _battle([_world.make(&"plainmon")], [_mega()])
	assert_bool(battle.can_mega_evolve(battle.sides[1][0])).is_false()
	var events := _turn(battle, WgBattleChoice.use(0))
	assert_array(_messages(events)).not_contains(["form megamon mega"])


# --- How -------------------------------------------------------------------------------


func test_it_mega_evolves_after_switches_and_items_before_moves_into_its_mega_form() -> void:
	_world.bag.add(&"mega_bracelet")
	# The foe faster: it still moves after the Mega Evolution.
	var battle := _battle([_mega()], [_world.make(&"plainmon", [&"tackle"], 60)])
	var own: WgBattler = battle.sides[0][0]
	var hp := own.hp
	var events := _turn(battle, _mega_choice())
	var told := _messages(events)
	var at := told.find("wg.battle.mega.reacting")
	assert_int(at).is_greater_equal(0)
	assert_array(told.slice(at, at + 3)).is_equal(
		["wg.battle.mega.reacting", "form megamon mega", "wg.battle.mega.evolved"]
	)
	assert_int(told.find("wg.battle.used.wild")).is_greater(at)
	var said := _event(events, "wg.battle.mega.reacting")
	assert_dict(said.values).is_equal(
		{"pokemon": "Megamon", "trainer": "Red", "item": "Megastone", "tool": "Mega Bracelet"}
	)
	var evolved := _event(events, "wg.battle.mega.evolved")
	assert_dict(evolved.values).is_equal({"pokemon": "Megamon", "species": "Megamon"})
	assert_int(own.form).is_equal(30)
	assert_bool(own.mega).is_true()
	assert_array(own.types).is_equal([&"fire"])
	assert_int(own.basis(&"attack")).is_equal(_mega_stat(&"attack"))
	assert_str(String(own.ability)).is_equal("intimidate")
	# Its HP as they were, less the foe's blow; its Pokémon keeps its form.
	assert_int(own.max_hp).is_equal(_world.make(&"megamon").max_hp())
	assert_int(own.hp).is_less(hp)
	assert_int(own.pokemon.form).is_equal(0)
	# Its new ability comes in as on entering: Intimidate scares the foe.
	assert_int(battle.sides[1][0].stages[&"attack"]).is_equal(-1)


func test_its_new_speed_counts_from_the_next_turn() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _battle([_mega()], [_world.make(&"plainmon", [&"tackle"], 60)])
	var told := _messages(_turn(battle, _mega_choice()))
	assert_int(told.find("wg.battle.used.wild")).is_less(told.find("wg.battle.used"))
	told = _messages(_turn(battle, WgBattleChoice.use(0)))
	assert_int(told.find("wg.battle.used")).is_less(told.find("wg.battle.used.wild"))


func test_a_mega_evolution_asked_that_cannot_happen_is_left_out() -> void:
	var battle := _battle([_mega()], [_world.make(&"plainmon")])
	var told := _messages(_turn(battle, _mega_choice()))
	assert_array(told).not_contains(["wg.battle.mega.reacting"])
	assert_bool(battle.sides[0][0].mega).is_false()


func test_once_a_battle_for_each_trainer_and_it_stays_mega_called_back() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _battle([_mega(), _mega()], [_world.make(&"plainmon", [&"splash"])])
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	_turn(battle, _mega_choice())
	assert_bool(battle.can_mega_evolve(first)).is_false()
	# An ability taken in battle (Trace's) goes as it leaves.
	first.ability = &"levitate"
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_bool(battle.can_mega_evolve(second)).is_false()
	var told := _messages(_turn(battle, _mega_choice()))
	assert_array(told).not_contains(["wg.battle.mega.reacting"])
	assert_bool(second.mega).is_false()
	# Back on the field: still in its Mega form, with its Mega ability.
	_turn(battle, WgBattleChoice.switch_to(0))
	assert_int(first.form).is_equal(30)
	assert_str(String(first.ability)).is_equal("intimidate")
	assert_array(first.types).is_equal([&"fire"])


func test_suppressed_it_mega_evolves_still_without_and_has_its_mega_ability_back_after() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _battle([_mega(), _mega()], [_world.make(&"plainmon", [&"splash"])])
	var first: WgBattler = battle.sides[0][0]
	first.add_effect(AbilitySuppressed.new())
	_turn(battle, _mega_choice())
	assert_int(first.form).is_equal(30)
	assert_str(String(first.ability)).is_empty()
	assert_str(String(first.own_ability)).is_equal("intimidate")
	_turn(battle, WgBattleChoice.switch_to(1))
	_turn(battle, WgBattleChoice.switch_to(1))
	assert_str(String(first.ability)).is_equal("intimidate")


func test_a_move_of_mega_moves_mega_evolves_with_no_stone_its_trainer_s_wish() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _battle([_mega(50, &"")], [_world.make(&"plainmon", [&"splash"])])
	var own: WgBattler = battle.sides[0][0]
	assert_bool(battle.can_mega_evolve(own)).is_false()
	battle.config.mega_moves = {"megamon": {"move": "slash", "form": 30}}
	assert_bool(battle.can_mega_evolve(own)).is_true()
	var events := _turn(battle, _mega_choice())
	assert_array(_messages(events)).contains(["wg.battle.mega.wish"])
	assert_array(_messages(events)).not_contains(["wg.battle.mega.reacting"])
	assert_int(own.form).is_equal(30)
	# Not knowing the move named: no Mega Evolution.
	var other := _battle([_mega(50, &"")], [_world.make(&"plainmon", [&"splash"])])
	other.config.mega_moves = {"megamon": {"move": "ember", "form": 30}}
	assert_bool(other.can_mega_evolve(other.sides[0][0])).is_false()


func test_in_a_double_the_player_mega_evolves_one_taken_back_the_other_may() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _world.battle(
		[_mega(), _mega()],
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	)
	battle.setup.double = true
	battle.setup.player = "Red"
	battle.start()
	var first: WgBattler = battle.sides[0][0]
	var second: WgBattler = battle.sides[0][1]
	battle.choose(_mega_choice())
	assert_bool(battle.can_mega_evolve(second)).is_false()
	assert_bool(battle.take_back()).is_true()
	battle.choose(WgBattleChoice.use(0))
	assert_bool(battle.can_mega_evolve(second)).is_true()
	battle.choose(_mega_choice())
	battle.play_turn()
	assert_bool(first.mega).is_false()
	assert_bool(second.mega).is_true()


func test_a_pokemon_that_may_not_asking_leaves_its_partner_free_to() -> void:
	_world.bag.add(&"mega_bracelet")
	var battle := _world.battle(
		[_mega(50, &""), _mega()],
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	)
	battle.setup.double = true
	battle.start()
	battle.choose(_mega_choice())
	assert_bool(battle.can_mega_evolve(battle.sides[0][1])).is_true()


func test_in_a_double_a_switch_comes_before_a_faster_mega_evolution() -> void:
	_world.bag.add(&"mega_bracelet")
	var bench := _world.make(&"plainmon", [&"splash"], 5)
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"], 5), _mega(90), bench],
		[_world.make(&"plainmon", [&"splash"], 5), _world.make(&"plainmon", [&"splash"], 5)]
	)
	battle.setup.double = true
	battle.setup.player = "Red"
	battle.start()
	battle.choose(WgBattleChoice.switch_to(2))
	battle.choose(_mega_choice())
	var events := battle.play_turn()
	var reacting := events.find_custom(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.mega.reacting"
	)
	var sent := events.find_custom(
		func(event: WgBattleEvent) -> bool:
			return event.battler != null and event.battler.pokemon == bench
	)
	assert_int(reacting).is_greater(sent)
	assert_int(sent).is_greater_equal(0)


# --- The AI ----------------------------------------------------------------------------


func test_a_trainer_s_ai_from_level_4_mega_evolves_whenever_it_can_with_its_own_item() -> void:
	var foe := _mega()
	var battle := _battle([_world.make(&"plainmon")], [foe], 4, {&"mega_glasses": 1})
	var told := _messages(_turn(battle, WgBattleChoice.use(0)))
	assert_array(told).contains(["wg.battle.mega.reacting.foe", "wg.battle.mega.evolved.foe"])
	assert_bool(battle.sides[1][0].mega).is_true()
	# Level 3 never; nor without its item.
	var lower := _battle([_world.make(&"plainmon")], [_mega()], 3, {&"mega_glasses": 1})
	_turn(lower, WgBattleChoice.use(0))
	assert_bool(lower.sides[1][0].mega).is_false()
	var bare := _battle([_world.make(&"plainmon")], [_mega()], 7, {})
	_turn(bare, WgBattleChoice.use(0))
	assert_bool(bare.sides[1][0].mega).is_false()


func test_a_trainer_s_ai_switching_does_not_mega_evolve() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_mega(), _mega()], 7, {&"mega_glasses": 1})
	var foe: WgBattler = battle.sides[1][0]
	var actions: Array[Dictionary] = [{"battler": foe, "choice": WgBattleChoice.switch_to(1)}]
	BattleMega.add_actions(battle, actions)
	assert_int(actions.size()).is_equal(1)
	actions = [{"battler": foe, "choice": WgBattleChoice.use(0)}]
	BattleMega.add_actions(battle, actions)
	assert_int(actions.size()).is_equal(2)
	assert_str(actions[1]["choice"].kind).is_equal("mega")


func test_an_ally_mega_evolves_with_its_own_bag_its_name_said_once_for_it() -> void:
	_world.bag.add(&"mega_bracelet")
	var setup := WgBattleSetup.wild(
		[_mega(), _mega()],
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])]
	)
	setup.kind = &"trainer"
	setup.double = true
	setup.player = "Red"
	setup.trainers.assign([_trainer(0)])
	setup.trainer_bags.assign([{}])
	var ally := _trainer(4)
	ally.name = "Lou"
	setup.allies.assign([ally])
	setup.ally_bags.assign([{&"mega_glasses": 1}])
	setup.trainer_indexes[0].assign([0, 1])
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	battle.start()
	var lou: WgBattler = battle.sides[0][1]
	assert_str(String(BattleMega.trainer_key(lou))).is_equal("ally")
	assert_str(String(BattleMega.tool_of(battle, lou))).is_equal("mega_glasses")
	# The player's and the ally's, each its own once.
	battle.choose(_mega_choice())
	var events := battle.play_turn()
	assert_bool(battle.sides[0][0].mega).is_true()
	assert_bool(lou.mega).is_true()
	var said: Array = events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.mega.reacting"
	)
	(
		assert_array(said.map(func(event: WgBattleEvent) -> String: return event.values["trainer"]))
		. contains_exactly_in_any_order(["Red", "Lou"])
	)


func test_rayquaza_mega_evolves_knowing_dragon_ascent_by_default() -> void:
	assert_dict(WgBattleConfig.new().mega_moves).is_equal(
		{"rayquaza": {"move": "dragon_ascent", "form": 30}}
	)


func test_a_trainer_s_mega_evolution_names_the_trainer_and_its_item() -> void:
	var battle := _battle([_world.make(&"plainmon")], [_mega()], 4, {&"mega_glasses": 1})
	var events := _turn(battle, WgBattleChoice.use(0))
	var said := _event(events, "wg.battle.mega.reacting.foe")
	assert_str(str(said.values["trainer"])).is_equal("Marie")
	assert_str(str(said.values["tool"])).is_equal("Mega Glasses")


func test_two_foes_of_one_trainer_mega_evolve_once() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"splash"]), _world.make(&"plainmon", [&"splash"])],
		[_mega(), _mega()],
		1,
		&"trainer"
	)
	battle.setup.double = true
	battle.setup.player = "Red"
	battle.setup.trainers.assign([_trainer(4)])
	battle.setup.trainer_bags.assign([{&"mega_glasses": 1}])
	battle.start()
	battle.choose(WgBattleChoice.use(0))
	battle.choose(WgBattleChoice.use(0))
	var told := _messages(battle.play_turn())
	assert_int(told.count("wg.battle.mega.evolved.foe")).is_equal(1)
	assert_int(battle.sides[1].filter(func(b: WgBattler) -> bool: return b.mega).size()).is_equal(1)


func _mega_stat(stat: StringName) -> int:
	var made := _mega()
	made.form = 30
	return made.stat(stat)


func _event(events: Array[WgBattleEvent], key: String) -> WgBattleEvent:
	for event in events:
		if event.key == key:
			return event
	return null
