extends GdUnitTestSuite

# The held items of the later games, the second batch: Mirror Herb, Blunder
# Policy, Ability Shield, Utility Umbrella, Loaded Dice, Booster Energy.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const Statuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const HealWeather := preload("res://addons/wildgrass/battle/procedures/heal_weather.gd")
const MultiHit := preload("res://addons/wildgrass/battle/procedures/multi_hit.gd")
const TwoTurns := preload("res://addons/wildgrass/battle/procedures/solar_beam.gd")
const Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")

const ITEMS: Array[StringName] = [
	&"mirror_herb",
	&"blunder_policy",
	&"ability_shield",
	&"utility_umbrella",
	&"loaded_dice",
	&"booster_energy",
]

var _world: World


func before_test() -> void:
	_world = World.new(self)
	for id in ITEMS:
		var item := WgItem.new()
		item.id = id
		item.name = String(id).capitalize()
		_world.items.register(item)
	var status := WgMove.Category.STATUS
	var physical := WgMove.Category.PHYSICAL
	_world._move(&"wild_swing", &"normal", physical, 40, {"accuracy": 1})
	_world._move(&"fissure", &"ground", physical, 1, {"accuracy": 30, "effect": &"ohko"})
	_world._move(&"boom", &"normal", physical, 1, {"accuracy": 0, "effect": &"explosion"})
	_world._move(&"worry_seed", &"normal", status, 0, {"accuracy": 0, "effect": &"worry_seed"})
	_world._move(&"role_play", &"psychic", status, 0, {"accuracy": 0, "effect": &"role_play"})


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(item := &"", moves: Array = [&"splash"], ability := &"", level := 50) -> WgPokemon:
	return _world.make(&"plainmon", moves, level, {"held_item": item, "ability": ability})


## A started battle, no critical hit, the player's first faster.
func _battle(own: Array, foe: Array, kind := &"trainer") -> WgBattle:
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.config.random_min = 100
	battle.start()
	battle.events.clear()
	for battler: WgBattler in battle.fighting():
		battler.set_basis(&"speed", 500 if battler.side == 0 else 100)
	return battle


func _turn(battle: WgBattle, slot := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(slot)))
	events.append_array(battle.play_turn())
	return _told(events)


## The messages' keys and the banners ("item 0 mirror_herb").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"item":
			found.append("item %d %s" % [event.battler.side, event.what])
	return found


func _own(battle: WgBattle) -> WgBattler:
	return battle.sides[0][0]


func _foe(battle: WgBattle) -> WgBattler:
	return battle.sides[1][0]


func _move(id: StringName) -> WgMove:
	return _world.moves.find(id)


func _procedure(id: StringName) -> WgMoveProcedure:
	return _world.battles.procedure_for(_move(id))


# --- Mirror Herb ---------------------------------------------------------------


func test_mirror_herb_takes_a_foe_s_rises_once_its_action_is_over() -> void:
	var battle := _battle([_mon(&"", [&"swords_dance"])], [_mon(&"mirror_herb")])
	var foe := _foe(battle)
	var told := _turn(battle)
	var banner := told.find("item 1 mirror_herb")
	assert_int(banner).is_greater(told.find("wg.battle.stat.attack.rose_sharply"))
	assert_str(told[banner + 1]).is_equal("wg.battle.mirror_herb.foe")
	assert_int(foe.stages[&"attack"]).is_equal(2)
	assert_str(foe.held_item + foe.kept_item).is_empty()


func test_mirror_herb_takes_only_what_rose() -> void:
	var battle := _battle([_mon()], [_mon(&"mirror_herb")])
	var own := _own(battle)
	var foe := _foe(battle)
	own.stages[&"attack"] = 5
	battle._acting = own
	Statuses.change_stage(battle, own, &"attack", 2, own)
	Statuses.change_stage(battle, own, &"speed", 1, own)
	Statuses.change_stage(battle, own, &"defense", -1, own)
	assert_str(foe.held_item).is_equal("mirror_herb")
	battle._acting = null
	BattleField.item_of(battle, foe).on_post_action_event(battle)
	assert_int(foe.stages[&"attack"]).is_equal(1)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	assert_int(foe.stages[&"defense"]).is_equal(0)
	assert_str(foe.held_item).is_empty()


func test_mirror_herb_acts_at_once_outside_an_action() -> void:
	var battle := _battle([_mon()], [_mon(&"mirror_herb")])
	Statuses.change_stage(battle, _own(battle), &"speed", 1, _own(battle))
	assert_int(_foe(battle).stages[&"speed"]).is_equal(1)
	assert_str(_foe(battle).held_item).is_empty()


func test_mirror_herb_is_kept_on_a_drop_or_its_own_side_s_rise() -> void:
	var battle := _battle([_mon()], [_mon(&"mirror_herb")])
	var foe := _foe(battle)
	Statuses.change_stage(battle, _own(battle), &"attack", -1)
	Statuses.change_stage(battle, foe, &"attack", 1, foe)
	assert_str(foe.held_item).is_equal("mirror_herb")
	assert_int(foe.stages[&"attack"]).is_equal(1)


func test_two_mirror_herbs_do_not_copy_each_other() -> void:
	var battle := _battle([_mon(&"mirror_herb")], [_mon(&"mirror_herb")])
	var own := _own(battle)
	var foe := _foe(battle)
	Statuses.change_stage(battle, own, &"speed", 1, own)
	assert_int(own.stages[&"speed"]).is_equal(1)
	assert_int(foe.stages[&"speed"]).is_equal(1)
	assert_str(own.held_item).is_equal("mirror_herb")
	assert_str(foe.held_item).is_empty()
	# Its next rises are seen again.
	assert_bool(foe.copying_rises).is_false()


# --- Blunder Policy ------------------------------------------------------------


## The player's `move` played on a foe it misses: what was told.
func _missed(battle: WgBattle, slot := 0) -> Array[String]:
	_own(battle).stages[&"accuracy"] = -6
	return _turn(battle, slot)


func test_blunder_policy_raises_the_speed_by_two_after_a_miss_then_is_used_up() -> void:
	var battle := _battle([_mon(&"blunder_policy", [&"wild_swing"])], [_mon()])
	var own := _own(battle)
	var told := _missed(battle)
	var avoided := told.find("wg.battle.avoided.foe")
	assert_int(avoided).is_greater(-1)
	assert_str(told[avoided + 1]).is_equal("item 0 blunder_policy")
	assert_int(own.stages[&"speed"]).is_equal(2)
	assert_str(own.held_item + own.kept_item).is_empty()


func test_blunder_policy_is_kept_after_a_hit_a_ko_move_a_foe_s_miss_or_at_the_top() -> void:
	var battle := _battle(
		[_mon(&"blunder_policy", [&"tackle", &"fissure", &"wild_swing"], &"", 60)],
		[_mon(&"", [&"wild_swing"], &"", 60)]
	)
	var own := _own(battle)
	_foe(battle).stages[&"accuracy"] = -6
	_turn(battle)
	assert_str(own.held_item).is_equal("blunder_policy")
	var procedure := battle.procedures.procedure_for(_move(&"fissure"))
	battle.config.ohko_chance = 1
	var why := &""
	for count in 20:
		why = procedure.reach(battle, own, _foe(battle), _move(&"fissure"))
		if why == &"accuracy":
			break
	assert_str(why).is_equal("accuracy")
	assert_str(own.held_item).is_equal("blunder_policy")
	own.stages[&"speed"] = 6
	assert_array(_missed(battle, 2)).contains(["wg.battle.avoided.foe"])
	assert_str(own.held_item).is_equal("blunder_policy")


func test_blunder_policy_is_kept_when_the_target_could_not_be_hit() -> void:
	var battle := _battle([_mon(&"blunder_policy", [&"tackle"])], [_mon()])
	var own := _own(battle)
	var ghost: Array[StringName] = [&"ghost"]
	_foe(battle).set_types(ghost)
	assert_array(_turn(battle)).contains(["wg.battle.no_effect.foe"])
	assert_str(own.held_item).is_equal("blunder_policy")
	# A one-hit KO on a higher level cannot hit.
	var normal: Array[StringName] = [&"normal"]
	_foe(battle).set_types(normal)
	var swing := _move(&"wild_swing").duplicate() as WgMove
	swing.effect = &"ohko"
	own.level = 1
	var procedure := battle.procedures.procedure_for(swing)
	assert_str(procedure.reach(battle, own, _foe(battle), _move(&"wild_swing"))).is_equal(
		"accuracy"
	)
	assert_str(own.held_item).is_equal("blunder_policy")


# --- Ability Shield ------------------------------------------------------------


func test_ability_shield_keeps_its_holder_s_ability_from_being_ignored() -> void:
	var battle := _battle(
		[_mon(&"", [&"growl"], &"mold_breaker")],
		[_mon(&"ability_shield", [&"splash"], &"clear_body")]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(BattleAbilities.breaks_the_mold(battle, own, foe)).is_false()
	# No banner of an ability that ignores nothing.
	assert_array(battle.events).is_empty()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own, _move(&"growl"))).is_false()
	battle.mold_breaking_user = own
	assert_bool(BattleAbilities.breaks_the_mold(battle, own, foe)).is_false()
	battle.mold_breaking_user = null
	foe.held_item = &""
	assert_bool(BattleAbilities.breaks_the_mold(battle, own, foe)).is_true()
	assert_bool(Statuses.change_stage(battle, foe, &"attack", -1, own, _move(&"growl"))).is_true()


func test_ability_shield_keeps_damp_and_unaware_against_a_mold_breaker() -> void:
	for item: StringName in [&"ability_shield", &""]:
		var battle := _battle(
			[_mon(&"", [&"mind_blown"], &"mold_breaker")], [_mon(item, [&"splash"], &"damp", 100)]
		)
		var told := _turn(battle)
		assert_bool("wg.battle.failed" in told).is_equal(not item.is_empty())
		var own := _own(battle)
		var foe := _foe(battle)
		foe.ability = &"unaware"
		own.stages[&"accuracy"] = -6
		var chance := BattleFormulas.chance_of_hit(battle, own, foe, _move(&"tackle"))
		assert_bool(chance == 100.0).is_equal(not item.is_empty())


func test_ability_shield_keeps_an_explosion_a_weight_and_a_veil_from_a_mold_breaker() -> void:
	for item: StringName in [&"ability_shield", &""]:
		var kept := not item.is_empty()
		var battle := _battle(
			[_mon(&"", [&"boom", &"psychic_noise"], &"mold_breaker")],
			[_mon(item, [&"splash"], &"damp", 100)]
		)
		var own := _own(battle)
		var foe := _foe(battle)
		assert_bool("wg.battle.heal_blocked.foe" in _turn(battle, 1)).is_true()
		foe.effect(&"heal_block").kill()
		foe.ability = &"aroma_veil"
		assert_bool("wg.battle.heal_blocked.foe" in _turn(battle, 1)).is_equal(not kept)
		# Light Metal halves the weight: a mold breaker feels the whole of it.
		own.set_weight(40.0)
		foe.set_weight(40.0)
		var kick := WgMove.new()
		for effect: StringName in [&"low_kick", &"heavy_slam"]:
			kick.effect = effect
			var procedure := battle.procedures.procedure_for(kick)
			foe.ability = &""
			var whole := procedure.power_of(battle, own, foe, kick)
			foe.ability = &"light_metal"
			var felt := procedure.power_of(battle, own, foe, kick)
			assert_bool(felt == whole).is_equal(not kept)
		foe.ability = &"damp"
		_turn(battle)
		assert_bool(own.is_alive()).is_equal(kept)


func test_ability_shield_keeps_its_holder_s_ability_from_being_changed() -> void:
	var battle := _battle(
		[_mon(&"", [&"gastro_acid", &"worry_seed"], &"sturdy")],
		[_mon(&"ability_shield", [&"splash"], &"static")]
	)
	var own := _own(battle)
	var foe := _foe(battle)
	assert_array(_turn(battle)).contains(["wg.battle.no_effect.foe"])
	assert_str(foe.ability).is_equal("static")
	_turn(battle, 1)
	assert_str(foe.ability).is_equal("static")
	foe.acted = true
	battle.procedures.procedure_for(_move(&"core_enforcer")).deal_effect(
		battle, own, _move(&"core_enforcer"), [foe] as Array[WgBattler]
	)
	assert_str(foe.ability).is_equal("static")
	# Its own Role Play is kept off too; its ability can be copied.
	assert_bool(BattleAbilities.can_change(foe, own)).is_false()
	assert_bool(BattleAbilities.can_change(own, foe)).is_true()
	foe.held_item = &""
	_turn(battle, 1)
	assert_str(foe.ability).is_equal("insomnia")
	_turn(battle)
	assert_str(foe.ability).is_empty()
	# Too late once suppressed.
	foe.held_item = &"ability_shield"
	assert_str(foe.ability).is_empty()


func test_ability_shield_keeps_a_trace_from_copying() -> void:
	for item: StringName in [&"ability_shield", &""]:
		var battle := _world.battle(
			[_mon(item, [&"splash"], &"trace")], [_mon(&"", [&"splash"], &"static")]
		)
		battle.start()
		assert_str(_own(battle).ability).is_equal("static" if item.is_empty() else "trace")


# --- Utility Umbrella ----------------------------------------------------------


func test_utility_umbrella_keeps_the_sun_and_the_rain_off_its_holder() -> void:
	var battle := _battle([_mon(&"utility_umbrella")], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	for weather: StringName in [&"sunny", &"hardsun", &"rain", &"hardrain"]:
		battle.weather = Weather.new(weather, 5)
		battle.weather.current_battle = battle
		assert_str(BattleField.weather_felt(battle, own)).is_empty()
		assert_str(BattleField.weather_felt(battle, foe)).is_not_empty()
		assert_str(BattleField.weather_felt(battle)).is_not_empty()
		var type := &"fire" if weather in [&"sunny", &"hardsun"] else &"water"
		var move := _move(&"tackle").duplicate() as WgMove
		move.type = type
		var effect := battle.weather
		assert_float(effect.mod1_multiplier(foe, own, move, false)).is_equal(1.0)
		assert_float(effect.mod1_multiplier(own, foe, move, false)).is_equal(1.5)
	for weather: StringName in [&"sandstorm", &"hail"]:
		battle.weather = Weather.new(weather, 5)
		assert_str(BattleField.weather_felt(battle, own)).is_equal(weather)
	battle.weather = Weather.new(&"rain", 5)
	own.ability = &"klutz"
	assert_str(BattleField.weather_felt(battle, own)).is_equal("rain")


func test_utility_umbrella_holds_back_its_holder_s_weather_moves() -> void:
	var battle := _battle([_mon(&"utility_umbrella")], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	battle.weather = Weather.new(&"sunny", 5)
	var ball := _move(&"weather_ball")
	assert_str(_procedure(&"weather_ball").played_move(battle, own, ball).type).is_equal(ball.type)
	assert_str(_procedure(&"weather_ball").played_move(battle, foe, ball).type).is_equal("fire")
	var beam := _move(&"solar_beam")
	var solar := _procedure(&"solar_beam") as TwoTurns
	assert_bool(solar.shortcut(battle, own, beam)).is_false()
	assert_bool(solar.shortcut(battle, foe, beam)).is_true()
	_procedure(&"growth").deal_stats(battle, own, _move(&"growth"), [own] as Array[WgBattler])
	assert_int(own.stages[&"attack"]).is_equal(1)
	var synthesis := WgMove.new()
	synthesis.effect = &"heal_weather"
	var heal := battle.procedures.procedure_for(synthesis) as HealWeather
	@warning_ignore("integer_division")
	assert_int(heal.amount_of(battle, own, synthesis)).is_equal(own.max_hp / 2)
	assert_int(heal.amount_of(battle, foe, synthesis)).is_equal(foe.max_hp * 2 / 3)
	battle.weather = Weather.new(&"rain", 5)
	assert_int(solar.power_of(battle, own, foe, beam)).is_equal(beam.power)
	# The rain a target under it feels does not guide the thunder.
	var thunder := _move(&"thunder")
	assert_float(_procedure(&"thunder").chance_of_hit(battle, foe, own, thunder)).is_greater(0.0)
	assert_float(_procedure(&"thunder").chance_of_hit(battle, own, foe, thunder)).is_equal(-1.0)
	var storm := thunder.duplicate() as WgMove
	storm.effect = &"genies_storm"
	var storms := battle.procedures.procedure_for(storm)
	assert_float(storms.chance_of_hit(battle, foe, own, storm)).is_greater(0.0)
	assert_float(storms.chance_of_hit(battle, own, foe, storm)).is_equal(-1.0)


func test_utility_umbrella_holds_back_its_holder_s_weather_abilities() -> void:
	for case: Array in [[&"chlorophyll", &"sunny"], [&"swift_swim", &"rain"]]:
		var battle := _battle(
			[_mon(&"utility_umbrella", [&"splash"], case[0])], [_mon(&"", [&"splash"], case[0])]
		)
		battle.weather = Weather.new(case[1], 5)
		var own := BattleField.ability_of(battle, _own(battle))
		var foe := BattleField.ability_of(battle, _foe(battle))
		assert_float(own.stat_modifier(&"speed")).is_equal(1.0)
		assert_float(foe.stat_modifier(&"speed")).is_equal(2.0)
	for item: StringName in [&"utility_umbrella", &""]:
		var battle := _battle([_mon(item, [&"splash"], &"solar_power")], [_mon()])
		battle.weather = Weather.new(&"sunny", 5)
		var own := _own(battle)
		BattleField.ability_of(battle, own).on_end_turn_event(battle)
		assert_bool(own.hp == own.max_hp).is_equal(not item.is_empty())


func test_utility_umbrella_leaves_orichalcum_pulse_its_strength() -> void:
	var battle := _battle([_mon(&"utility_umbrella", [&"splash"], &"orichalcum_pulse")], [_mon()])
	battle.weather = Weather.new(&"sunny", 5)
	var own := _own(battle)
	var pulse := BattleField.ability_of(battle, own)
	var factor := pulse.attack_multiplier(own, _foe(battle), _move(&"tackle"), &"attack")
	assert_float(factor).is_greater(1.3)


func test_utility_umbrella_changes_the_form_of_a_cherrim_that_gets_or_loses_it() -> void:
	var made := WgSpecies.new()
	made.id = &"cherrymon"
	made.name = "Cherrymon"
	for id in 2:
		var shape := WgSpeciesForm.new()
		shape.form = id
		shape.types.assign([&"grass"])
		for stat in WgPokemon.STATS:
			shape.base_stats[stat] = 50
		made.forms.append(shape)
	_world.species.register(made)
	var cherrim := _world.make(&"cherrymon", [&"splash"], 50, {"ability": &"flower_gift"})
	var battle := _battle([cherrim], [_mon()])
	var own := _own(battle)
	Weather.start(battle, &"sunny", null)
	assert_int(own.form).is_equal(1)
	BattleItems.change_item(battle, own, &"utility_umbrella", null, null)
	assert_int(own.form).is_equal(0)
	assert_float(BattleField.ability_of(battle, own).stat_modifier(&"attack")).is_equal(1.0)
	# Another's item changes nothing.
	BattleItems.change_item(battle, _foe(battle), &"", own, null)
	assert_int(own.form).is_equal(0)
	BattleItems.change_item(battle, own, &"", null, null)
	assert_int(own.form).is_equal(1)


func test_utility_umbrella_lets_leaf_guard_s_holder_fall_asleep_in_the_sun() -> void:
	for item: StringName in [&"utility_umbrella", &""]:
		for known: StringName in [&"splash", &"rest"]:
			var battle := _battle(
				[_mon(&"", [&"yawn", &"splash"])], [_mon(item, [known], &"leaf_guard")]
			)
			battle.weather = Weather.new(&"sunny", 9)
			var foe := _foe(battle)
			foe.hp = 1
			# Yawn alone, then Rest alone.
			_turn(battle, 0 if known == &"splash" else 1)
			var slept := foe.effect(&"drowsiness") != null or foe.status == &"sleep"
			assert_bool(slept).is_equal(not item.is_empty())


# --- Loaded Dice ---------------------------------------------------------------


func test_loaded_dice_makes_a_multi_hit_move_strike_four_or_five_times() -> void:
	var battle := _battle([_mon(&"loaded_dice")], [_mon()])
	var own := _own(battle)
	var procedure := _procedure(&"bullet_seed") as MultiHit
	var counts := {}
	for draw in 200:
		var blows: int = procedure.blows(battle, own, _move(&"bullet_seed"))
		counts[blows] = int(counts.get(blows, 0)) + 1
	assert_array(counts.keys()).contains_exactly_in_any_order([4, 5])
	assert_int(counts[4]).is_between(70, 130)
	own.ability = &"skill_link"
	for draw in 20:
		assert_int(procedure.blows(battle, own, _move(&"bullet_seed"))).is_equal(5)
	own.ability = &""
	battle.config.multi_hit_counts.assign([3])
	assert_int(procedure.blows(battle, own, _move(&"bullet_seed"))).is_equal(3)
	var kick := _procedure(&"double_kick") as MultiHit
	assert_int(kick.blows(battle, own, _move(&"double_kick"))).is_equal(2)


# --- Booster Energy ------------------------------------------------------------


func test_booster_energy_can_neither_be_taken_from_nor_given_to_a_paradox_pokemon() -> void:
	var battle := _battle([_mon(&"booster_energy", [&"trick", &"thief"])], [_mon()])
	var own := _own(battle)
	var foe := _foe(battle)
	assert_bool(BattleItems.can_lose(battle, own, foe)).is_true()
	assert_bool(BattleItems.can_receive(battle, foe, &"booster_energy")).is_true()
	# A Paradox Pokémon by its config: given nothing by Trick.
	var kept: Array = ["booster_energy", "silk_scarf"]
	battle.config.held_by_species["plainmon"] = kept
	assert_bool(BattleItems.can_lose(battle, own, foe)).is_false()
	assert_bool(BattleItems.can_receive(battle, foe, &"booster_energy")).is_false()
	# Only the items of `NEVER_GIVEN` are kept from being received.
	assert_bool(BattleItems.can_receive(battle, foe, &"silk_scarf")).is_true()
	battle.config.held_by_species.erase("plainmon")
	assert_array(_turn(battle)).contains(["wg.battle.switched_items"])
	assert_str(foe.held_item).is_equal("booster_energy")
	battle.config.held_by_species["plainmon"] = kept
	_turn(battle)
	_turn(battle, 1)
	assert_str(foe.held_item).is_equal("booster_energy")


func test_a_move_or_an_ability_does_not_give_a_paradox_pokemon_booster_energy() -> void:
	# The taker or the one given is a Paradox Pokémon; the one losing is not.
	for id: StringName in [&"trick", &"bestow", &"thief"]:
		var giver := &"" if id == &"thief" else &"booster_energy"
		var other := &"booster_energy" if id == &"thief" else &""
		var battle := _battle([_mon(giver, [id])], [_mon(other)])
		var taker := _own(battle) if id == &"thief" else _foe(battle)
		var loser := _foe(battle) if id == &"thief" else _own(battle)
		taker.pokemon.species = &"iron_hands"
		_turn(battle)
		assert_str(taker.held_item).is_empty()
		assert_str(loser.held_item).is_equal("booster_energy")


func test_an_ability_does_not_give_a_paradox_pokemon_booster_energy() -> void:
	for id: StringName in [&"magician", &"symbiosis"]:
		for paradox: bool in [true, false]:
			var battle := _battle(
				[_mon(&"", [&"tackle"], id), _mon()],
				[_mon(&"booster_energy", [&"splash"], &"", 100)]
			)
			var own := _own(battle)
			var foe := _foe(battle)
			var taker := own
			if id == &"symbiosis":
				taker = battle.sides[0][1]
				taker.position = 1
				own.held_item = &"booster_energy"
			if paradox:
				taker.pokemon.species = &"iron_hands"
			var effect := BattleField.ability_of(battle, own)
			if id == &"symbiosis":
				effect.on_post_item_change(battle, taker, &"", null, null)
			else:
				effect.on_post_damage(battle, foe, 1, own, _move(&"tackle"))
			assert_str(taker.held_item).is_equal("" if paradox else "booster_energy")


func test_the_paradox_pokemon_keep_booster_energy_for_good() -> void:
	var kept := WgBattleConfig.new().held_by_species
	var holders := kept.keys().filter(
		func(species: String) -> bool: return "booster_energy" in kept[species]
	)
	assert_int(holders.size()).is_equal(16)
	assert_array(holders).contains(["great_tusk", "iron_leaves", "walking_wake", "iron_valiant"])
	assert_array(holders).not_contains(["koraidon", "miraidon"])
