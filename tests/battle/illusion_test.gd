extends GdUnitTestSuite

# Illusion (design 41, batch 41): its holder shows itself as the last of
# its party standing, until a move of another hurts it, it leaves the
# field or its ability changes.

const World := preload("res://tests/support/battle_world.gd")
const BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const BattleIllusion := preload("res://addons/wildgrass/battle/battle_illusion.gd")
const BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species := &"plainmon", ability := &"", moves: Array = [&"splash"]) -> WgPokemon:
	return _world.make(species, moves, 50, {"ability": ability})


## The last of a party: a female Leafmon in a Great Ball.
func _last() -> WgPokemon:
	var last := _mon(&"leafmon")
	last.gender = WgPokemon.Gender.FEMALE
	last.ball = &"great_ball"
	return last


## A wild battle started (a double if `double`); its start's events kept in
## `battle.events`.
func _battle(own: Array, foe: Array, double := false) -> WgBattle:
	var battle := _world.battle(own, foe, 1, &"wild")
	battle.setup.double = double
	battle.config.critical_rates.assign([0])
	battle.events.append_array(battle.start())
	return battle


## The messages' keys, the banners ("ability illusion") and the looks
## shown ("form leafmon").
static func _told(events: Array[WgBattleEvent]) -> Array[String]:
	var found: Array[String] = []
	for event in events:
		if event.kind == &"message":
			found.append(event.key)
		elif event.kind == &"ability":
			found.append("ability %s" % event.what)
		elif event.kind == &"form":
			found.append("form %s" % (event.values["look"] as WgPokemon).species)
		elif event.kind == &"send_out":
			found.append("send_out %d" % event.battler.side)
	return found


func test_illusion_shows_the_last_of_its_party_as_it_comes_out() -> void:
	var last := _last()
	var battle := _battle([_mon(&"plainmon", &"illusion"), _mon(&"aquamon"), last], [_mon()])
	var own := battle.active(0)
	assert_object(own.illusion).is_same(last)
	assert_str(own.name()).is_equal(last.display_name())
	assert_int(own.gender()).is_equal(WgPokemon.Gender.FEMALE)
	assert_object(own.shown_like()).is_same(last)
	assert_array(own.types).contains_exactly([&"normal"])
	var values := own.look_values()
	assert_str(values["name"]).is_equal(last.display_name())
	assert_bool(values["ball"] == &"great_ball").is_true()
	# Its look before it is sent out, its name in the words sending it.
	var told := _told(battle.events)
	assert_int(told.find("form leafmon")).is_greater_equal(0)
	assert_int(told.find("form leafmon")).is_less(told.find("send_out 0"))
	own.form = 1
	assert_int(own.shown_form()).is_equal(last.form)
	for event in battle.events:
		if event.kind == &"message" and event.key.begins_with("wg.battle.go"):
			assert_str(event.values["pokemon"]).is_equal(last.display_name())


func test_illusion_takes_none_when_its_holder_is_the_last_standing() -> void:
	var alone := _battle([_mon(&"plainmon", &"illusion")], [_mon()])
	assert_object(alone.active(0).illusion).is_null()
	var fainted := _last()
	fainted.hp = 0
	var last_down := _battle([_mon(&"plainmon", &"illusion"), fainted], [_mon()])
	assert_object(last_down.active(0).illusion).is_null()
	assert_array(_told(last_down.events)).not_contains(["form leafmon"])
	var plain := _battle([_mon(), _last()], [_mon()])
	assert_object(plain.active(0).illusion).is_null()


func test_illusion_reads_its_own_trainer_s_party_only() -> void:
	var battle := _world.battle([_mon(&"plainmon", &"illusion"), _last()], [_mon()], 1, &"wild")
	(battle.sides[0][1] as WgBattler).trainer_index = 1
	battle.start()
	assert_object(battle.active(0).illusion).is_null()


func test_illusion_takes_none_with_its_last_out_beside_it() -> void:
	var battle := _battle([_mon(&"plainmon", &"illusion"), _last()], [_mon(), _mon()], true)
	assert_object(battle.active(0).illusion).is_null()


func test_illusion_passes_over_an_egg() -> void:
	var last := _last()
	var egg := _mon(&"aquamon")
	egg.steps_left = 100
	var battle := _battle([_mon(&"plainmon", &"illusion"), last, egg], [_mon()])
	assert_object(battle.active(0).illusion).is_same(last)


func test_a_foe_s_move_breaks_the_illusion() -> void:
	var own_mon := _mon(&"plainmon", &"illusion")
	var battle := _battle([own_mon, _last()], [_mon(&"plainmon", &"", [&"tackle"])])
	var own := battle.active(0)
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.use(0)))
	events.append_array(battle.play_turn())
	assert_object(own.illusion).is_null()
	var told := _told(events)
	var banner := told.find("ability illusion")
	assert_int(banner).is_greater_equal(0)
	assert_array(told.slice(banner, banner + 3)).contains_exactly(
		["ability illusion", "form plainmon", "wg.battle.illusion_off"]
	)
	for event in events:
		if event.kind == &"message" and event.key == "wg.battle.illusion_off":
			assert_str(event.values["pokemon"]).is_equal(own_mon.display_name())


func test_the_illusion_holds_against_its_own_move_or_no_move() -> void:
	var battle := _battle([_mon(&"plainmon", &"illusion"), _last()], [_mon()])
	var own := battle.active(0)
	var foe := battle.active(1)
	var tackle := battle.moves.find(&"tackle")
	BattleIllusion.after_blow(battle, own, tackle, own)
	BattleIllusion.after_blow(battle, foe, null, own)
	assert_object(own.illusion).is_not_null()
	BattleIllusion.after_blow(battle, foe, tackle, own)
	assert_object(own.illusion).is_null()


func test_leaving_the_field_drops_it_unsaid_and_coming_back_takes_it_again() -> void:
	var last := _last()
	var battle := _battle([_mon(&"plainmon", &"illusion"), _mon(&"aquamon"), last], [_mon()])
	var own := battle.active(0)
	battle.events.clear()
	var events: Array[WgBattleEvent] = []
	events.append_array(battle.choose(WgBattleChoice.switch_to(1)))
	events.append_array(battle.play_turn())
	assert_object(own.illusion).is_null()
	var told := _told(events)
	assert_bool(told.has("form plainmon")).is_true()
	assert_bool(told.has("wg.battle.illusion_off")).is_false()
	events.clear()
	events.append_array(battle.choose(WgBattleChoice.switch_to(0)))
	events.append_array(battle.play_turn())
	assert_object(own.illusion).is_same(last)


func test_an_ability_change_breaks_the_illusion() -> void:
	var battle := _battle([_mon(&"plainmon", &"illusion"), _last()], [_mon()])
	var own := battle.active(0)
	battle.events.clear()
	BattleAbilities.change_ability(battle, own, &"simple")
	assert_object(own.illusion).is_null()
	assert_array(_told(battle.events)).contains_exactly(
		["ability simple", "form plainmon", "wg.battle.illusion_off"]
	)
	# Without one, nothing.
	battle.events.clear()
	BattleAbilities.change_ability(battle, own, &"illusion")
	assert_array(_told(battle.events)).not_contains(["wg.battle.illusion_off"])


func test_an_ability_given_or_swapped_by_a_move_breaks_the_illusion() -> void:
	var battle := _battle([_mon(&"plainmon", &"illusion"), _last()], [_mon()])
	var own := battle.active(0)
	battle.events.clear()
	BattleAbilities.give_ability(
		battle, own, &"simple", "wg.battle.acquired", {"pokemon": own.name(), "ability": "Simple"}
	)
	assert_object(own.illusion).is_null()
	var told := _told(battle.events)
	assert_int(told.find("wg.battle.illusion_off")).is_greater(told.find("wg.battle.acquired"))
	var swapped := _battle([_mon(&"plainmon", &"illusion"), _last()], [_mon()])
	var holder := swapped.active(0)
	var foe := swapped.active(1)
	swapped.events.clear()
	BattleAbilities.swap_abilities(swapped, foe, holder)
	assert_object(holder.illusion).is_null()
	told = _told(swapped.events)
	assert_int(told.find("wg.battle.illusion_off")).is_greater(
		told.find("wg.battle.swapped_abilities")
	)


func test_a_trainer_s_words_and_its_bar_show_the_illusion() -> void:
	var last := _last()
	var holder := _mon(&"plainmon", &"illusion")
	holder.gender = WgPokemon.Gender.MALE
	var battle := _battle([holder, last], [_mon()])
	var own := battle.active(0)
	assert_str(BattleTrainer._species(own)).is_equal(last.species_data().name)
	var bar := WgBattleBar.new()
	var named := Label.new()
	named.name = "Name"
	bar.add_child(named)
	var gender := Label.new()
	gender.name = "Gender"
	bar.add_child(gender)
	bar.show_battler(own, -1, own.look_values())
	assert_str(named.text).is_equal(last.display_name())
	assert_str(gender.text).is_equal(bar.female_text)
	# Once it wore off, a look as it was made still shows the illusion.
	var kept := own.look_values()
	own.illusion = null
	bar.show_battler(own, -1, kept)
	assert_str(named.text).is_equal(last.display_name())
	assert_str(gender.text).is_equal(bar.female_text)
	bar.show_battler(own, -1, own.look_values())
	assert_str(named.text).is_equal(own.pokemon.display_name())
	bar.free()


func test_transform_copies_a_disguised_target_s_look_and_its_holder_s_types() -> void:
	var last := _last()
	var copier := _mon(&"aquamon", &"", [&"transform"])
	var battle := _battle([copier], [_mon(&"plainmon", &"illusion", [&"splash"]), last])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_object(foe.illusion).is_same(last)
	battle.choose(WgBattleChoice.use(0))
	battle.play_turn()
	assert_bool(own.is_transformed()).is_true()
	assert_object(own.shown_like()).is_same(last)
	assert_int(own.gender()).is_equal(WgPokemon.Gender.FEMALE)
	assert_array(own.types).contains_exactly([&"normal"])
	assert_str(own.name()).is_equal(copier.display_name())
