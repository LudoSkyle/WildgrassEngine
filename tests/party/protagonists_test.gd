extends GdUnitTestSuite

# Switching protagonists (feature 50): each part of the one played set
# aside under their name, taken back when they are played again; the PC
# and the story shared; Pokémon taken away and given back; kept by the save.

const World := preload("res://tests/support/walking_world.gd")

var _world: World
var _protagonists: WgProtagonistsService


func before_test() -> void:
	_world = World.new(self)
	_protagonists = _world.services.protagonists
	_world.trainer.reset()
	_world.pokemon.reset()
	_world.trainer.config().badges.assign(["boulder"])
	for id: StringName in [&"pichu", &"eevee", &"ralts"]:
		var species := WgSpecies.new()
		species.id = id
		var form := WgSpeciesForm.new()
		form.base_stats.assign(
			{
				&"hp": 40,
				&"attack": 40,
				&"defense": 40,
				&"speed": 40,
				&"special_attack": 40,
				&"special_defense": 40
			}
		)
		form.abilities.assign([&"static"])
		species.forms.append(form)
		_world.species.register(species)
	var nature := WgNature.new()
	nature.id = &"hardy"
	_world.natures.register(nature)
	var item := WgItem.new()
	item.id = &"potion"
	item.pocket = &"items"
	_world.items.register(item)
	_world.boxes.config().count = 1
	_world.boxes.config().size = 2
	_world.boxes.config().grows = false


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _made(species: StringName) -> WgPokemon:
	return _world.pokemon.make(species, 5)


func _species(pokemon: Array) -> Array:
	return pokemon.map(func(one: WgPokemon) -> StringName: return one.species)


## The species in the box, in order of their places.
func _boxed() -> Array:
	var found: Array = []
	for slot in _world.boxes.size():
		if _world.boxes.at(0, slot) != null:
			found.append(_world.boxes.at(0, slot).species)
	return found


## The one played: a potion, 300 money, a pichu, the badge, a look of their
## own, an eevee caught.
func _play_brendan() -> void:
	_world.bag.add(&"potion", 3)
	_world.bag.add_money(300)
	_world.party.add(_made(&"pichu"))
	_world.trainer.give_badge(&"boulder")
	_world.trainer.name = "Brendan"
	_world.player_look.set_look(WgPlayerLook.new())
	_world.pokedex.catch(&"eevee")


func test_a_protagonist_never_played_starts_new_in_every_part() -> void:
	_play_brendan()
	var id := _world.trainer.boy_id
	assert_bool(_protagonists.switch_to("may")).is_true()
	assert_str(_protagonists.current()).is_equal("may")
	assert_bool(_world.story.check("protagonist = may")).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_int(_world.bag.money).is_equal(0)
	assert_bool(_world.party.is_empty()).is_true()
	assert_int(_world.trainer.badge_count()).is_equal(0)
	assert_str(_world.trainer.name).is_equal("Alex")
	assert_int(_world.trainer.boy_id).is_not_equal(id)
	assert_object(_world.player_look.look).is_null()
	assert_bool(_world.pokedex.is_caught(&"eevee")).is_false()
	assert_bool(_protagonists.has("")).is_true()
	assert_bool(_protagonists.has("may")).is_false()


func test_switching_back_takes_every_part_back_and_forgets_it() -> void:
	_play_brendan()
	var id := _world.trainer.boy_id
	_protagonists.switch_to("may")
	_world.bag.add_money(50)
	_world.party.add(_made(&"ralts"))
	assert_bool(_protagonists.switch_to("")).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_int(_world.bag.money).is_equal(300)
	assert_array(_species(_world.party.all())).is_equal([&"pichu"])
	assert_bool(_world.trainer.has_badge(&"boulder")).is_true()
	assert_str(_world.trainer.name).is_equal("Brendan")
	assert_int(_world.trainer.boy_id).is_equal(id)
	assert_object(_world.player_look.look).is_not_null()
	assert_bool(_world.pokedex.is_caught(&"eevee")).is_true()
	assert_bool(_protagonists.has("")).is_false()
	assert_array(_protagonists.parts_of("may")).is_equal(
		[&"bag", &"money", &"party", &"trainer", &"look", &"pokedex"]
	)
	_protagonists.switch_to("may")
	assert_int(_world.bag.money).is_equal(50)
	assert_array(_species(_world.party.all())).is_equal([&"ralts"])


func test_the_pc_and_the_story_stay_shared() -> void:
	_world.boxes.store(_made(&"eevee"))
	_world.story.set_flag(&"met_the_professor")
	_protagonists.switch_to("may")
	assert_int(_world.boxes.filled(0)).is_equal(1)
	assert_bool(_world.story.has(&"met_the_professor")).is_true()


func test_only_the_parts_asked_are_switched() -> void:
	_play_brendan()
	_protagonists.switch_to("may", [&"party", &"trainer"])
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_int(_world.bag.money).is_equal(300)
	assert_bool(_world.party.is_empty()).is_true()
	assert_int(_world.trainer.badge_count()).is_equal(0)
	assert_bool(_world.pokedex.is_caught(&"eevee")).is_true()
	assert_array(_protagonists.parts_of("")).is_equal([&"party", &"trainer"])


func test_the_bag_and_the_money_switch_apart() -> void:
	_play_brendan()
	_protagonists.switch_to("may", [&"bag"])
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_int(_world.bag.money).is_equal(300)
	_protagonists.switch_to("", [&"bag"])
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_int(_world.bag.money).is_equal(300)
	_protagonists.switch_to("may", [&"money"])
	assert_int(_world.bag.money).is_equal(0)
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	_protagonists.switch_to("", [&"money"])
	assert_int(_world.bag.money).is_equal(300)


func test_switching_to_the_one_played_does_nothing() -> void:
	_play_brendan()
	var told := [0]
	_protagonists.switched.connect(func(_from: String, _to: String) -> void: told[0] += 1)
	assert_bool(_protagonists.switch_to("")).is_false()
	assert_int(_world.bag.money).is_equal(300)
	assert_bool(_protagonists.has("")).is_false()
	assert_int(told[0]).is_equal(0)


func test_a_switch_is_told_once_with_both_names() -> void:
	var told: Array = []
	var changed := [0]
	_protagonists.switched.connect(func(from: String, to: String) -> void: told.append([from, to]))
	_protagonists.parts_changed.connect(func() -> void: changed[0] += 1)
	_protagonists.switch_to("may")
	assert_array(told).is_equal([["", "may"]])
	assert_int(changed[0]).is_equal(1)


func test_the_one_played_is_a_story_value_named_by_the_service() -> void:
	_protagonists.current_value = &"variable_51"
	_world.story.set_value(&"variable_51", 1.0)
	assert_str(_protagonists.current()).is_equal("1")
	_protagonists.switch_to("2")
	assert_str(_world.story.value(&"variable_51")).is_equal("2")
	assert_bool(_protagonists.has("1")).is_true()
	assert_bool(_world.story.has_value(&"protagonist")).is_false()


func test_a_part_set_aside_alone_and_taken_back_alone() -> void:
	_play_brendan()
	_protagonists.set_aside("rival", [&"bag"])
	assert_int(_world.bag.count(&"potion")).is_equal(0)
	assert_int(_world.bag.money).is_equal(300)
	# The money is a part of its own: never kept twice.
	var kept: Dictionary = _protagonists.state()["set_aside"]["rival"]
	assert_bool((kept["bag"] as Dictionary).has("money")).is_false()
	_world.bag.add(&"potion", 1)
	assert_bool(_protagonists.take_back("rival", [&"bag"])).is_true()
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_bool(_protagonists.has("rival")).is_false()


func test_taking_back_what_was_never_set_aside_changes_nothing() -> void:
	_play_brendan()
	assert_bool(_protagonists.take_back("nobody")).is_false()
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_array(_species(_world.party.all())).is_equal([&"pichu"])
	assert_bool(_world.trainer.has_badge(&"boulder")).is_true()


func test_a_party_taken_back_sends_the_one_there_to_the_pc() -> void:
	_world.party.add(_made(&"pichu"))
	_protagonists.set_aside("rival", [&"party"])
	_world.party.add(_made(&"eevee"))
	assert_bool(_protagonists.take_back("rival", [&"party"])).is_true()
	assert_array(_species(_world.party.all())).is_equal([&"pichu"])
	assert_array(_boxed()).contains([&"eevee"])


func test_a_party_the_pc_cannot_hold_keeps_the_other_aside() -> void:
	_world.party.add(_made(&"pichu"))
	_protagonists.set_aside("rival", [&"party"])
	_world.boxes.store(_made(&"ralts"))
	_world.party.add(_made(&"eevee"))
	_world.party.add(_made(&"eevee"))
	assert_bool(_protagonists.take_back("rival", [&"party"])).is_false()
	assert_array(_species(_world.party.all())).is_equal([&"eevee", &"eevee"])
	assert_array(_protagonists.parts_of("rival")).is_equal([&"party"])
	assert_array(_world.logged).contains(
		["WARN the party cannot go to the PC: the party is kept aside"]
	)


func test_pokemon_taken_away_are_kept_then_given_back_not_caught_again() -> void:
	for species: StringName in [&"pichu", &"eevee", &"ralts"]:
		_world.party.add(_made(species))
	var caught := _world.pokedex.times_caught(&"eevee")
	var changes := [0]
	_protagonists.parts_changed.connect(func() -> void: changes[0] += 1)
	var taken := _protagonists.take_pokemon([2, 0, 7, 0], "stolen")
	assert_int(changes[0]).is_equal(1)
	assert_array(_species(_protagonists.pokemon_of("stolen"))).is_equal([&"ralts", &"pichu"])
	assert_array(_protagonists.pokemon_of("may")).is_empty()
	assert_array(_species(taken)).is_equal([&"ralts", &"pichu"])
	assert_array(_species(_world.party.all())).is_equal([&"eevee"])
	assert_array(_protagonists.parts_of("stolen")).is_equal([&"party"])
	assert_int(_protagonists.give_back_pokemon("stolen")).is_equal(2)
	assert_array(_species(_world.party.all())).is_equal([&"eevee", &"ralts", &"pichu"])
	assert_int(_world.pokedex.times_caught(&"eevee")).is_equal(caught)
	assert_bool(_protagonists.has("stolen")).is_false()
	assert_int(_protagonists.give_back_pokemon("stolen")).is_equal(0)


func test_pokemon_given_back_to_a_full_party_go_to_a_box_or_stay_aside() -> void:
	_world.party.add(_made(&"pichu"))
	_world.party.add(_made(&"eevee"))
	_protagonists.take_pokemon([0, 1], "stolen")
	for i in 6:
		_world.party.add(_made(&"ralts"))
	_world.boxes.store(_made(&"ralts"))
	assert_int(_protagonists.give_back_pokemon("stolen")).is_equal(1)
	assert_array(_boxed()).contains([&"pichu"])
	assert_array(_protagonists.parts_of("stolen")).is_equal([&"party"])
	assert_array(_world.logged).contains(["WARN 1 Pokémon had nowhere to go: kept aside"])


func test_pokemon_taken_away_unkept_are_gone() -> void:
	_world.party.add(_made(&"pichu"))
	_protagonists.take_pokemon([0], "", false)
	assert_bool(_world.party.is_empty()).is_true()
	assert_bool(_protagonists.has("")).is_false()


func test_pokemon_taken_away_are_the_party_set_aside_under_that_name() -> void:
	_world.party.add(_made(&"pichu"))
	_world.party.add(_made(&"eevee"))
	_protagonists.take_pokemon([1], "may")
	_protagonists.switch_to("may")
	assert_array(_species(_world.party.all())).is_equal([&"eevee"])


func test_a_game_s_own_part_is_switched_with_the_others() -> void:
	var held := {"quest": "start"}
	var state := func() -> Dictionary: return held.duplicate()
	var restore := func(saved: Dictionary) -> void: held["quest"] = saved["quest"]
	var reset := func() -> void: held["quest"] = ""
	assert_bool(_protagonists.add_part(&"quests", state, restore, reset)).is_true()
	assert_bool(_protagonists.add_part(&"bag", state, restore, reset)).is_false()
	assert_array(_world.logged).contains(["ERROR a part 'bag' is already added"])
	_protagonists.switch_to("may")
	assert_str(held["quest"]).is_equal("")
	_protagonists.switch_to("")
	assert_str(held["quest"]).is_equal("start")
	assert_array(_protagonists.part_names().slice(-1)).is_equal([&"quests"])


func test_a_part_not_added_is_logged_and_skipped() -> void:
	_play_brendan()
	_protagonists.switch_to("may", [&"wallet", &"money"])
	assert_int(_world.bag.money).is_equal(0)
	assert_int(_world.bag.count(&"potion")).is_equal(3)
	assert_array(_world.logged).contains(["WARN no part 'wallet' to switch"])


func test_kept_by_the_save_through_json() -> void:
	_play_brendan()
	_protagonists.switch_to("may")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(_protagonists.state()))
	var story: Dictionary = JSON.parse_string(JSON.stringify(_world.story.state()))
	_protagonists.reset()
	assert_bool(_protagonists.has("")).is_false()
	_protagonists.restore(saved)
	_world.story.restore(story)
	_protagonists.switch_to("")
	assert_int(_world.bag.money).is_equal(300)
	assert_array(_species(_world.party.all())).is_equal([&"pichu"])
	assert_str(_world.trainer.name).is_equal("Brendan")
	_protagonists.restore({"set_aside": {"x": 3}})
	assert_bool(_protagonists.has("x")).is_false()
	assert_bool(_world.save.has_part(&"protagonists")).is_true()
